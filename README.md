
A blockchain-based sponsorship management system that brings transparency and automation to athlete-sponsor relationships. This platform enables sponsors to create milestone-driven deals where athletes receive payments upon achieving specific performance targets.

## Overview

The Sports Sponsorship Platform eliminates traditional sponsorship opacity by recording all agreements, milestones, and payments on-chain. Athletes gain confidence in payment reliability, while sponsors maintain control through milestone verification before fund release.

## Core Features

### Sponsorship Deal Creation
Sponsors establish deals with customizable parameters including total funding, milestone structure, and duration. Each deal operates independently with isolated fund management.

### Milestone-Based Payments
Performance targets are defined upfront with associated payment amounts. Milestones can include tournament wins, social media engagement thresholds, appearance requirements, or performance statistics.

### Verification System
Sponsors verify milestone completion before payment release. This prevents disputes and ensures both parties agree on achievement criteria.

### Multi-Milestone Support
Deals support multiple sequential milestones, allowing progressive payment distribution throughout the sponsorship period.

### Automated Fund Management
Deposited funds remain locked until milestones are verified. Upon verification, payments transfer directly to athletes without intermediary delays.

### Deal Status Tracking
Real-time visibility into deal state, remaining funds, completed milestones, and payment history.

## Technical Architecture

Built entirely in Clarity for the Stacks blockchain, ensuring immutability and transparency. The contract manages:
- Deal registry with unique identifiers
- Milestone tracking with completion states
- Fund escrow and automated distribution
- Access control for sponsor and athlete roles
- Event emission for off-chain monitoring

## Use Cases

**Professional Athletes**: Secure guaranteed payments tied to performance metrics
**Brand Sponsors**: Risk mitigation through milestone-gated payment release
**Talent Agencies**: Transparent commission calculation based on verifiable payments
**Sports Organizations**: Create league-wide sponsorship programs with standardized structures

## Security Model

- Sponsors retain exclusive verification rights for their deals
- Athletes can only withdraw verified milestone payments
- Funds cannot be withdrawn by sponsors once deposited
- Each deal operates in isolation preventing cross-contamination
- Read-only functions for transparency without state modification risk

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Basic understanding of Clarity smart contracts

### Installation
```bash
clarinet check
```

### Testing
Run the included test suite to verify contract functionality:
```bash
clarinet test
```

## Contract Functions

### Admin Functions
- `create-deal`: Initialize new sponsorship agreement
- `add-milestone`: Define performance targets with payment amounts
- `verify-milestone`: Confirm milestone achievement and release funds

### User Functions
- `deposit-funds`: Sponsor adds STX to deal escrow
- `claim-payment`: Athlete withdraws verified milestone payments

### Read-Only Functions
- `get-deal`: Retrieve complete deal information
- `get-milestone`: Check specific milestone details
- `get-deal-balance`: View remaining escrow balance
- `get-total-paid`: Calculate cumulative payments to athlete

## Project Structure

```
sports-sponsorship-platform/
├── contracts/
│   └── sponsorship-manager.clar
├── tests/
├── settings/
├── docs/
├── Clarinet.toml
├── package.json
└── README.md
```

## License

MIT
