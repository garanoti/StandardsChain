# StandardsChain

StandardsChain is a decentralized governance system for industry protocols and compliance requirements built on the Stacks blockchain using Clarity smart contracts. It enables organizations to propose, vote on, and implement standardized protocols and compliance requirements in a transparent, decentralized manner.

## Features

- **Decentralized Governance**: Stakeholder-driven voting system for protocol and compliance decisions
- **Stakeholder Registration**: Organizations and individuals can register with stake-weighted voting power
- **Proposal Management**: Create, vote on, and execute proposals for protocols, compliance standards, and governance changes
- **Compliance Standards Registry**: Maintain a decentralized registry of approved compliance standards
- **Protocol Registry**: Store and manage industry protocol specifications
- **Reputation System**: Track stakeholder reputation to influence voting power
- **Time-locked Voting**: Proposals have defined voting periods with automatic finalization
- **Stake-weighted Voting**: Voting power proportional to staked STX tokens

## Technical Specifications

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity 2.0
- **Epoch**: 2.5
- **Minimum Stake**: 1 STX (1,000,000 microSTX)
- **Voting Duration**: 144 blocks (~24 hours)
- **Approval Threshold**: 50% of total votes
- **Contract Version**: 1.0.0

## Installation

### Prerequisites

- [Clarinet](https://docs.hiro.so/clarinet) - Clarity smart contract development environment
- [Node.js](https://nodejs.org/) (v16 or higher)
- [Git](https://git-scm.com/)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd StandardsChain
```

2. Navigate to the contract directory:
```bash
cd StandardsChain_contract
```

3. Install dependencies:
```bash
npm install
```

4. Check contract syntax:
```bash
clarinet check
```

## Usage Examples

### Register as a Stakeholder

```clarity
;; Register as an individual stakeholder with 2 STX stake
(contract-call? .StandardsChain register-stakeholder u2000000 false)

;; Register as an organization with 10 STX stake
(contract-call? .StandardsChain register-stakeholder u10000000 true)
```

### Create a Proposal

```clarity
;; Create a compliance standard proposal
(contract-call? .StandardsChain create-proposal
  "ISO 27001 Security Standard"
  "Implementation of ISO 27001 information security management standard for blockchain applications"
  "compliance"
)

;; Create a protocol proposal
(contract-call? .StandardsChain create-proposal
  "Decentralized Identity Protocol"
  "Standard protocol for decentralized identity verification and management"
  "protocol"
)
```

### Vote on a Proposal

```clarity
;; Vote in favor of proposal ID 1
(contract-call? .StandardsChain vote-on-proposal u1 true)

;; Vote against proposal ID 1
(contract-call? .StandardsChain vote-on-proposal u1 false)
```

### Finalize and Execute Proposals

```clarity
;; Finalize proposal after voting period ends
(contract-call? .StandardsChain finalize-proposal u1)

;; Execute approved proposal (register standard/protocol)
(contract-call? .StandardsChain execute-proposal u1 "ISO-27001-v1" none)
```

## Contract Functions Documentation

### Public Functions

#### `register-stakeholder`
Register as a stakeholder to participate in governance.
- **Parameters**: `stake (uint)`, `is-organization (bool)`
- **Requirements**: Minimum 1 STX stake
- **Returns**: `(response bool uint)`

#### `create-proposal`
Create a new governance proposal.
- **Parameters**: `title (string-ascii 100)`, `description (string-ascii 500)`, `proposal-type (string-ascii 50)`
- **Valid Types**: "protocol", "compliance", "governance"
- **Requirements**: Must be registered stakeholder
- **Returns**: `(response uint uint)` - proposal ID

#### `vote-on-proposal`
Cast a vote on an active proposal.
- **Parameters**: `proposal-id (uint)`, `support (bool)`
- **Requirements**: Must be registered stakeholder, proposal must be active
- **Returns**: `(response bool uint)`

#### `finalize-proposal`
Finalize proposal after voting period ends.
- **Parameters**: `proposal-id (uint)`
- **Requirements**: Voting period must be completed
- **Returns**: `(response (string-ascii 20) uint)` - final status

#### `execute-proposal`
Execute an approved proposal to register standards or protocols.
- **Parameters**: `proposal-id (uint)`, `item-id (string-ascii 50)`, `specification (optional string-ascii 1000)`
- **Requirements**: Proposal must be approved, caller must be proposer
- **Returns**: `(response (string-ascii 30) uint)`

### Read-Only Functions

#### `get-proposal`
Retrieve proposal details by ID.
- **Parameters**: `proposal-id (uint)`
- **Returns**: Proposal data or none

#### `get-stakeholder`
Get stakeholder information.
- **Parameters**: `stakeholder (principal)`
- **Returns**: Stakeholder data or none

#### `get-vote`
Get vote details for a specific proposal and voter.
- **Parameters**: `proposal-id (uint)`, `voter (principal)`
- **Returns**: Vote data or none

#### `get-compliance-standard`
Retrieve compliance standard by ID.
- **Parameters**: `standard-id (string-ascii 50)`
- **Returns**: Standard data or none

#### `get-protocol`
Retrieve protocol by ID.
- **Parameters**: `protocol-id (string-ascii 50)`
- **Returns**: Protocol data or none

#### `is-proposal-active`
Check if a proposal is currently active.
- **Parameters**: `proposal-id (uint)`
- **Returns**: `bool`

## Deployment Guide

### Local Development

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy contract:
```clarity
::deploy_contracts
```

### Testnet Deployment

1. Configure testnet settings in `settings/Testnet.toml`

2. Deploy to testnet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Configure mainnet settings in `settings/Mainnet.toml`

2. Deploy to mainnet:
```bash
clarinet deployments generate --mainnet
clarinet deployments apply --mainnet
```

## Testing

Run the test suite:

```bash
# Run all tests
npm test

# Run tests with coverage report
npm run test:report

# Watch mode for development
npm run test:watch
```

## Security Notes

### Access Controls
- Only registered stakeholders can create proposals and vote
- Minimum stake requirement prevents spam proposals
- Proposal execution restricted to original proposer

### Economic Security
- Stake-weighted voting aligns incentives with token holdings
- Reputation system provides additional governance weight
- Time-locked voting periods prevent manipulation

### Data Validation
- All inputs are validated for length and format
- Proposal types are restricted to predefined categories
- Vote counting is mathematically verified

### Best Practices
- Always verify stakeholder registration before participating
- Monitor proposal voting periods to avoid missing votes
- Validate proposal details before voting
- Use appropriate stake amounts for voting weight

## Error Codes

- `u1` - `ERR_NOT_AUTHORIZED`: Caller not authorized for action
- `u2` - `ERR_INVALID_PROPOSAL`: Proposal data is invalid
- `u3` - `ERR_PROPOSAL_NOT_FOUND`: Proposal ID does not exist
- `u4` - `ERR_VOTING_CLOSED`: Voting period has ended
- `u5` - `ERR_ALREADY_VOTED`: User has already voted on proposal
- `u6` - `ERR_INSUFFICIENT_STAKE`: Stake amount below minimum required
- `u7` - `ERR_PROPOSAL_EXPIRED`: Proposal voting period has expired

## Contributing

1. Fork the repository
2. Create a feature branch
3. Implement changes with tests
4. Submit a pull request

## License

This project is licensed under the ISC License.

## Support

For questions and support, please create an issue in the repository or contact the development team.