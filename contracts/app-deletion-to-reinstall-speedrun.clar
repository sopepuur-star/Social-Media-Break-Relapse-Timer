;; title: app-deletion-to-reinstall-speedrun
;; version: 1.0.0
;; summary: Records time between deleting Instagram and redownloading it
;; description: This contract tracks the minutes elapsed between app deletion
;;              and reinstallation events, maintaining historical records and
;;              generating speedrun statistics for users.

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-no-active-deletion (err u102))
(define-constant err-already-deleted (err u103))
(define-constant err-invalid-timestamp (err u104))
(define-constant err-unauthorized (err u105))

;; data vars
(define-data-var total-speedruns uint u0)
(define-data-var fastest-speedrun uint u999999)
(define-data-var slowest-speedrun uint u0)
(define-data-var total-participants uint u0)

;; data maps
;; Tracks current deletion state for users
(define-map deletion-states
  { user: principal }
  { 
    deletion-timestamp: uint,
    is-active: bool,
    deletion-count: uint
  }
)

;; Stores completed speedrun records
(define-map speedrun-records
  { user: principal, run-id: uint }
  {
    deletion-time: uint,
    reinstall-time: uint,
    elapsed-minutes: uint,
    block-height: uint
  }
)

;; User statistics and achievements
(define-map user-stats
  { user: principal }
  {
    total-speedruns: uint,
    fastest-time: uint,
    slowest-time: uint,
    average-time: uint,
    last-activity: uint
  }
)

;; Global leaderboard tracking
(define-map leaderboard-entries
  { rank: uint }
  {
    user: principal,
    speedrun-time: uint,
    timestamp: uint
  }
)

;; public functions

;; Record app deletion event
(define-public (record-deletion)
  (let
    (
      (caller tx-sender)
      (current-time stacks-block-height)
      (existing-state (map-get? deletion-states { user: caller }))
    )
    ;; Check if there's already an active deletion
    (asserts! (match existing-state
                state-data (not (get is-active state-data))
                true)
              err-already-deleted)
    
    ;; Update or create deletion state
    (map-set deletion-states
      { user: caller }
      {
        deletion-timestamp: current-time,
        is-active: true,
        deletion-count: (+ (default-to u0 
                             (get deletion-count existing-state)) u1)
      }
    )
    
    ;; Increment participants if first time user
    (if (is-none existing-state)
      (var-set total-participants (+ (var-get total-participants) u1))
      true
    )
    
    (ok true)
  )
)

;; Record app reinstallation and calculate speedrun time
(define-public (record-reinstall)
  (let
    (
      (caller tx-sender)
      (current-time stacks-block-height)
      (deletion-state (unwrap! (map-get? deletion-states { user: caller })
                               err-no-active-deletion))
      (deletion-time (get deletion-timestamp deletion-state))
      (elapsed-minutes (calculate-elapsed-minutes deletion-time current-time))
      (user-speedrun-count (default-to u0 
                             (get total-speedruns 
                               (map-get? user-stats { user: caller }))))
    )
    ;; Verify active deletion exists
    (asserts! (get is-active deletion-state) err-no-active-deletion)
    (asserts! (> current-time deletion-time) err-invalid-timestamp)
    
    ;; Store speedrun record
    (map-set speedrun-records
      { user: caller, run-id: user-speedrun-count }
      {
        deletion-time: deletion-time,
        reinstall-time: current-time,
        elapsed-minutes: elapsed-minutes,
        block-height: current-time
      }
    )
    
    ;; Update deletion state to inactive
    (map-set deletion-states
      { user: caller }
      (merge deletion-state { is-active: false })
    )
    
    ;; Update user statistics
    (update-user-stats caller elapsed-minutes)
    
    ;; Update global statistics
    (var-set total-speedruns (+ (var-get total-speedruns) u1))
    (if (< elapsed-minutes (var-get fastest-speedrun))
      (var-set fastest-speedrun elapsed-minutes)
      true
    )
    (if (> elapsed-minutes (var-get slowest-speedrun))
      (var-set slowest-speedrun elapsed-minutes)
      true
    )
    
    (ok elapsed-minutes)
  )
)

;; Cancel active deletion (user changed their mind)
(define-public (cancel-deletion)
  (let
    (
      (caller tx-sender)
      (deletion-state (unwrap! (map-get? deletion-states { user: caller })
                               err-not-found))
    )
    (asserts! (get is-active deletion-state) err-no-active-deletion)
    
    (map-set deletion-states
      { user: caller }
      (merge deletion-state { is-active: false })
    )
    (ok true)
  )
)

;; read only functions

;; Get user's current deletion state
(define-read-only (get-deletion-state (user principal))
  (map-get? deletion-states { user: user })
)

;; Get specific speedrun record
(define-read-only (get-speedrun-record (user principal) (run-id uint))
  (map-get? speedrun-records { user: user, run-id: run-id })
)

;; Get user statistics
(define-read-only (get-user-stats (user principal))
  (map-get? user-stats { user: user })
)

;; Get global statistics
(define-read-only (get-global-stats)
  (ok {
    total-speedruns: (var-get total-speedruns),
    fastest-speedrun: (var-get fastest-speedrun),
    slowest-speedrun: (var-get slowest-speedrun),
    total-participants: (var-get total-participants)
  })
)

;; Check if user has active deletion
(define-read-only (has-active-deletion (user principal))
  (match (map-get? deletion-states { user: user })
    state (ok (get is-active state))
    (ok false)
  )
)

;; private functions

;; Calculate elapsed time in minutes (simplified using block-height)
(define-private (calculate-elapsed-minutes (start uint) (end uint))
  ;; Approximate: 1 block = ~10 minutes on Bitcoin/Stacks
  (* (- end start) u10)
)

;; Update user statistics after speedrun
(define-private (update-user-stats (user principal) (elapsed uint))
  (let
    (
      (existing-stats (map-get? user-stats { user: user }))
      (current-runs (default-to u0 (get total-speedruns existing-stats)))
      (current-fastest (default-to u999999 (get fastest-time existing-stats)))
      (current-slowest (default-to u0 (get slowest-time existing-stats)))
      (current-avg (default-to u0 (get average-time existing-stats)))
      (new-runs (+ current-runs u1))
      (new-avg (/ (+ (* current-avg current-runs) elapsed) new-runs))
    )
    (map-set user-stats
      { user: user }
      {
        total-speedruns: new-runs,
        fastest-time: (if (< elapsed current-fastest) elapsed current-fastest),
        slowest-time: (if (> elapsed current-slowest) elapsed current-slowest),
        average-time: new-avg,
        last-activity: stacks-block-height
      }
    )
  )
)
