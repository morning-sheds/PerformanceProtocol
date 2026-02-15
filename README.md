# PerformanceProtocol

A decentralized creative partnership voting contract built on the Stacks blockchain that enables community-driven curation of performer engagements and showcase collaborations through transparent voting mechanisms and reputation-based scoring systems.

## Overview

PerformanceProtocol is a Clarity smart contract designed to facilitate transparent decision-making for creative partnerships. The platform allows community members to propose, vote on, and approve performer engagements and showcase collaborations while maintaining a reputation system that rewards successful participants and weights voting power based on contribution history.

## Features

### Performer Registration and Reputation Management
- Performers can register with an initial reputation score of 50 points
- Reputation scores affect voting weight in proposal decisions
- Automatic reputation adjustments based on proposal outcomes
- Track successful collaborations and total votes received
- Contract owner can award additional reputation for external achievements

### Proposal System
- Create proposals for two types of initiatives:
  - **Engagement proposals**: For booking or featuring performers
  - **Collaboration proposals**: For showcase partnerships between curators and performers
- Each proposal includes title, description, and target performer
- Proposals remain active for approximately 24 hours (144 blocks at 10-minute block time)
- Automated status tracking (active, passed, rejected)

### Weighted Voting Mechanism
- Vote weight calculated based on voter reputation: `1 + (reputation / 10)`
- Prevents double voting on the same proposal
- Real-time vote tallying for transparent results
- Only active proposals accept votes
- Voting restricted to proposals within their voting period

### Collaboration Tracking
- Approved collaboration proposals automatically create collaboration records
- Track collaboration completion status
- Both curator and performer can mark collaborations as complete
- Successful completion awards +20 reputation points
- Maintains count of successful collaborations per performer

### Transparency and Accountability
- All proposals and votes stored on-chain
- Read-only functions for querying contract state
- Immutable voting records
- Public proposal and performer statistics

## Technical Specifications

### Blockchain
- **Platform**: Stacks blockchain
- **Language**: Clarity
- **Clarity Version**: 3
- **Epoch**: Latest

### Contract Constants

| Constant | Value | Description |
|----------|-------|-------------|
| `min-reputation` | 10 | Minimum reputation threshold |
| `proposal-duration` | 144 blocks | ~24 hours voting period |

### Error Codes

| Code | Error | Description |
|------|-------|-------------|
| u100 | `err-owner-only` | Operation restricted to contract owner |
| u101 | `err-not-found` | Requested resource does not exist |
| u102 | `err-already-voted` | Voter has already voted on this proposal |
| u103 | `err-already-exists` | Resource already exists |
| u104 | `err-not-authorized` | Caller lacks required permissions |
| u105 | `err-proposal-closed` | Proposal voting period has ended |
| u106 | `err-invalid-parameters` | Invalid input parameters provided |

### Data Structures

#### Performers Map
```clarity
{
    reputation: uint,
    total-votes-received: uint,
    successful-collaborations: uint,
    joined-at: uint
}
```

#### Proposals Map
```clarity
{
    proposer: principal,
    performer: principal,
    proposal-type: (string-ascii 20),
    title: (string-utf8 100),
    description: (string-utf8 500),
    votes-for: uint,
    votes-against: uint,
    created-at: uint,
    ends-at: uint,
    executed: bool,
    status: (string-ascii 10)
}
```

#### Collaborations Map
```clarity
{
    proposal-id: uint,
    performer: principal,
    curator: principal,
    approved-at: uint,
    completed: bool
}
```

## Installation

### Prerequisites

- Node.js v18 or higher
- Clarinet v2.0 or higher
- npm or yarn package manager

### Setup

1. Clone the repository:
```bash
git clone https://github.com/yourusername/PerformanceProtocol.git
cd PerformanceProtocol
```

2. Navigate to the contract directory:
```bash
cd PerformanceProtocol_contract
```

3. Install dependencies:
```bash
npm install
```

4. Run tests:
```bash
npm test
```

5. Run tests with coverage:
```bash
npm run test:report
```

6. Run tests in watch mode:
```bash
npm run test:watch
```

## Usage Examples

### Register as a Performer

```clarity
(contract-call? .PerformanceProtocol register-performer)
```

**Returns**: `(ok true)` on success, `err-already-exists` if already registered.

### Create an Engagement Proposal

```clarity
(contract-call? .PerformanceProtocol create-proposal
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7  ;; performer address
    "engagement"                                   ;; proposal type
    u"Summer Festival Performance"                 ;; title
    u"Propose booking this performer for the summer music festival headlining slot"  ;; description
)
```

**Returns**: `(ok proposal-id)` containing the new proposal ID.

### Create a Collaboration Proposal

```clarity
(contract-call? .PerformanceProtocol create-proposal
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7  ;; performer address
    "collaboration"                                ;; proposal type
    u"Gallery Showcase Partnership"                ;; title
    u"Collaboration between performer and gallery for exclusive showcase event"  ;; description
)
```

### Vote on a Proposal

```clarity
;; Vote in favor
(contract-call? .PerformanceProtocol vote-on-proposal u1 true)

;; Vote against
(contract-call? .PerformanceProtocol vote-on-proposal u1 false)
```

**Returns**: `(ok true)` on successful vote.

### Finalize a Proposal

```clarity
(contract-call? .PerformanceProtocol finalize-proposal u1)
```

**Returns**: `(ok true)` on successful finalization. Automatically creates collaboration record if the proposal type is "collaboration" and it passed.

### Complete a Collaboration

```clarity
(contract-call? .PerformanceProtocol complete-collaboration u1)
```

**Returns**: `(ok true)` on successful completion. Awards +20 reputation to the performer.

### Query Functions

#### Get Performer Information
```clarity
(contract-call? .PerformanceProtocol get-performer 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

#### Get Proposal Details
```clarity
(contract-call? .PerformanceProtocol get-proposal u1)
```

#### Check if Proposal is Active
```clarity
(contract-call? .PerformanceProtocol is-proposal-active u1)
```

#### Get Vote Information
```clarity
(contract-call? .PerformanceProtocol get-vote u1 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

#### Get Total Proposal Count
```clarity
(contract-call? .PerformanceProtocol get-proposal-count)
```

#### Get Total Performer Count
```clarity
(contract-call? .PerformanceProtocol get-performer-count)
```

#### Get Collaboration Details
```clarity
(contract-call? .PerformanceProtocol get-collaboration u1)
```

## Contract Functions Documentation

### Public Functions

#### `register-performer`
Registers the transaction sender as a performer in the system.

**Parameters**: None

**Returns**: `(ok true)` on success

**Initial Stats**:
- Reputation: 50
- Total votes received: 0
- Successful collaborations: 0
- Joined at: current block height

**Errors**:
- `err-already-exists`: Caller is already registered

---

#### `create-proposal`
Creates a new proposal for performer engagement or showcase collaboration.

**Parameters**:
- `performer` (principal): The performer being proposed for engagement/collaboration
- `proposal-type` (string-ascii 20): Either "engagement" or "collaboration"
- `title` (string-utf8 100): Proposal title
- `description` (string-utf8 500): Detailed proposal description

**Returns**: `(ok proposal-id)` containing the new proposal ID

**Errors**:
- `err-invalid-parameters`: Invalid proposal type
- `err-not-found`: Performer not registered

---

#### `vote-on-proposal`
Submits a weighted vote on an active proposal.

**Parameters**:
- `proposal-id` (uint): ID of the proposal to vote on
- `vote-for` (bool): true for approval, false for rejection

**Returns**: `(ok true)` on success

**Vote Weight Calculation**: `1 + (voter-reputation / 10)`

**Errors**:
- `err-not-found`: Proposal does not exist
- `err-already-voted`: Caller has already voted on this proposal
- `err-proposal-closed`: Proposal is no longer active or voting period ended

---

#### `finalize-proposal`
Finalizes a proposal after the voting period ends and updates statuses accordingly.

**Parameters**:
- `proposal-id` (uint): ID of the proposal to finalize

**Returns**: `(ok true)` on success

**Side Effects**:
- Updates proposal status to "passed" or "rejected"
- Awards +10 reputation to performer if passed
- Creates collaboration record if type is "collaboration" and passed
- Marks proposal as executed

**Errors**:
- `err-not-found`: Proposal does not exist
- `err-proposal-closed`: Voting period has not ended yet
- `err-already-exists`: Proposal already finalized

---

#### `complete-collaboration`
Marks a collaboration as completed by curator or performer.

**Parameters**:
- `collaboration-id` (uint): ID of the collaboration to complete

**Returns**: `(ok true)` on success

**Side Effects**:
- Awards +20 reputation to performer
- Increments successful collaborations count for performer
- Marks collaboration as completed

**Errors**:
- `err-not-found`: Collaboration does not exist
- `err-not-authorized`: Caller is neither curator nor performer
- `err-already-exists`: Collaboration already marked as complete

---

#### `award-reputation`
Allows contract owner to award reputation points for external achievements.

**Parameters**:
- `performer` (principal): The performer to award reputation
- `amount` (uint): Amount of reputation to award

**Returns**: `(ok true)` on success

**Errors**:
- `err-owner-only`: Caller is not the contract owner
- `err-not-found`: Performer not registered

---

### Read-Only Functions

#### `get-performer`
Retrieves performer profile information.

**Parameters**:
- `performer` (principal): Address of the performer

**Returns**: Performer data or none

---

#### `get-proposal`
Retrieves detailed proposal information.

**Parameters**:
- `proposal-id` (uint): ID of the proposal

**Returns**: Proposal data or none

---

#### `get-vote`
Retrieves vote information for a specific voter and proposal.

**Parameters**:
- `proposal-id` (uint): ID of the proposal
- `voter` (principal): Address of the voter

**Returns**: Vote data including vote direction and weight, or none

---

#### `get-collaboration`
Retrieves collaboration details.

**Parameters**:
- `collaboration-id` (uint): ID of the collaboration

**Returns**: Collaboration data or none

---

#### `get-proposal-count`
Returns the total number of proposals created.

**Returns**: `(ok uint)` containing total proposal count

---

#### `get-performer-count`
Returns the total number of registered performers.

**Returns**: `(ok uint)` containing total performer count

---

#### `is-proposal-active`
Checks whether a proposal is currently accepting votes.

**Parameters**:
- `proposal-id` (uint): ID of the proposal

**Returns**: `true` if active, `false` otherwise

**Active Criteria**:
- Status is "active"
- Current block height is less than proposal end block

## Deployment Guide

### Local Development (Devnet)

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy the contract:
```clarity
(contract-call? .PerformanceProtocol register-performer)
```

3. Interact with contract functions using the examples above.

### Testnet Deployment

1. Configure testnet settings in `settings/Testnet.toml`:
```toml
[network]
name = "testnet"
```

2. Deploy using Clarinet:
```bash
clarinet deploy --testnet
```

3. Verify deployment on [Stacks Explorer](https://explorer.stacks.co/?chain=testnet).

### Mainnet Deployment

1. Update `settings/Mainnet.toml` with production configuration.

2. Thoroughly test all contract functions on testnet.

3. Conduct security audit of contract code.

4. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

5. Verify contract on [Stacks Explorer](https://explorer.stacks.co/).

## Security Considerations

### Access Control
- Only contract owner can award external reputation points
- Only proposal curator or performer can complete collaborations
- Double-voting prevention enforced through vote tracking map

### Reputation System
- Reputation cannot go below zero (floor implemented in update function)
- Reputation changes are deterministic based on proposal outcomes
- Vote weight scales with reputation to reward active participants

### Proposal Integrity
- Proposals can only be finalized after voting period ends
- Proposals can only be executed once
- Proposal types strictly validated (engagement or collaboration only)
- Active status prevents voting on closed proposals

### Data Validation
- Performer existence verified before proposal creation
- UTF-8 string limits prevent data overflow
- Type constraints enforce valid proposal types

### Known Limitations
- No mechanism to revoke or cancel active proposals
- Reputation decay not implemented (scores only increase)
- No dispute resolution mechanism for collaboration completion
- Vote weight calculation could allow reputation farming
- No slashing mechanism for malicious behavior

### Best Practices
- Register as performer before creating proposals
- Allow full voting period before finalizing proposals
- Verify proposal details before voting
- Monitor proposal status before attempting to vote
- Only complete collaborations when work is genuinely finished

## Testing

The project includes comprehensive test coverage using Vitest and Clarinet SDK.

### Run All Tests
```bash
npm test
```

### Run Tests with Coverage Report
```bash
npm run test:report
```

### Watch Mode for Development
```bash
npm run test:watch
```

### Test Files Location
Tests are located in `tests/PerformanceProtocol.test.ts` and cover:
- Performer registration workflows
- Proposal creation and validation
- Voting mechanisms and weight calculations
- Proposal finalization logic
- Collaboration lifecycle
- Error handling and edge cases
- Reputation system mechanics

## Project Structure

```
PerformanceProtocol/
├── README.md
├── .gitignore
└── PerformanceProtocol_contract/
    ├── Clarinet.toml
    ├── package.json
    ├── tsconfig.json
    ├── vitest.config.js
    ├── contracts/
    │   └── PerformanceProtocol.clar
    ├── tests/
    │   └── PerformanceProtocol.test.ts
    ├── settings/
    │   ├── Devnet.toml
    │   ├── Testnet.toml
    │   └── Mainnet.toml
    └── .vscode/
        ├── settings.json
        └── tasks.json
```

## License

ISC

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Write tests for new functionality
4. Ensure all tests pass (`npm test`)
5. Commit changes with descriptive messages
6. Push to your fork (`git push origin feature/amazing-feature`)
7. Open a Pull Request

## Support

For issues, questions, or contributions, please open an issue on the GitHub repository.

## Version History

- **v1.0.0** - Initial release
  - Performer registration system
  - Proposal creation and voting
  - Weighted voting mechanism
  - Collaboration tracking
  - Reputation management system

## Acknowledgments

Built with Clarity smart contract language for the Stacks blockchain, enabling Bitcoin-secured decentralized applications for creative community governance.
