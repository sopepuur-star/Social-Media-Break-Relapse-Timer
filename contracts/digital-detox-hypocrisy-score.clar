;; title: digital-detox-hypocrisy-score
;; version: 1.0.0
;; summary: Compares declared offline time to actual screen time statistics
;; description: This contract calculates hypocrisy scores by comparing users'
;;              announced break durations with their actual activity patterns,
;;              maintaining reputation metrics and transparency reports.

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-no-active-break (err u202))
(define-constant err-already-on-break (err u203))
(define-constant err-invalid-duration (err u204))
(define-constant err-unauthorized (err u205))
(define-constant err-break-not-ended (err u206))

;; Scoring constants
(define-constant max-hypocrisy-score u100)
(define-constant perfect-score u0)
(define-constant tolerance-threshold u10)

;; data vars
(define-data-var total-breaks-declared uint u0)
(define-data-var total-breaks-completed uint u0)
(define-data-var total-breaks-violated uint u0)
(define-data-var average-hypocrisy-score uint u0)

;; data maps
;; Track active break declarations
(define-map active-breaks
  { user: principal }
  {
    declared-duration: uint,
    start-time: uint,
    end-time: uint,
    is-active: bool,
    break-id: uint
  }
)

;; Record completed breaks with scores
(define-map break-history
  { user: principal, break-id: uint }
  {
    declared-duration: uint,
    actual-duration: uint,
    start-block: uint,
    end-block: uint,
    first-violation-block: uint,
    violation-count: uint,
    hypocrisy-score: uint,
    completed: bool
  }
)

;; User reputation and statistics
(define-map user-reputation
  { user: principal }
  {
    total-breaks: uint,
    successful-breaks: uint,
    failed-breaks: uint,
    average-hypocrisy: uint,
    total-violations: uint,
    reputation-score: uint,
    last-break-time: uint
  }
)

;; Track violations during active breaks
(define-map break-violations
  { user: principal, break-id: uint, violation-id: uint }
  {
    violation-time: uint,
    minutes-into-break: uint
  }
)

;; Achievement badges
(define-map user-badges
  { user: principal, badge-type: (string-ascii 50) }
  {
    earned: bool,
    earned-at: uint
  }
)

;; public functions

;; Declare a digital detox break
(define-public (declare-break (duration uint))
  (let
    (
      (caller tx-sender)
      (current-time stacks-block-height)
      (existing-break (map-get? active-breaks { user: caller }))
      (user-rep (map-get? user-reputation { user: caller }))
      (break-count (default-to u0 (get total-breaks user-rep)))
    )
    ;; Validate duration
    (asserts! (> duration u0) err-invalid-duration)
    
    ;; Check no active break exists
    (asserts! (match existing-break
                break-data (not (get is-active break-data))
                true)
              err-already-on-break)
    
    ;; Create active break
    (map-set active-breaks
      { user: caller }
      {
        declared-duration: duration,
        start-time: current-time,
        end-time: (+ current-time (/ duration u10)),
        is-active: true,
        break-id: break-count
      }
    )
    
    ;; Update global stats
    (var-set total-breaks-declared (+ (var-get total-breaks-declared) u1))
    
    ;; Initialize break history record
    (map-set break-history
      { user: caller, break-id: break-count }
      {
        declared-duration: duration,
        actual-duration: u0,
        start-block: current-time,
        end-block: u0,
        first-violation-block: u0,
        violation-count: u0,
        hypocrisy-score: u0,
        completed: false
      }
    )
    
    (ok break-count)
  )
)

;; Record activity during declared break (violation)
(define-public (record-activity)
  (let
    (
      (caller tx-sender)
      (current-time stacks-block-height)
      (active-break (unwrap! (map-get? active-breaks { user: caller })
                             err-no-active-break))
      (break-id (get break-id active-break))
      (history (unwrap! (map-get? break-history 
                                  { user: caller, break-id: break-id })
                        err-not-found))
      (violation-count (get violation-count history))
      (minutes-elapsed (calculate-minutes-elapsed 
                        (get start-time active-break) 
                        current-time))
    )
    ;; Verify break is active
    (asserts! (get is-active active-break) err-no-active-break)
    
    ;; Record violation
    (map-set break-violations
      { user: caller, break-id: break-id, violation-id: violation-count }
      {
        violation-time: current-time,
        minutes-into-break: minutes-elapsed
      }
    )
    
    ;; Update break history
    (map-set break-history
      { user: caller, break-id: break-id }
      (merge history {
        violation-count: (+ violation-count u1),
        first-violation-block: (if (is-eq (get first-violation-block history) u0)
                                   current-time
                                   (get first-violation-block history))
      })
    )
    
    (ok violation-count)
  )
)

;; End break and calculate hypocrisy score
(define-public (end-break)
  (let
    (
      (caller tx-sender)
      (current-time stacks-block-height)
      (active-break (unwrap! (map-get? active-breaks { user: caller })
                             err-no-active-break))
      (break-id (get break-id active-break))
      (history (unwrap! (map-get? break-history 
                                  { user: caller, break-id: break-id })
                        err-not-found))
      (declared-duration (get declared-duration active-break))
      (actual-duration (calculate-minutes-elapsed 
                        (get start-time active-break) 
                        current-time))
      (violation-count (get violation-count history))
      (hypocrisy (calculate-hypocrisy-score declared-duration 
                                            actual-duration 
                                            violation-count))
    )
    ;; Verify break is active
    (asserts! (get is-active active-break) err-no-active-break)
    
    ;; Update break history
    (map-set break-history
      { user: caller, break-id: break-id }
      (merge history {
        actual-duration: actual-duration,
        end-block: current-time,
        hypocrisy-score: hypocrisy,
        completed: true
      })
    )
    
    ;; Deactivate break
    (map-set active-breaks
      { user: caller }
      (merge active-break { is-active: false })
    )
    
    ;; Update user reputation
    (update-reputation caller hypocrisy violation-count)
    
    ;; Update global statistics
    (var-set total-breaks-completed (+ (var-get total-breaks-completed) u1))
    (if (> violation-count u0)
      (var-set total-breaks-violated (+ (var-get total-breaks-violated) u1))
      true
    )
    
    ;; Award badges if earned
    (check-and-award-badges caller hypocrisy violation-count)
    
    (ok hypocrisy)
  )
)

;; Force end break (admin or timeout)
(define-public (cancel-break)
  (let
    (
      (caller tx-sender)
      (active-break (unwrap! (map-get? active-breaks { user: caller })
                             err-no-active-break))
    )
    (asserts! (get is-active active-break) err-no-active-break)
    
    (map-set active-breaks
      { user: caller }
      (merge active-break { is-active: false })
    )
    (ok true)
  )
)

;; read only functions

;; Get active break status
(define-read-only (get-active-break (user principal))
  (map-get? active-breaks { user: user })
)

;; Get break history
(define-read-only (get-break-history (user principal) (break-id uint))
  (map-get? break-history { user: user, break-id: break-id })
)

;; Get user reputation
(define-read-only (get-user-reputation (user principal))
  (map-get? user-reputation { user: user })
)

;; Get violation details
(define-read-only (get-violation (user principal) (break-id uint) (violation-id uint))
  (map-get? break-violations { user: user, break-id: break-id, violation-id: violation-id })
)

;; Get global statistics
(define-read-only (get-global-stats)
  (ok {
    total-breaks-declared: (var-get total-breaks-declared),
    total-breaks-completed: (var-get total-breaks-completed),
    total-breaks-violated: (var-get total-breaks-violated),
    average-hypocrisy-score: (var-get average-hypocrisy-score)
  })
)

;; Check if user has badge
(define-read-only (has-badge (user principal) (badge-type (string-ascii 50)))
  (match (map-get? user-badges { user: user, badge-type: badge-type })
    badge (ok (get earned badge))
    (ok false)
  )
)

;; private functions

;; Calculate minutes elapsed from blocks
(define-private (calculate-minutes-elapsed (start uint) (end uint))
  (* (- end start) u10)
)

;; Calculate hypocrisy score (0-100)
(define-private (calculate-hypocrisy-score (declared uint) (actual uint) (violations uint))
  (let
    (
      (duration-ratio (if (is-eq actual u0) 
                         u100 
                         (* (/ (- declared actual) declared) u100)))
      (violation-penalty (* violations u5))
      (raw-score (+ duration-ratio violation-penalty))
    )
    (if (> raw-score max-hypocrisy-score)
      max-hypocrisy-score
      raw-score
    )
  )
)

;; Update user reputation after break
(define-private (update-reputation (user principal) (hypocrisy uint) (violations uint))
  (let
    (
      (existing-rep (map-get? user-reputation { user: user }))
      (total-breaks (default-to u0 (get total-breaks existing-rep)))
      (successful (default-to u0 (get successful-breaks existing-rep)))
      (failed (default-to u0 (get failed-breaks existing-rep)))
      (total-viols (default-to u0 (get total-violations existing-rep)))
      (current-avg (default-to u0 (get average-hypocrisy existing-rep)))
      (new-total (+ total-breaks u1))
      (is-success (< hypocrisy tolerance-threshold))
      (new-avg (/ (+ (* current-avg total-breaks) hypocrisy) new-total))
      (new-reputation (calculate-reputation-score new-avg 
                                                  (+ successful (if is-success u1 u0))
                                                  new-total))
    )
    (map-set user-reputation
      { user: user }
      {
        total-breaks: new-total,
        successful-breaks: (+ successful (if is-success u1 u0)),
        failed-breaks: (+ failed (if is-success u0 u1)),
        average-hypocrisy: new-avg,
        total-violations: (+ total-viols violations),
        reputation-score: new-reputation,
        last-break-time: stacks-block-height
      }
    )
  )
)

;; Calculate overall reputation score
(define-private (calculate-reputation-score (avg-hypocrisy uint) (successful uint) (total uint))
  (let
    (
      (success-rate (if (is-eq total u0) u0 (* (/ successful total) u100)))
      (hypocrisy-penalty (- u100 avg-hypocrisy))
      (raw-reputation (/ (+ success-rate hypocrisy-penalty) u2))
    )
    raw-reputation
  )
)

;; Award badges based on performance
(define-private (check-and-award-badges (user principal) (hypocrisy uint) (violations uint))
  (begin
    ;; Perfect break badge
    (if (and (is-eq hypocrisy u0) (is-eq violations u0))
      (map-set user-badges
        { user: user, badge-type: "perfect-break" }
        { earned: true, earned-at: stacks-block-height }
      )
      true
    )
    
    ;; Serial violator badge
    (if (> violations u10)
      (map-set user-badges
        { user: user, badge-type: "serial-violator" }
        { earned: true, earned-at: stacks-block-height }
      )
      true
    )
    
    ;; Maximum hypocrisy badge
    (if (is-eq hypocrisy max-hypocrisy-score)
      (map-set user-badges
        { user: user, badge-type: "maximum-hypocrisy" }
        { earned: true, earned-at: stacks-block-height }
      )
      true
    )
  )
)
