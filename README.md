# Social Media Break Relapse Timer

A blockchain-based monitoring system that tracks the ironic gap between declaring social media breaks and actual digital behavior.

## Overview

This project implements a decentralized smart contract system on the Stacks blockchain using Clarity to monitor and record social media usage patterns, specifically focusing on the time between declaring a "social media break" and the inevitable relapse.

## Motivation

In the age of digital self-awareness theater, people frequently announce they're "taking a break from social media" only to return minutes, hours, or days later. This system provides transparent, immutable records of these patterns through two specialized tracking contracts.

## Smart Contracts

### 1. App Deletion to Reinstall Speedrun
**Purpose**: Records the time (in minutes) between deleting Instagram and redownloading it.

**Features**:
- Track deletion timestamps
- Record reinstallation events
- Calculate elapsed time in minutes
- Maintain historical records per user
- Generate speedrun statistics

**Use Cases**:
- Personal accountability tracking
- Gamification of digital wellness attempts
- Research data on digital addiction patterns

### 2. Digital Detox Hypocrisy Score
**Purpose**: Compares declared offline time intentions to actual screen time statistics.

**Features**:
- Record announced break durations
- Track actual activity timestamps
- Calculate hypocrisy scores
- Maintain user reputation metrics
- Generate transparency reports

**Use Cases**:
- Social accountability mechanisms
- Digital wellness awareness
- Behavioral pattern analysis

## Technical Architecture

**Blockchain**: Stacks (Bitcoin Layer 2)  
**Smart Contract Language**: Clarity  
**Development Tool**: Clarinet

### Project Structure
```
Social-Media-Break-Relapse-Timer/
├── contracts/
│   ├── app-deletion-to-reinstall-speedrun.clar
│   └── digital-detox-hypocrisy-score.clar
├── tests/
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
└── README.md
```

## Getting Started

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js and npm (for testing)
- Basic understanding of Clarity smart contracts

### Installation

1. Clone the repository:
```bash
git clone https://github.com/sopepuur-star/Social-Media-Break-Relapse-Timer.git
cd Social-Media-Break-Relapse-Timer
```

2. Install dependencies:
```bash
npm install
```

3. Check contract syntax:
```bash
clarinet check
```

### Development Workflow

1. **Create new contracts**:
```bash
clarinet contract new <contract-name>
```

2. **Run tests**:
```bash
clarinet test
```

3. **Deploy to devnet**:
```bash
clarinet integrate
```

## Contract Interactions

### App Deletion to Reinstall Speedrun

**Record Deletion**:
```clarity
(contract-call? .app-deletion-to-reinstall-speedrun record-deletion)
```

**Record Reinstall**:
```clarity
(contract-call? .app-deletion-to-reinstall-speedrun record-reinstall)
```

**Get Statistics**:
```clarity
(contract-call? .app-deletion-to-reinstall-speedrun get-user-stats tx-sender)
```

### Digital Detox Hypocrisy Score

**Declare Break**:
```clarity
(contract-call? .digital-detox-hypocrisy-score declare-break u1440) ;; 24 hours in minutes
```

**Record Activity**:
```clarity
(contract-call? .digital-detox-hypocrisy-score record-activity)
```

**Get Hypocrisy Score**:
```clarity
(contract-call? .digital-detox-hypocrisy-score get-hypocrisy-score tx-sender)
```

## Data Privacy & Ethics

While this system is designed with humor and awareness in mind, it handles potentially sensitive behavioral data:

- All data is user-submitted and voluntary
- No automatic tracking or surveillance mechanisms
- Users maintain full control over their data submissions
- Transparency through blockchain immutability
- Can be used for personal accountability or social research

## Use Cases

1. **Personal Accountability**: Track your own digital habits with blockchain transparency
2. **Research**: Aggregate anonymous data on digital behavior patterns
3. **Gamification**: Create challenges around digital wellness goals
4. **Social Experiments**: Community-driven awareness projects
5. **Educational**: Demonstrate blockchain applications in behavioral tracking

## Contributing

Contributions are welcome! Please feel free to submit pull requests or open issues for:

- Bug fixes
- Feature enhancements
- Documentation improvements
- Test coverage
- UI/UX improvements

## Development Roadmap

- [ ] Enhanced analytics dashboard
- [ ] Multi-platform support (Twitter, TikTok, etc.)
- [ ] Leaderboard system
- [ ] NFT badges for milestone achievements
- [ ] Integration with actual screen time APIs
- [ ] Privacy-preserving zero-knowledge proofs

## License

MIT License - See LICENSE file for details

## Acknowledgments

Inspired by the universal experience of announcing digital detoxes while simultaneously refreshing social media feeds.

## Contact

Project Maintainer: [@sopepuur-star](https://github.com/sopepuur-star)

---

**Disclaimer**: This project is intended for educational and awareness purposes. It satirically highlights our complex relationship with digital technology while providing a legitimate tool for voluntary self-tracking.
