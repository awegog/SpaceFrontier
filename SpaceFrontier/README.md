# SpaceFrontier - Satellite Mission Crowdfunding

## 🛰️ Overview

SpaceFrontier is a decentralized crowdfunding platform for satellite missions and space exploration projects. Built on the Stacks blockchain, it enables mission directors to secure funding from space enthusiasts worldwide while ensuring accountability through phase-based progress tracking.

## 🎯 Key Features

- **Democratic Space Funding**: Enable grassroots space exploration projects
- **Phase-Based Development**: Track satellite missions through development stages
- **Launch Window Management**: Time-critical mission planning with deadline enforcement
- **Backer Protection**: Automatic refunds for terminated or delayed missions
- **Transparent Operations**: All mission activities recorded immutably on-chain
- **Proportional Disbursement**: Funds released as mission phases are cleared

## 🔄 How It Works

### For Mission Directors (Space Project Leaders)

1. **Initiate Mission**: Create satellite project with budget and phase requirements
2. **Accept Pledges**: Receive funding commitments from backers globally
3. **Clear Phases**: Complete development stages and update mission status
4. **Launch Success**: Access funds proportionally as phases are completed

### For Backers (Space Enthusiasts)

1. **Discover Missions**: Browse active satellite and space exploration projects
2. **Pledge Funds**: Commit STX tokens to support missions
3. **Monitor Progress**: Track phase completion in real-time
4. **Get Refunds**: Automatically reclaim pledges if missions terminate or lapse

## 📖 Smart Contract Functions

### Public Functions

#### `initiate-mission`
Creates a new satellite mission project.

```clarity
(initiate-mission (budget-requirement uint) (mission-phases uint) (launch-window uint))
```

**Parameters:**
- `budget-requirement`: Total STX tokens needed (must be > 0)
- `mission-phases`: Number of development phases (1-10)
- `launch-window`: Deadline in blocks (max 52,560 blocks ≈ 1 year)

**Returns:** `(ok mission-id)` on success

**Example:**
```clarity
;; Initiate CubeSat mission: 50,000 STX, 6 phases, 20,000 block window
(initiate-mission u50000 u6 u20000)
```

---

#### `pledge-to-mission`
Commit funds to support a satellite mission.

```clarity
(pledge-to-mission (mission-id uint) (pledge uint))
```

**Parameters:**
- `mission-id`: ID of the mission to support
- `pledge`: Amount of STX to pledge (must be > 0)

**Returns:** `(ok true)` if pledge accepted, `(ok false)` if budget reached

**Requirements:**
- Mission must be in PREPARATION phase
- Mission must not have lapsed
- Pledge must be > 0

---

#### `clear-phase`
Mark a mission development phase as complete (Mission Director only).

```clarity
(clear-phase (mission-id uint))
```

**Parameters:**
- `mission-id`: ID of the mission

**Returns:** `(ok true)` on successful phase completion

**Requirements:**
- Caller must be mission director
- Mission must be in PREPARATION phase
- Mission must not have lapsed
- Phases remaining to clear

---

#### `disburse-mission-funds`
Withdraw funds after all phases are cleared (Mission Director only).

```clarity
(disburse-mission-funds (mission-id uint))
```

**Parameters:**
- `mission-id`: ID of the mission

**Returns:** `(ok true)` if funds transferred successfully

**Requirements:**
- Caller must be mission director
- Mission must be in ORBITING phase
- Budget requirement must be met
- Mission must not have lapsed

---

#### `retrieve-pledge`
Reclaim pledge from terminated or lapsed mission (Backer only).

```clarity
(retrieve-pledge (mission-id uint))
```

**Parameters:**
- `mission-id`: ID of the mission

**Returns:** `(ok true)` if refund processed successfully

**Requirements:**
- Mission must be in PREPARATION phase
- Mission failed to complete phases OR lapsed beyond launch window

---

### Read-Only Functions

Query mission and pledge data:

```clarity
;; Get mission details
(map-get? satellite-missions mission-id)

;; Get backer pledge
(map-get? backer-pledges {mission-id: u1, backer: 'SP123...})
```

## 📊 Phase States

| State | Value | Description |
|-------|-------|-------------|
| `PHASE-PREPARATION` | u1 | Active development and funding phase |
| `PHASE-ORBITING` | u2 | All phases cleared, mission operational |
| `PHASE-TERMINATED` | u3 | Mission cancelled or aborted |
| `PHASE-LAPSED` | u4 | Launch window expired |

## ⚠️ Error Codes

| Error | Code | Description |
|-------|------|-------------|
| `ERR_MISSION_NOT_FOUND` | u400 | Mission ID does not exist |
| `ERR_BUDGET_EXCEEDED` | u401 | Mission has reached budget requirement |
| `ERR_MISSION_FAILURE` | u402 | Mission failed or was terminated |
| `ERR_NOT_MISSION_DIRECTOR` | u403 | Caller is not the mission director |
| `ERR_PHASES_INCOMPLETE` | u404 | Not all phases cleared |
| `ERR_INVALID_BUDGET` | u405 | Budget must be > 0 |
| `ERR_INVALID_PHASES` | u406 | Phases must be 1-10 |
| `ERR_INVALID_PLEDGE` | u407 | Pledge must be > 0 |
| `ERR_INVALID_MISSION_ID` | u408 | Mission ID is invalid |
| `ERR_INVALID_PHASE` | u409 | Operation not allowed in current phase |
| `ERR_MISSION_LAPSED` | u410 | Mission launch window has expired |
| `ERR_INVALID_LAUNCH_WINDOW` | u411 | Launch window must be 1-52,560 blocks |

## 💡 Usage Examples

### Example 1: Successful Mission Launch

```clarity
;; 1. Director initiates Earth observation satellite mission
(contract-call? .spacefrontier initiate-mission u100000 u5 u25000)
;; Returns: (ok u0) - Mission ID is 0

;; 2. Backers pledge funds
(contract-call? .spacefrontier pledge-to-mission u0 u30000)
(contract-call? .spacefrontier pledge-to-mission u0 u40000)
(contract-call? .spacefrontier pledge-to-mission u0 u30000)
;; Total: 100,000 STX pledged

;; 3. Director clears development phases
(contract-call? .spacefrontier clear-phase u0)  ;; Phase 1: Design
(contract-call? .spacefrontier clear-phase u0)  ;; Phase 2: Fabrication
(contract-call? .spacefrontier clear-phase u0)  ;; Phase 3: Testing
(contract-call? .spacefrontier clear-phase u0)  ;; Phase 4: Integration
(contract-call? .spacefrontier clear-phase u0)  ;; Phase 5: Launch prep
;; All phases cleared - status changes to ORBITING

;; 4. Director withdraws funds for launch
(contract-call? .spacefrontier disburse-mission-funds u0)
;; Funds transferred to mission director
```

### Example 2: Mission Termination with Refund

```clarity
;; 1. Initiate ambitious Mars probe mission
(contract-call? .spacefrontier initiate-mission u500000 u8 u30000)
;; Returns: (ok u1)

;; 2. Partial pledges received
(contract-call? .spacefrontier pledge-to-mission u1 u100000)

;; 3. Technical challenges, only 3 phases cleared
(contract-call? .spacefrontier clear-phase u1)
(contract-call? .spacefrontier clear-phase u1)
(contract-call? .spacefrontier clear-phase u1)

;; 4. Launch window expires (block-height > launch-window-end)

;; 5. Backer retrieves pledge
(contract-call? .spacefrontier retrieve-pledge u1)
;; Returns: (ok true) - 100,000 STX refunded
```

### Example 3: Multiple Concurrent Missions

```clarity
;; CubeSat constellation
(contract-call? .spacefrontier initiate-mission u25000 u4 u15000)

;; Weather satellite
(contract-call? .spacefrontier initiate-mission u75000 u6 u20000)

;; Communications relay
(contract-call? .spacefrontier initiate-mission u150000 u7 u30000)

;; Backers can support multiple missions
(contract-call? .spacefrontier pledge-to-mission u2 u10000)
(contract-call? .spacefrontier pledge-to-mission u3 u25000)
(contract-call? .spacefrontier pledge-to-mission u4 u50000)
```

## 🔒 Security Features

### Input Validation
- Budget requirements must be positive
- Phase count limited to 1-10 stages
- Launch windows capped at reasonable duration
- Mission IDs validated against counter

### Authorization
- Only mission directors can clear phases
- Only mission directors can disburse funds
- Only backers can retrieve their specific pledges

### State Management
- Phase transitions enforced logically
- Launch window checks prevent operations on lapsed missions
- Phase completion verified before fund disbursement

### Fund Safety
- Atomic STX transfers using `try!`
- Refunds only for terminated/lapsed missions
- Proportional fund release based on phase completion

## 🧪 Testing

### Unit Tests

```clarity
;; Test mission initiation
(define-public (test-initiate-mission)
  (let ((result (contract-call? .spacefrontier initiate-mission u50000 u5 u20000)))
    (asserts! (is-ok result) (err "Initiation failed"))
    (ok true)))

;; Test pledge
(define-public (test-pledge)
  (begin
    (contract-call? .spacefrontier initiate-mission u50000 u5 u20000)
    (let ((result (contract-call? .spacefrontier pledge-to-mission u0 u10000)))
      (asserts! (is-ok result) (err "Pledge failed"))
      (ok true))))

;; Test phase clearing
(define-public (test-clear-phase)
  (begin
    (contract-call? .spacefrontier initiate-mission u50000 u5 u20000)
    (let ((result (contract-call? .spacefrontier clear-phase u0)))
      (asserts! (is-ok result) (err "Phase clear failed"))
      (ok true))))
```

### Integration Scenarios

1. **Nominal Mission**: Initiate → Fund → Clear All Phases → Disburse
2. **Partial Funding**: Initiate → Partial Pledge → Lapse → Retrieve
3. **Multi-Mission**: Create and manage multiple concurrent projects
4. **Edge Cases**: Budget exact matches, final phase clearance

## 🚀 Deployment

### Prerequisites
- Stacks blockchain node access
- Clarity CLI tools (clarinet)
- STX tokens for deployment fees

### Deployment Steps

1. **Test Locally**
```bash
clarinet console
```

2. **Deploy to Testnet**
```bash
clarinet contract deploy spacefrontier --testnet
```

3. **Verify Functions**
```bash
clarinet contract call spacefrontier initiate-mission u100000 u5 u15000 --testnet
```

4. **Run Integration Tests**
- Create test missions with various parameters
- Test pledge mechanisms
- Verify phase clearing
- Confirm refund functionality

5. **Deploy to Mainnet**
```bash
clarinet contract deploy spacefrontier --mainnet
```

## 📈 Mission Categories

### Potential Use Cases

- **CubeSats**: Small satellite constellations
- **Earth Observation**: Climate and weather monitoring
- **Communications**: Internet connectivity satellites
- **Scientific Research**: Space telescopes and probes
- **Technology Demonstration**: Experimental spacecraft
- **Educational Missions**: University-led space projects

## 🌌 Future Enhancements

- Mission milestone media uploads (via IPFS integration)
- Multi-signature authorization for large missions
- Tiered backer rewards based on pledge amounts
- Mission success NFTs for backers
- Integration with real-time telemetry data
- Voting mechanisms for mission direction changes
- Cross-chain funding support

## 🤝 Contributing

We welcome contributions! Please:
- Follow Clarity coding standards
- Include comprehensive tests
- Document security considerations
- Maintain backward compatibility
