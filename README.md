# VoteGrade

A Clarity smart contract that assigns on-chain quality grades to governance proposals, reflecting success rate and community adoption on the Stacks blockchain.

## Table of Contents

- [Overview](#overview)
- [Features](#features)
- [Technical Specifications](#technical-specifications)
- [Installation](#installation)
- [Usage Examples](#usage-examples)
- [Contract Functions](#contract-functions)
- [Data Structures](#data-structures)
- [Grading System](#grading-system)
- [Deployment Guide](#deployment-guide)
- [Security Notes](#security-notes)
- [License](#license)

## Overview

VoteGrade is a decentralized governance grading system that enables transparent evaluation of proposals. When a proposal is closed, the contract automatically calculates and assigns a letter grade (A through F) based on the approval rate from community votes. The system also tracks creator statistics, allowing users to view the historical performance and success rate of proposal creators.

## Features

- **Proposal Creation**: Any user can create governance proposals with descriptive titles
- **Democratic Voting**: Community members can cast for/against votes on active proposals
- **Automatic Grading**: Letter grades (A-F) are automatically calculated based on approval rates
- **Creator Statistics**: Track total proposals, successful proposals, and participation metrics per creator
- **Success Rate Calculation**: Calculate creator success rates in basis points for precision
- **Vote Tracking**: Prevent double voting and maintain transparency of vote records
- **Proposal Lifecycle Management**: Create, vote on, and close proposals with proper authorization
- **Read-Only Queries**: Comprehensive functions to query proposal details, grades, and statistics

## Technical Specifications

| Specification | Value |
|--------------|-------|
| Blockchain | Stacks |
| Language | Clarity |
| Clarity Version | 3 |
| Epoch | Latest |
| Contract Version | 1.0.0 |

### Grade Thresholds (Basis Points)

| Grade | Approval Rate | Threshold Value |
|-------|--------------|-----------------|
| A | 80%+ | >= 8000 |
| B | 60-79% | >= 6000 |
| C | 40-59% | >= 4000 |
| D | 20-39% | >= 2000 |
| F | Below 20% | < 2000 |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) (v2.0.0 or higher)
- [Node.js](https://nodejs.org/) (v16 or higher)
- [npm](https://www.npmjs.com/) or [yarn](https://yarnpkg.com/)

### Setup

1. Clone the repository:
```bash
git clone https://github.com/your-username/VoteGrade.git
cd VoteGrade
```

2. Navigate to the contract directory:
```bash
cd VoteGrade_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify the installation:
```bash
clarinet check
```

5. Run tests:
```bash
clarinet test
```

Or using vitest:
```bash
npm test
```

## Usage Examples

### Creating a Proposal

```clarity
;; Create a new proposal
(contract-call? .VoteGrade create-proposal "Increase staking rewards by 5%")
;; Returns: (ok u1) - the proposal ID
```

### Voting on a Proposal

```clarity
;; Vote in favor of proposal ID 1
(contract-call? .VoteGrade vote u1 true)
;; Returns: (ok true)

;; Vote against proposal ID 1
(contract-call? .VoteGrade vote u1 false)
;; Returns: (ok true)
```

### Closing a Proposal

```clarity
;; Close proposal ID 1 and calculate its grade
;; Only the creator or contract owner can close a proposal
(contract-call? .VoteGrade close-proposal u1)
;; Returns: (ok "A") - the calculated grade
```

### Querying Proposal Information

```clarity
;; Get full proposal details
(contract-call? .VoteGrade get-proposal u1)
;; Returns proposal data including title, creator, votes, grade, etc.

;; Get only the grade
(contract-call? .VoteGrade get-proposal-grade u1)
;; Returns: (ok "A")

;; Get approval rate in basis points
(contract-call? .VoteGrade get-approval-rate u1)
;; Returns: (ok u8500) - 85% approval rate
```

### Querying Creator Statistics

```clarity
;; Get creator statistics
(contract-call? .VoteGrade get-creator-stats 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
;; Returns: { total-proposals: u5, successful-proposals: u3, total-participation: u150 }

;; Get creator success rate
(contract-call? .VoteGrade get-creator-success-rate 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
;; Returns: u6000 - 60% success rate
```

### Checking Vote Status

```clarity
;; Check if a user has voted on a proposal
(contract-call? .VoteGrade has-voted u1 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
;; Returns: true or false

;; Get detailed vote information
(contract-call? .VoteGrade get-vote-details u1 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
;; Returns: (some { voted: true, vote-for: true })
```

## Contract Functions

### Public Functions

| Function | Parameters | Returns | Description |
|----------|-----------|---------|-------------|
| `create-proposal` | `title: (string-ascii 100)` | `(response uint uint)` | Creates a new proposal with the given title. Returns the new proposal ID. |
| `vote` | `proposal-id: uint, vote-for: bool` | `(response bool uint)` | Casts a vote on an active proposal. Set `vote-for` to `true` to support, `false` to oppose. |
| `close-proposal` | `proposal-id: uint` | `(response (string-ascii 2) uint)` | Closes the proposal and calculates its grade. Only callable by the proposal creator or contract owner. |

### Read-Only Functions

| Function | Parameters | Returns | Description |
|----------|-----------|---------|-------------|
| `get-proposal` | `proposal-id: uint` | `(optional {...})` | Returns full proposal details including title, creator, votes, grade, and status. |
| `get-proposal-grade` | `proposal-id: uint` | `(response (string-ascii 2) uint)` | Returns the grade assigned to a proposal. |
| `get-creator-stats` | `creator: principal` | `{...}` | Returns statistics for a proposal creator. |
| `get-creator-success-rate` | `creator: principal` | `uint` | Returns the creator's success rate in basis points. |
| `get-proposal-count` | none | `uint` | Returns the total number of proposals created. |
| `has-voted` | `proposal-id: uint, voter: principal` | `bool` | Checks if a user has voted on a specific proposal. |
| `get-vote-details` | `proposal-id: uint, voter: principal` | `(optional {...})` | Returns detailed voting information for a user on a proposal. |
| `get-approval-rate` | `proposal-id: uint` | `(response uint uint)` | Returns the approval rate of a proposal in basis points. |

## Data Structures

### Proposals Map

```clarity
{
    title: (string-ascii 100),
    creator: principal,
    votes-for: uint,
    votes-against: uint,
    total-participants: uint,
    is-active: bool,
    created-at: uint,
    grade: (string-ascii 2)
}
```

### Voter Records Map

```clarity
{
    voted: bool,
    vote-for: bool
}
```

### Creator Stats Map

```clarity
{
    total-proposals: uint,
    successful-proposals: uint,
    total-participation: uint
}
```

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | `ERR-NOT-AUTHORIZED` | Caller is not authorized to perform this action |
| u101 | `ERR-PROPOSAL-NOT-FOUND` | The specified proposal does not exist |
| u102 | `ERR-PROPOSAL-EXISTS` | A proposal with this ID already exists |
| u103 | `ERR-INVALID-GRADE` | The grade value is invalid |
| u104 | `ERR-ALREADY-VOTED` | The user has already voted on this proposal |
| u105 | `ERR-PROPOSAL-CLOSED` | The proposal is no longer active |

## Grading System

The grading system evaluates proposals based on their approval rate, which is calculated as:

```
approval_rate = (votes_for / total_votes) * 10000
```

The rate is expressed in basis points (1/100th of a percent) for precision. Grades are assigned as follows:

- **Grade A**: Approval rate >= 80% (8000 basis points)
- **Grade B**: Approval rate >= 60% (6000 basis points)
- **Grade C**: Approval rate >= 40% (4000 basis points)
- **Grade D**: Approval rate >= 20% (2000 basis points)
- **Grade F**: Approval rate < 20% (below 2000 basis points)

A proposal is considered "successful" if it receives a grade of A or B, which contributes to the creator's success statistics.

## Deployment Guide

### Deploying to Devnet

1. Start the Devnet environment:
```bash
cd VoteGrade_contract
clarinet devnet start
```

2. In a new terminal, deploy the contract:
```bash
clarinet deployments apply -p deployments/default.devnet-plan.yaml
```

### Deploying to Testnet

1. Configure your testnet settings in `settings/Testnet.toml`

2. Generate a deployment plan:
```bash
clarinet deployments generate --testnet
```

3. Apply the deployment:
```bash
clarinet deployments apply -p deployments/default.testnet-plan.yaml
```

### Deploying to Mainnet

1. Configure your mainnet settings in `settings/Mainnet.toml`

2. Ensure you have sufficient STX for deployment fees

3. Generate a deployment plan:
```bash
clarinet deployments generate --mainnet
```

4. Review the deployment plan carefully

5. Apply the deployment:
```bash
clarinet deployments apply -p deployments/default.mainnet-plan.yaml
```

### Post-Deployment Verification

After deployment, verify the contract by calling read-only functions:

```bash
clarinet console
```

```clarity
(contract-call? .VoteGrade get-proposal-count)
;; Should return u0 for a fresh deployment
```

## Security Notes

### Authorization Controls

- **Contract Owner**: The `CONTRACT-OWNER` is set to `tx-sender` at deployment time and cannot be changed
- **Proposal Closure**: Only the proposal creator or contract owner can close a proposal
- **Vote Prevention**: Users cannot vote multiple times on the same proposal

### Considerations

1. **Immutable Owner**: The contract owner is set at deployment and cannot be transferred. Ensure the deploying wallet is secure and properly managed.

2. **No Vote Modification**: Once a vote is cast, it cannot be changed or removed. Users should vote carefully.

3. **Grade Finality**: Once a proposal is closed and graded, the grade is permanent and cannot be modified.

4. **No Proposal Deletion**: Proposals cannot be deleted once created. All proposal data remains on-chain permanently.

5. **Integer Division**: Grade calculations use integer division, which may result in slight precision loss at edge cases.

6. **Block Height Dependency**: Proposal creation timestamps use `stacks-block-height`, which reflects Stacks blocks, not wall-clock time.

### Recommendations

- Always verify proposal details before closing
- Monitor creator statistics for unusual patterns
- Consider the immutability of on-chain data when creating proposals
- Test thoroughly on devnet and testnet before mainnet deployment

## Testing

Run the test suite using Clarinet:

```bash
cd VoteGrade_contract
clarinet test
```

Or using vitest:

```bash
npm test
```

Test files are located in the `tests/` directory.

## Contributing

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/your-feature`)
3. Commit your changes (`git commit -am 'Add new feature'`)
4. Push to the branch (`git push origin feature/your-feature`)
5. Create a Pull Request

## License

This project is open source. Please check the repository for license information.

## Support

For questions, issues, or feature requests, please open an issue in the GitHub repository.
