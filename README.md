# CurriculumVote

Educational pathway governance protocol for academic program development and course offering prioritization via stakeholder voting and curriculum oracles.

## Overview

CurriculumVote is a decentralized governance system built on the Stacks blockchain that enables educational institutions to manage curriculum development through transparent, weighted voting mechanisms. The protocol facilitates stakeholder participation in academic program planning, course offering decisions, and curriculum prioritization using oracle-integrated data for evidence-based decision making.

## Features

- **Multi-Stakeholder Governance**: Role-based system supporting administrators, faculty, students, industry partners, and oracles
- **Weighted Voting System**: Configurable voting weights based on stakeholder roles and expertise
- **Proposal Management**: Create, vote on, and finalize curriculum proposals with automated outcome determination
- **Course Management**: Add, update, and prioritize course offerings with enrollment tracking
- **Oracle Integration**: Submit and retrieve external data (industry demand, enrollment predictions) for informed decision-making
- **Time-Bound Voting**: Automatic voting period enforcement with configurable duration
- **Enrollment System**: Student registration and capacity management for courses
- **Transparency**: All votes, proposals, and decisions permanently recorded on-chain
- **Quorum Requirements**: Configurable minimum participation thresholds for valid decisions

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Version**: 1.0.0
- **Clarity Version**: 3
- **Contract Name**: CurriculumVote

### Stakeholder Roles

| Role | ID | Description |
|------|-------|-------------|
| Admin | 1 | Contract owner with administrative privileges |
| Faculty | 2 | Academic staff members |
| Student | 3 | Enrolled students with voting rights |
| Industry | 4 | Industry partners and advisors |
| Oracle | 5 | Authorized data providers |

### Proposal Statuses

| Status | ID | Description |
|--------|-------|-------------|
| Proposed | 1 | Initial proposal state |
| Voting | 2 | Active voting period |
| Approved | 3 | Proposal passed by majority |
| Rejected | 4 | Proposal failed to achieve majority |
| Implemented | 5 | Approved proposal executed |

### Default Configuration

- **Voting Period**: 1008 blocks (~1 week with 10-minute blocks)
- **Minimum Quorum**: 50% stakeholder participation
- **Max Course IDs per Proposal**: 10
- **Max Students per Course**: Configurable per course

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js (v14 or higher)
- Stacks wallet for deployment

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd CurriculumVote
```

2. Navigate to the contract directory:
```bash
cd CurriculumVote_contract
```

3. Install dependencies:
```bash
npm install
```

4. Check contract syntax:
```bash
clarinet check
```

5. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### Register as a Stakeholder

```clarity
;; Register as a faculty member with voting weight of 10
(contract-call? .CurriculumVote register-stakeholder u2 u10)
```

### Create a Curriculum Proposal

```clarity
;; Create a proposal for new computer science courses
(contract-call? .CurriculumVote create-proposal
  "AI & Machine Learning Curriculum"
  u"Proposal to add artificial intelligence and machine learning courses to the CS program. Includes foundational ML, deep learning, and applied AI ethics courses."
  (list u1 u2 u3)
)
```

### Start Voting on a Proposal

```clarity
;; Admin starts voting on proposal ID 1
(contract-call? .CurriculumVote start-voting u1)
```

### Cast a Vote

```clarity
;; Vote in favor of proposal ID 1
(contract-call? .CurriculumVote cast-vote u1 true)

;; Vote against proposal ID 1
(contract-call? .CurriculumVote cast-vote u1 false)
```

### Finalize a Proposal

```clarity
;; Admin finalizes proposal after voting period ends
(contract-call? .CurriculumVote finalize-proposal u1)
```

### Add a Course

```clarity
;; Add a new course offering
(contract-call? .CurriculumVote add-course
  "Introduction to Machine Learning"
  "CS401"
  u"Comprehensive introduction to machine learning algorithms, supervised and unsupervised learning, and practical applications."
  u4
  "Fall 2024"
  (some 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
  u30
)
```

### Enroll in a Course

```clarity
;; Student enrolls in course ID 1
(contract-call? .CurriculumVote enroll-course u1)
```

### Submit Oracle Data

```clarity
;; Oracle submits industry demand data
(contract-call? .CurriculumVote submit-oracle-data
  u1
  "industry-demand"
  u85
  u"Tech industry demand score for AI/ML skills based on job market analysis"
)
```

## Contract Functions Documentation

### Public Functions

#### Stakeholder Management

**`register-stakeholder`**
```clarity
(register-stakeholder (role uint) (voting-weight uint))
```
Registers caller as a stakeholder with specified role and voting weight.
- **Parameters**: role (1-5), voting-weight (uint)
- **Returns**: `(response bool uint)`
- **Errors**: `err-already-exists`, `err-invalid-status`

**`update-stakeholder`** (Admin only)
```clarity
(update-stakeholder (stakeholder principal) (active bool) (new-weight uint))
```
Updates stakeholder status and voting weight.
- **Access**: Contract owner only
- **Parameters**: stakeholder address, active status, new voting weight
- **Returns**: `(response bool uint)`

#### Proposal Management

**`create-proposal`**
```clarity
(create-proposal (title (string-ascii 100)) (description (string-utf8 500)) (course-ids (list 10 uint)))
```
Creates a new curriculum proposal.
- **Parameters**: title, description, list of course IDs
- **Returns**: `(response bool uint)`
- **Requires**: Active stakeholder status

**`start-voting`** (Admin only)
```clarity
(start-voting (proposal-id uint))
```
Initiates voting period for a proposal.
- **Access**: Contract owner only
- **Parameters**: proposal ID
- **Returns**: `(response bool uint)`

**`cast-vote`**
```clarity
(cast-vote (proposal-id uint) (vote-for bool))
```
Casts a weighted vote on an active proposal.
- **Parameters**: proposal ID, vote direction (true=for, false=against)
- **Returns**: `(response bool uint)`
- **Errors**: `err-already-voted`, `err-voting-closed`, `err-not-stakeholder`

**`finalize-proposal`** (Admin only)
```clarity
(finalize-proposal (proposal-id uint))
```
Finalizes voting and determines outcome based on vote totals.
- **Access**: Contract owner only
- **Parameters**: proposal ID
- **Returns**: `(response bool uint)`
- **Requires**: Voting period must be ended

#### Course Management

**`add-course`** (Admin only)
```clarity
(add-course (name (string-ascii 100)) (code (string-ascii 20)) (description (string-utf8 500)) (credits uint) (semester (string-ascii 20)) (instructor (optional principal)) (max-students uint))
```
Adds a new course offering to the system.
- **Access**: Contract owner only
- **Returns**: `(response bool uint)`

**`update-course-priority`** (Admin only)
```clarity
(update-course-priority (course-id uint) (priority-score uint))
```
Updates the priority score for course scheduling.
- **Access**: Contract owner only
- **Returns**: `(response bool uint)`

**`enroll-course`**
```clarity
(enroll-course (course-id uint))
```
Enrolls student in a course.
- **Parameters**: course ID
- **Returns**: `(response bool uint)`
- **Requires**: Student role, course capacity available
- **Errors**: `err-already-exists`, `err-invalid-status`

#### Oracle Functions

**`submit-oracle-data`** (Oracle only)
```clarity
(submit-oracle-data (data-id uint) (data-type (string-ascii 50)) (value uint) (metadata (string-utf8 200)))
```
Submits external data for curriculum decision support.
- **Access**: Oracle role only
- **Parameters**: data ID, data type, value, metadata
- **Returns**: `(response bool uint)`

#### Configuration

**`set-voting-period`** (Admin only)
```clarity
(set-voting-period (new-period uint))
```
Updates the default voting period in blocks.

**`set-min-quorum`** (Admin only)
```clarity
(set-min-quorum (new-quorum uint))
```
Updates the minimum quorum requirement (0-100).

### Read-Only Functions

**`get-stakeholder`**
```clarity
(get-stakeholder (stakeholder principal))
```
Returns stakeholder information.

**`get-proposal`**
```clarity
(get-proposal (proposal-id uint))
```
Returns complete proposal details.

**`get-vote`**
```clarity
(get-vote (proposal-id uint) (voter principal))
```
Returns vote information for a specific voter and proposal.

**`get-course`**
```clarity
(get-course (course-id uint))
```
Returns course details.

**`get-oracle-data`**
```clarity
(get-oracle-data (data-id uint))
```
Returns oracle data entry.

**`get-enrollment`**
```clarity
(get-enrollment (course-id uint) (student principal))
```
Returns enrollment status for a student in a course.

**`get-proposal-count`**
```clarity
(get-proposal-count)
```
Returns total number of proposals created.

**`get-course-count`**
```clarity
(get-course-count)
```
Returns total number of courses created.

**`get-voting-period`**
```clarity
(get-voting-period)
```
Returns current voting period configuration.

**`get-min-quorum`**
```clarity
(get-min-quorum)
```
Returns current minimum quorum setting.

**`is-voting-active`**
```clarity
(is-voting-active (proposal-id uint))
```
Checks if voting is currently active for a proposal.

**`get-vote-summary`**
```clarity
(get-vote-summary (proposal-id uint))
```
Returns aggregated vote statistics for a proposal.

## Deployment Guide

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`:
```toml
[network]
name = "testnet"
```

2. Deploy using Clarinet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Review and update `settings/Mainnet.toml` with production parameters

2. Thoroughly test all functionality on testnet first

3. Deploy to mainnet:
```bash
clarinet deployments generate --mainnet
clarinet deployments apply --mainnet
```

4. Verify contract deployment:
```bash
clarinet deployments check --mainnet
```

### Post-Deployment Setup

1. Register initial stakeholders (administrators, faculty)
2. Configure voting period if different from default
3. Set minimum quorum based on institutional requirements
4. Register authorized oracle addresses
5. Create initial course offerings
6. Document contract address for frontend integration

## Security Considerations

### Access Control

- **Owner-Only Functions**: Critical administrative functions restricted to contract owner
- **Role-Based Permissions**: Stakeholder actions limited by role assignment
- **Active Status Checks**: Inactive stakeholders cannot participate in governance

### Vote Integrity

- **Double-Vote Prevention**: Each stakeholder can vote only once per proposal
- **Time-Lock Enforcement**: Votes only accepted during active voting period
- **Immutable Records**: All votes permanently recorded on-chain

### Data Validation

- **Input Bounds**: String lengths and numeric ranges validated
- **Status Transitions**: Proposal status changes follow defined workflow
- **Enrollment Limits**: Course capacity enforced to prevent over-enrollment

### Known Limitations

- **No Vote Delegation**: Stakeholders cannot delegate voting rights
- **Fixed Voting Weights**: Weights set at registration, updatable only by admin
- **No Proposal Amendments**: Proposals cannot be modified after creation
- **Single Oracle per Data Entry**: No consensus mechanism for oracle data

### Best Practices

1. **Regular Audits**: Review stakeholder registrations and voting patterns
2. **Oracle Verification**: Validate oracle data sources before relying on submissions
3. **Backup Contract Owner**: Consider multi-sig wallet for contract ownership
4. **Transparent Communication**: Document all proposals thoroughly before voting
5. **Gradual Rollout**: Start with non-critical decisions before high-stakes proposals
6. **Monitoring**: Track voting participation to ensure meaningful quorum

## Data Structures

### Stakeholder
```clarity
{
  role: uint,
  voting-weight: uint,
  registered-at: uint,
  active: bool
}
```

### Proposal
```clarity
{
  proposer: principal,
  title: (string-ascii 100),
  description: (string-utf8 500),
  course-ids: (list 10 uint),
  created-at: uint,
  voting-ends-at: uint,
  status: uint,
  votes-for: uint,
  votes-against: uint,
  total-voters: uint
}
```

### Course
```clarity
{
  name: (string-ascii 100),
  code: (string-ascii 20),
  description: (string-utf8 500),
  credits: uint,
  priority-score: uint,
  semester: (string-ascii 20),
  instructor: (optional principal),
  max-students: uint,
  enrolled-count: uint,
  active: bool
}
```

### Oracle Data
```clarity
{
  oracle: principal,
  data-type: (string-ascii 50),
  value: uint,
  metadata: (string-utf8 200),
  submitted-at: uint
}
```

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Caller is not contract owner |
| u101 | err-not-found | Requested resource not found |
| u102 | err-unauthorized | Caller lacks required permissions |
| u103 | err-already-exists | Resource already exists |
| u104 | err-invalid-vote | Invalid vote parameters |
| u105 | err-voting-closed | Voting period has ended |
| u106 | err-voting-active | Voting is still in progress |
| u107 | err-already-voted | Stakeholder has already voted |
| u108 | err-not-stakeholder | Caller is not a registered stakeholder |
| u109 | err-invalid-status | Invalid status or state transition |

## Contributing

Contributions are welcome! Please ensure:

1. All code follows Clarity best practices
2. Functions include comprehensive documentation
3. Security implications are considered and documented
4. Test coverage for new functionality
5. README updated with new features

## License

This project is provided as-is for educational and institutional use.

## Support

For issues, questions, or feature requests, please open an issue in the repository.

---

Built with Clarity on Stacks blockchain for transparent, decentralized educational governance.
