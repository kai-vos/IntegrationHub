# IntegrationHub

A decentralized cross-protocol integration proposal and reward system built on the Stacks blockchain. IntegrationHub enables ecosystem participants to propose, vote on, and reward integration proposals that bridge different protocols through community governance.

## Overview

IntegrationHub facilitates community-driven cross-protocol integrations by allowing participants to submit integration proposals, contribute rewards, vote on proposals, and claim rewards upon approval. The system ensures transparent governance and fair reward distribution for successful integration initiatives.

## Features

- **Proposal Creation**: Submit integration proposals with detailed descriptions and target protocols
- **Community Funding**: Ecosystem participants can contribute STX rewards to support proposals
- **Decentralized Voting**: Weighted voting system with configurable minimum vote thresholds
- **Automatic Finalization**: Proposals are approved or rejected based on vote outcomes
- **Reward Distribution**: Approved proposers can claim accumulated rewards
- **Contributor Tracking**: Transparent tracking of all contributors and their contributions
- **Time-bound Voting**: Configurable voting periods to ensure timely decision-making
- **Governance Controls**: Administrative functions to adjust system parameters

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Contract Version**: 1.0.0
- **Clarity Version**: 3
- **Epoch**: Latest

### Contract Architecture

The IntegrationHub contract consists of the following key components:

#### Data Structures

**Proposals Map**
- Stores comprehensive proposal information including proposer, title, description, target protocol, reward amount, voting results, status, timestamps, and claim status
- Maximum title length: 100 characters
- Maximum description length: 500 characters
- Maximum target protocol name: 50 characters

**Votes Map**
- Records individual votes with voter address, vote choice (for/against), and vote weight
- Prevents double voting by the same address

**Contributors Map**
- Tracks up to 50 contributors per proposal with their contribution amounts
- Enables transparent reward pool tracking

#### Constants

- `CONTRACT_OWNER`: Contract deployer address
- `ERR_UNAUTHORIZED` (u100): Caller lacks required permissions
- `ERR_PROPOSAL_NOT_FOUND` (u101): Proposal ID does not exist
- `ERR_PROPOSAL_ALREADY_EXISTS` (u102): Duplicate proposal detected
- `ERR_INVALID_AMOUNT` (u103): Amount must be greater than zero
- `ERR_PROPOSAL_NOT_APPROVED` (u104): Proposal not in approved state
- `ERR_ALREADY_VOTED` (u105): Voter has already cast a vote
- `ERR_VOTING_CLOSED` (u106): Voting period has ended or not yet started
- `ERR_REWARD_ALREADY_CLAIMED` (u107): Reward has been previously claimed
- `ERR_INSUFFICIENT_FUNDS` (u108): Insufficient balance for operation

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) v1.0.0 or higher
- [Node.js](https://nodejs.org/) v16 or higher (optional, for testing)
- [Stacks CLI](https://docs.stacks.co/docs/stacks-cli) (for deployment)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd IntegrationHub
```

2. Navigate to the contract directory:
```bash
cd IntegrationHub_contract
```

3. Install dependencies (if applicable):
```bash
npm install
```

4. Verify the contract syntax:
```bash
clarinet check
```

5. Run the Clarinet console for testing:
```bash
clarinet console
```

## Usage Examples

### Creating a Proposal

```clarity
(contract-call? .IntegrationHub create-proposal
    "DeFi Bridge Integration"
    "Implement a trustless bridge between Stacks and Ethereum DeFi protocols"
    "Ethereum-DeFi"
    u1440  ;; voting duration in blocks (approximately 10 days)
)
```

### Contributing Rewards

```clarity
(contract-call? .IntegrationHub contribute-reward
    u1  ;; proposal-id
    u1000000  ;; amount in microSTX (1 STX)
)
```

### Voting on a Proposal

```clarity
(contract-call? .IntegrationHub vote
    u1  ;; proposal-id
    true  ;; vote-for (true = yes, false = no)
    u100  ;; vote weight
)
```

### Finalizing a Proposal

```clarity
(contract-call? .IntegrationHub finalize-proposal
    u1  ;; proposal-id
)
```

### Claiming Rewards

```clarity
(contract-call? .IntegrationHub claim-reward
    u1  ;; proposal-id
)
```

### Reading Proposal Data

```clarity
;; Get proposal details
(contract-call? .IntegrationHub get-proposal u1)

;; Check vote status
(contract-call? .IntegrationHub has-voted u1 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Get proposal count
(contract-call? .IntegrationHub get-proposal-count)

;; Get contributors
(contract-call? .IntegrationHub get-proposal-contributors u1)

;; Get minimum votes required
(contract-call? .IntegrationHub get-min-votes-required)
```

## Contract Functions Documentation

### Public Functions

#### create-proposal
Creates a new integration proposal.

**Parameters:**
- `title` (string-ascii 100): Proposal title
- `description` (string-ascii 500): Detailed description
- `target-protocol` (string-ascii 50): Target protocol name
- `voting-duration` (uint): Duration in blocks

**Returns:** `(response uint uint)` - Proposal ID on success

**Requirements:**
- Voting duration must be greater than 0

#### contribute-reward
Contributes STX to a proposal's reward pool.

**Parameters:**
- `proposal-id` (uint): Target proposal ID
- `amount` (uint): Amount in microSTX

**Returns:** `(response bool uint)` - True on success

**Requirements:**
- Proposal must exist
- Amount must be greater than 0
- Caller must have sufficient STX balance

**Effects:**
- Transfers STX from contributor to contract
- Updates proposal reward amount
- Records contributor in tracking map

#### vote
Casts a weighted vote on a proposal.

**Parameters:**
- `proposal-id` (uint): Target proposal ID
- `vote-for` (bool): True for yes, false for no
- `weight` (uint): Vote weight

**Returns:** `(response bool uint)` - True on success

**Requirements:**
- Proposal must exist
- Caller must not have already voted
- Current block must be before voting end time
- Weight must be greater than 0

**Effects:**
- Records vote in votes map
- Updates proposal vote counts

#### finalize-proposal
Finalizes a proposal after voting period ends.

**Parameters:**
- `proposal-id` (uint): Target proposal ID

**Returns:** `(response bool uint)` - Approval status on success

**Requirements:**
- Proposal must exist
- Current block must be at or after voting end time

**Logic:**
- Approved if: total votes >= minimum required AND votes-for > votes-against
- Otherwise rejected

**Effects:**
- Updates proposal status to "approved" or "rejected"

#### claim-reward
Allows proposer to claim rewards for approved proposal.

**Parameters:**
- `proposal-id` (uint): Target proposal ID

**Returns:** `(response uint uint)` - Claimed amount on success

**Requirements:**
- Proposal must exist
- Caller must be the proposer
- Proposal must be approved
- Reward must not have been claimed
- Reward amount must be greater than 0

**Effects:**
- Transfers STX from contract to proposer
- Marks reward as claimed

### Read-Only Functions

#### get-proposal
Retrieves complete proposal data.

**Parameters:**
- `proposal-id` (uint): Proposal ID

**Returns:** `(optional {...})` - Proposal data or none

#### get-vote
Retrieves vote information for a specific voter.

**Parameters:**
- `proposal-id` (uint): Proposal ID
- `voter` (principal): Voter address

**Returns:** `(optional {vote: bool, weight: uint})` - Vote data or none

#### get-proposal-count
Returns total number of proposals created.

**Returns:** `uint` - Proposal counter

#### get-min-votes-required
Returns minimum votes required for proposal approval.

**Returns:** `uint` - Minimum vote threshold

#### has-voted
Checks if an address has voted on a proposal.

**Parameters:**
- `proposal-id` (uint): Proposal ID
- `voter` (principal): Voter address

**Returns:** `bool` - True if voted, false otherwise

#### get-proposal-contributors
Retrieves list of contributors for a proposal.

**Parameters:**
- `proposal-id` (uint): Proposal ID

**Returns:** `(list 50 {contributor: principal, amount: uint})` - Contributors list

### Administrative Functions

#### set-min-votes-required
Updates the minimum votes required for proposal approval.

**Parameters:**
- `new-min` (uint): New minimum vote threshold

**Returns:** `(response bool uint)` - True on success

**Requirements:**
- Caller must be contract owner
- New minimum must be greater than 0

## Deployment Guide

### Local Development (Devnet)

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy the contract:
```clarity
(contract-call? .IntegrationHub get-proposal-count)
```

### Testnet Deployment

1. Configure the Testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deploy --testnet
```

3. Verify deployment:
```bash
clarinet contracts check
```

### Mainnet Deployment

1. Review and update `settings/Mainnet.toml` with production parameters

2. Test thoroughly on testnet before mainnet deployment

3. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

4. Verify the contract on Stacks Explorer

### Post-Deployment Steps

1. Verify contract ownership
2. Set appropriate minimum vote threshold using `set-min-votes-required`
3. Document the deployed contract address
4. Set up monitoring for contract events
5. Prepare frontend integration (if applicable)

## Security Notes

### Access Control

- **Contract Owner Privileges**: Only the contract owner can modify governance parameters (minimum votes required)
- **Proposer Rights**: Only proposers can claim rewards for their approved proposals
- **Vote Integrity**: Double voting is prevented through vote tracking

### Financial Security

- **STX Transfers**: All STX transfers use Clarity's built-in `stx-transfer?` function with proper error handling
- **Reward Claims**: Single claim per proposal enforced via `reward-claimed` flag
- **Contributor Tracking**: Limited to 50 contributors per proposal to prevent unbounded storage

### Voting Security

- **Time Bounds**: Voting periods are enforced using block height
- **Vote Weight**: Callers specify their vote weight (integrate with token holdings in production)
- **Finalization**: Proposals can only be finalized after voting period ends

### Known Considerations

1. **Vote Weight Validation**: Current implementation trusts voter-supplied weight. Production deployments should integrate with token balances or governance tokens for weight calculation.

2. **Contributor Limit**: Maximum 50 contributors per proposal. Consider implementing contribution aggregation for high-participation proposals.

3. **Voting Period**: Once set at creation, voting period cannot be extended. Plan appropriate durations.

4. **Reward Distribution**: Rewards go entirely to the proposer. Consider implementing contributor reward sharing if needed.

5. **Proposal Status**: No mechanism to cancel or modify proposals after creation. Ensure careful proposal submission.

### Best Practices

- Always verify proposal details before contributing rewards
- Set reasonable voting durations (consider block production time)
- Monitor proposal status before finalization
- Validate vote weights match governance token holdings
- Test all operations on testnet before mainnet deployment
- Implement frontend validation for user inputs
- Set up event monitoring for contract activities
- Regular security audits recommended for production use

### Audit Recommendations

Before production deployment:
- Conduct formal security audit
- Implement comprehensive unit tests
- Perform load testing for high-volume scenarios
- Review economic attack vectors
- Validate governance parameter settings
- Test edge cases (zero amounts, maximum values, etc.)

## License

Please refer to the LICENSE file in the repository root for licensing information.

## Contributing

Contributions are welcome. Please submit pull requests or open issues for bugs and feature requests.

## Support

For questions and support, please open an issue in the repository or contact the development team.
