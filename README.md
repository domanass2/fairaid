
## Overview

FairAid is a blockchain-based credit rating system designed to ensure transparent and fair disbursement of humanitarian aid. The platform tracks recipient eligibility, aid distribution history, and performance metrics to create a trustless verification system for aid organizations and beneficiaries.

## Core Features

- **Recipient Registration**: Verified registration system for aid recipients with identity verification
- **Credit Rating System**: Dynamic scoring based on aid history, repayment records, and verification status
- **Aid Request Management**: Submit and track aid requests with transparent approval workflows
- **Disbursement Tracking**: Immutable record of all aid distributions with timestamps and amounts
- **Organization Management**: Register aid organizations with governance controls
- **Performance Analytics**: Track recipient behavior and aid utilization patterns
- **Fraud Prevention**: Multi-level verification to prevent duplicate claims and misuse

## Smart Contract Architecture

The FairAid smart contract implements:

1. **Recipient Management**
   - Registration with verification status
   - Credit score calculation and updates
   - Profile management and status tracking

2. **Aid Request System**
   - Request submission with justification
   - Status tracking (pending, approved, disbursed, rejected)
   - Amount limits based on credit ratings

3. **Disbursement Engine**
   - Automated disbursement upon approval
   - Transaction history logging
   - Balance management

4. **Credit Rating Algorithm**
   - Base score initialization
   - Performance-based adjustments
   - Historical behavior analysis

5. **Organization Controls**
   - Multi-organization support
   - Authorization and permissions
   - Disbursement approval rights

## Technical Specifications

- **Language**: Clarity (Stacks Blockchain)
- **Data Storage**: On-chain maps and variables
- **Security**: Read-only functions for queries, strict authorization checks
- **Transparency**: All transactions publicly verifiable

## Use Cases

1. **Emergency Relief**: Fast-track aid to disaster-affected populations
2. **Educational Grants**: Merit-based disbursement for students
3. **Microfinance**: Small loan tracking with repayment monitoring
4. **Healthcare Assistance**: Medical aid distribution with usage verification
5. **Food Security Programs**: Recurring support with accountability

## Getting Started

### Prerequisites

- Clarinet CLI installed
- Stacks blockchain wallet
- Node.js and npm

### Installation

```bash
clarinet check
clarinet test
```

### Deployment

```bash
clarinet integrate
```

## Contract Functions

### Public Functions

- `register-recipient`: Register as aid recipient
- `submit-aid-request`: Submit request for aid
- `approve-aid-request`: Organization approves request
- `disburse-aid`: Execute aid disbursement
- `update-credit-score`: Adjust recipient credit rating
- `register-organization`: Register aid organization
- `mark-repayment`: Record aid repayment

### Read-Only Functions

- `get-recipient-info`: Retrieve recipient profile
- `get-credit-score`: Get recipient credit rating
- `get-aid-request`: Query specific aid request
- `get-disbursement-history`: View distribution records
- `calculate-max-aid-amount`: Determine eligible aid amount
- `get-organization-info`: Query organization details

## Security Features

- Principal-based authentication
- Status checks before state changes
- Duplicate prevention mechanisms
- Authorization validation
- Immutable audit trails

## Development

Built with Clarinet development tools for Clarity smart contracts on Stacks blockchain.

## License

MIT License

## Contact

For questions or support, please open an issue in the project repository.
