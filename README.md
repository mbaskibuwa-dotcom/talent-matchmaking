
A blockchain-based freelancer marketplace that stores verified skills, work history, and reputation on-chain, enabling trustless hiring between clients and freelancers.

## Overview

This smart contract establishes a transparent talent marketplace where freelancers can register their profiles, showcase verified skills, maintain an immutable work history, and build reputation through completed projects. Clients can post job opportunities, hire freelancers, and provide verified feedback—all recorded on-chain for complete transparency.

## Core Features

### Freelancer Management
- Register as a freelancer with professional details
- Add and verify technical skills with endorsement counts
- Track hourly rates and availability status
- Maintain comprehensive work statistics

### Job Posting & Matching
- Clients create detailed job listings with budgets and deadlines
- Jobs include required skills for better matching
- Status tracking from open to completed
- Built-in escrow mechanism for payment security

### Work History & Verification
- Immutable record of all completed projects
- Client-provided ratings and reviews
- Milestone-based payment releases
- Dispute resolution tracking

### Reputation System
- Aggregate rating scores across all projects
- Total earnings and project completion counts
- Skill endorsements from verified clients
- Transparent history for informed hiring decisions

## Technical Architecture

The contract manages four primary data structures:
- **Freelancer profiles**: Skills, rates, availability, and statistics
- **Job postings**: Requirements, budgets, timelines, and status
- **Work records**: Project outcomes, ratings, and payment confirmations
- **Skill registry**: Verified technical competencies with endorsement tracking

## Security Features

- Principal-based authentication for all operations
- Escrow-locked funds until work completion
- Immutable work history prevents tampering
- Authorization checks on sensitive operations

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Basic understanding of Clarity smart contracts

### Installation

```bash
clarinet check
clarinet test
```

### Usage Examples

**Register as Freelancer:**
```clarity
(contract-call? .talent-matchmaking register-freelancer 
  "Alice Smith" 
  "Full-stack blockchain developer" 
  u50)
```

**Post a Job:**
```clarity
(contract-call? .talent-matchmaking post-job 
  "DeFi Protocol Development" 
  u10000 
  u30)
```

**Complete Work:**
```clarity
(contract-call? .talent-matchmaking complete-work 
  u1 
  u5 
  "Outstanding work, delivered ahead of schedule")
```

## Project Structure

```
talent-matchmaking/
├── contracts/
│   └── talent-matchmaking.clar
├── tests/
├── settings/
├── docs/
├── Clarinet.toml
├── package.json
└── README.md
```

## Future Enhancements

- Multi-signature escrow for complex projects
- Time-locked payment releases
- Skill certification through third-party validators
- Dispute arbitration with community voting
- NFT-based achievement badges

## License

MIT License
