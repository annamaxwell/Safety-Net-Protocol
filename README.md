# Harbor Alliance

## Overview

Harbor Alliance enables communities to create their own responsive safety nets through "safe harbors" - cooperative structures that provide rapid financial support during emergencies. Unlike traditional assistance systems that are slow and bureaucratic, Harbor Alliance puts communities in control with transparent rules, guardian oversight, and programmatic enforcement.

### Key Features

- **Decentralized Safe Harbors**: Communities create and manage their own cooperative funds
- **Commitment-Based Membership**: Allies contribute funds that pool together for mutual aid
- **Guardian Governance**: Trusted community members oversee operations and judge appeals
- **Time-Bound Operations**: Built-in deadlines ensure accountability and timely responses
- **Complete Transparency**: Immutable audit trail of all actions and decisions
- **Programmatic Security**: Smart contract enforcement prevents misuse and conflicts of interest

## Use Cases

Harbor Alliance is designed for communities that need flexible, responsive mutual aid:

- **Freelancer Collectives**: Coverage for income gaps between projects
- **Neighborhood Associations**: Local emergency assistance funds
- **Professional Networks**: Support during career transitions
- **Student Cooperatives**: Educational emergency funds
- **Diaspora Communities**: Cross-border family assistance
- **Small Business Alliances**: Equipment or inventory emergency coverage

## Architecture

### Core Components

```
Harbor Alliance
│
├── Safe Harbors
│   ├── Fund pool management
│   ├── Ally registry
│   ├── Guardian governance
│   └── Configuration (commitment, thresholds, windows)
│
├── Aid Appeals
│   ├── Emergency requests
│   ├── Amount validation
│   ├── Time window checks
│   └── Resolution tracking
│
└── Action Traces
    ├── Immutable audit log
    ├── Operation tracking
    └── Participant history
```

### Data Structures

#### Safe Harbor
```clarity
{
  title: (string-ascii 50),
  fund-pool: uint,
  commitment: uint,
  aid-threshold: uint,
  allies: (list 200 principal),
  guardian: principal,
  response-window: uint,
  genesis-time: uint
}
```

#### Aid Appeal
```clarity
{
  harbor-num: uint,
  appellant: principal,
  aid-sought: uint,
  resolution: bool,
  timestamp: uint
}
```

#### Action Trace
```clarity
{
  action: (string-ascii 20),
  harbor-num: (optional uint),
  appeal-num: (optional uint),
  actor: (optional principal),
  figure: (optional uint)
}
```

## 🚀 Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) for local development and testing
- [Stacks Wallet](https://www.hiro.so/wallet) (Hiro or Xverse) for mainnet interaction
- Basic understanding of Clarity smart contracts

### Installation

1. **Clone the repository**
```bash
git clone https://github.com/annamaxwell/Safety-Net-Protocol.git
cd Safety-Net-Protocol
```

2. **Install dependencies**
```bash
clarinet install
```

3. **Run tests**
```bash
clarinet test
```

4. **Start local development environment**
```bash
clarinet integrate
```

### Quick Start

Here's a complete example of setting up and using a harbor:

```clarity
;; 1. Initialize the network (one-time, by initiator only)
(contract-call? .harbor-alliance launch-alliance)

;; 2. Create a safe harbor
(contract-call? .harbor-alliance establish-harbor
  "Freelancer Safety Net"     ;; Harbor title
  u150000                      ;; 0.15 STX commitment per ally
  u600000                      ;; 0.6 STX maximum aid per appeal
  'SP1GUARDIAN...              ;; Guardian address
  u5184000)                    ;; 60-day response window

;; 3. Apply for membership (as an ally)
(contract-call? .harbor-alliance seek-alliance u1)

;; 4. Guardian approves membership
(contract-call? .harbor-alliance welcome-ally u1 'SP2ALLY...)

;; 5. Raise an emergency appeal (as ally)
(contract-call? .harbor-alliance raise-appeal u1 u500000)

;; 6. Guardian judges the appeal
(contract-call? .harbor-alliance judge-appeal u1 true)
```

## Detailed Usage

### Creating a Safe Harbor

When establishing a harbor, consider your community's needs:

```clarity
(establish-harbor
  title          ;; Descriptive name (max 50 chars)
  commitment     ;; Amount each ally contributes (in microSTX)
  aid-threshold  ;; Maximum aid per appeal (must be > commitment)
  guardian       ;; Principal address of guardian
  response-window) ;; Time in blocks (~10 min per block)
```

**Configuration Guidelines:**

| Harbor Size | Allies | Commitment | Aid Threshold | Response Window |
|------------|--------|------------|---------------|-----------------|
| Small      | 10-20  | 0.05-0.1 STX | 0.2-0.4 STX | 30 days |
| Medium     | 20-100 | 0.1-0.25 STX | 0.4-1 STX | 60 days |
| Large      | 100-200 | 0.25-0.5 STX | 1-2 STX | 90 days |

### Joining as an Ally

```clarity
;; Seek alliance (pays commitment to contract)
(contract-call? .harbor-alliance seek-alliance harbor-num)

;; Guardian must then welcome you
;; Your commitment joins the fund pool
```

**Important:** 
- Your commitment is held by the contract until welcomed
- Guardians cannot be allies in their own harbors
- Maximum 200 allies per harbor

### Raising an Appeal

When you need emergency assistance:

```clarity
(contract-call? .harbor-alliance raise-appeal
  harbor-num    ;; Your harbor's ID
  aid-sought)   ;; Amount needed (≤ aid-threshold)
```

**Appeal Requirements:**
- Must be an ally of the harbor
- Amount must not exceed aid-threshold
- Must be within response window from harbor creation
- Harbor must have sufficient funds

### Judging Appeals (Guardians)

```clarity
(contract-call? .harbor-alliance judge-appeal
  appeal-num    ;; Appeal to judge
  approved?)    ;; true = approve, false = deny

;; If approved: funds disbursed immediately
;; If denied: no funds transferred
;; Both outcomes are permanently recorded
```

**Guardian Responsibilities:**
- Review appeals within response window
- Ensure appeals meet community criteria
- Make fair and consistent decisions
- All judgments are publicly auditable

### Transferring Guardianship

```clarity
(contract-call? .harbor-alliance pass-guardianship
  harbor-num
  new-guardian-principal)

;; Only current guardian can transfer
;; Takes effect immediately
;; Recorded in action trace
```

## Querying Data

### Read-Only Functions

```clarity
;; View harbor details
(contract-call? .harbor-alliance view-harbor u1)
;; Returns: (optional safe-harbor)

;; View appeal details
(contract-call? .harbor-alliance view-appeal u1)
;; Returns: (optional aid-appeal)

;; View action trace
(contract-call? .harbor-alliance view-trace u1)
;; Returns: (optional action-trace)

;; Get total traces
(contract-call? .harbor-alliance view-traces-total)
;; Returns: uint
```

## Security Features

### Authorization Layers

- **Launch Alliance**: Only contract initiator
- **Establish Harbor**: Anyone (becomes guardian)
- **Seek Alliance**: Anyone (pays commitment)
- **Welcome Ally**: Harbor guardian only
- **Raise Appeal**: Harbor allies only
- **Judge Appeal**: Harbor guardian only
- **Pass Guardianship**: Current guardian only

### Financial Controls

- ✅ All commitments held in contract custody
- ✅ Balance verification before disbursements
- ✅ Aid thresholds prevent over-withdrawal
- ✅ Transparent fund pool tracking
- ✅ Guardian cannot be ally (prevents self-dealing)

### Temporal Enforcement

```clarity
;; Appeal submission deadline
valid-until = harbor.genesis-time + harbor.response-window

;; Judgment deadline
valid-until = appeal.timestamp + harbor.response-window
```

### Error Handling

16 distinct error codes provide clear feedback:

| Error | Code | Description |
|-------|------|-------------|
| `err-initiator-role` | u101 | Unauthorized alliance launch |
| `err-operational` | u102 | Network already active |
| `err-offline` | u103 | Network not initialized |
| `err-harbor-absent` | u104 | Invalid harbor reference |
| `err-capital-shortage` | u105 | Insufficient funds |
| `err-non-ally` | u106 | Not a harbor member |
| `err-appeal-absent` | u107 | Invalid appeal reference |
| `err-title-blank` | u108 | Empty harbor title |
| `err-commitment-zero` | u109 | Invalid commitment amount |
| `err-threshold-low` | u110 | Aid threshold too low |
| `err-identifier-bad` | u111 | Invalid ID parameter |
| `err-amount-bad` | u112 | Invalid amount parameter |
| `err-not-guardian` | u113 | Unauthorized guardian action |
| `err-guardian-self` | u114 | Guardian/ally conflict |
| `err-trace-absent` | u115 | Missing action trace |
| `err-expired-window` | u116 | Operation past deadline |

## Testing

### Running Tests

```bash
# Run all tests
clarinet test

# Run with coverage
clarinet test --coverage

# Run specific test file
clarinet test tests/harbor-alliance_test.ts
```

### Test Coverage

- ✅ Alliance launch authorization
- ✅ Harbor establishment validation
- ✅ Commitment payment processing
- ✅ Guardian approval workflow
- ✅ Appeal submission constraints
- ✅ Appeal judgment and disbursement
- ✅ Guardianship transfer
- ✅ Time window expiration
- ✅ Insufficient fund scenarios
- ✅ Role separation enforcement
- ✅ Edge cases and boundary conditions

### Integration Tests

```bash
# Complete harbor lifecycle
clarinet test tests/integration/full-lifecycle_test.ts

# Concurrent operations
clarinet test tests/integration/concurrent-appeals_test.ts

# Guardian transitions
clarinet test tests/integration/guardian-transfer_test.ts
```

## Monitoring & Analytics

### Key Metrics to Track

**Harbor Health:**
- Fund pool balance over time
- Number of active allies
- Appeal approval rate
- Average judgment time

**Community Engagement:**
- Appeals per month
- Ally retention rate
- Guardian transition frequency
- Fund sustainability ratio

**System Performance:**
- Transaction success rate
- Average gas costs
- Response window utilization
- Appeal resolution time

### Querying the Audit Trail

```clarity
;; Get all traces for a harbor
(map view-trace (list u1 u2 u3 u4 u5))

;; Filter by action type in application layer
;; Action types: "launch", "establish", "seek", "welcome",
;;               "raise", "judge", "transfer"
```

## Advanced Configuration

### Custom Response Windows

Response windows are measured in blocks (~10 minutes per block):

```clarity
;; 1 day = 144 blocks
;; 1 week = 1,008 blocks
;; 30 days = 4,320 blocks
;; 60 days = 8,640 blocks
;; 90 days = 12,960 blocks

;; Example: 45-day window
u6480
```

### Dynamic Aid Thresholds

Consider your community's risk profile:

**Conservative (2-4x commitment):**
- Lower risk of fund depletion
- More sustainable long-term
- May not cover all emergencies

**Moderate (4-6x commitment):**
- Balanced approach
- Covers most typical emergencies
- Requires active fund management

**Aggressive (6-10x commitment):**
- Maximum emergency coverage
- Higher depletion risk
- Requires larger ally base

### Multi-Harbor Strategies

Communities can create multiple harbors for different purposes:

```clarity
;; Harbor 1: Medical emergencies (high threshold)
(establish-harbor "Medical Fund" u200000 u2000000 guardian u7776000)

;; Harbor 2: Income gaps (moderate threshold)
(establish-harbor "Income Bridge" u100000 u500000 guardian u5184000)

;; Harbor 3: Equipment needs (low threshold)
(establish-harbor "Equipment Fund" u50000 u200000 guardian u2592000)
```

## Known Limitations

1. **Single Guardian Model**: Each harbor has one decision-maker (transferable)
2. **Fixed Parameters**: Cannot adjust commitment/threshold after creation
3. **No Auto-Renewal**: Commitments don't automatically renew
4. **Member Cap**: Maximum 200 allies per harbor
5. **Off-Chain Criteria**: Detailed appeal criteria documented separately


### Development Setup

```bash
# Fork and clone
git clone https://github.com/annamaxwell/Safety-Net-Protocol.git

# Create feature branch
git checkout -b feature/your-feature

# Make changes and test
clarinet test

# Submit pull request
```