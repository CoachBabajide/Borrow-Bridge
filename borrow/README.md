# Credit Circle (credit-circle.clar)

A Clarity smart contract for decentralized peer-to-peer lending with collateral management, interest-based returns, automated credit scoring, and transparent repayment tracking.

## Overview

Credit Circle enables individuals to lend and borrow directly without banks or traditional financial intermediaries. Borrowers post loan requests with collateral, lenders fund attractive opportunities, and smart contracts enforce repayment terms while building on-chain credit histories.

## Features

- **Collateralized Loans**: Borrowers provide 80%+ collateral for security
- **Custom Interest Rates**: Borrowers set competitive rates to attract lenders
- **Flexible Terms**: Duration-based loans (weeks to years)
- **Automated Credit Scoring**: On-chain reputation based on repayment history
- **Repayment Tracking**: Progressive payments with completion percentage
- **Default Protection**: Lenders claim collateral on non-payment
- **Transparent Marketplace**: All loan terms publicly visible
- **No Intermediaries**: Direct peer-to-peer transactions

## Use Cases

- **Personal Loans**: Emergency funds, medical expenses, education
- **Business Capital**: Small business working capital, inventory purchase
- **Crypto Leverage**: Borrow against crypto holdings without selling
- **Debt Consolidation**: Refinance high-interest debt at better rates
- **Real Estate**: Down payments, property improvements
- **Equipment Financing**: Purchase tools, vehicles, machinery
- **Seasonal Cash Flow**: Bridge gaps for seasonal businesses
- **Investment Opportunities**: Quick capital for time-sensitive deals

## How It Works

### Borrower Journey
```
1. Create Loan Request
   ├─ Specify amount needed
   ├─ Set interest rate (% APR)
   ├─ Define duration (blocks)
   ├─ Lock collateral (min 80%)
   └─ Describe purpose

2. Wait for Lender
   ├─ Loan listed in marketplace
   └─ Lenders review and fund

3. Receive Funds
   ├─ Lender funds loan
   └─ Collateral locked in contract

4. Make Repayments
   ├─ Pay incrementally or lump sum
   ├─ Track progress (0-100%)
   └─ Build credit score

5. Complete Loan
   ├─ Final payment made
   ├─ Collateral returned
   └─ Credit score improves
```

### Lender Journey
```
1. Browse Marketplace
   ├─ View open loan requests
   ├─ Check borrower credit scores
   └─ Evaluate risk/return

2. Fund Loan
   ├─ Transfer principal to borrower
   ├─ Loan marked as active
   └─ Repayment schedule starts

3. Receive Repayments
   ├─ Progressive payments
   └─ Principal + interest returned

4. Handle Defaults
   ├─ If overdue and unpaid
   └─ Claim collateral as compensation
```

## Contract Functions

### Public Functions

#### `create-loan-request`
Borrower creates a new loan request with terms.

**Parameters:**
- `amount-requested` (uint): Loan principal amount
- `interest-rate` (uint): Annual rate in basis points (500 = 5%)
- `duration-blocks` (uint): Loan term in blocks
- `collateral-amount` (uint): Collateral locked (min 80% of loan)
- `purpose` (string-ascii 256): Loan description

**Returns:** Loan ID (uint)

**Example:**
```clarity
;; Request 1,000 tokens for 6 months at 8% interest
(contract-call? .credit-circle create-loan-request
    u1000000000          ;; 1,000 tokens
    u800                 ;; 8% interest (800 basis points)
    u26280               ;; ~6 months (26,280 blocks)
    u850000000           ;; 850 tokens collateral (85%)
    "Working capital for online store expansion - need inventory"
)
;; Returns: (ok u0)  <- Loan ID
;; Status: OPEN (awaiting lender)
```

#### `fund-loan`
Lender funds an open loan request.

**Parameters:**
- `loan-id` (uint): Loan to fund

**Returns:** Success boolean

**Restrictions:** Cannot fund own loan, loan must be OPEN

**Example:**
```clarity
;; Lender reviews loan #0 and decides to fund it
;; Borrower has 3 completed loans, 0 defaults
(contract-call? .credit-circle fund-loan u0)
;; Returns: (ok true)
;; Lender transfers 1,000 tokens
;; Borrower receives 1,000 tokens
;; Collateral (850 tokens) locked in contract
;; Total repayment due: 1,080 tokens (1,000 + 8%)
```

#### `make-repayment`
Borrower makes a payment toward loan.

**Parameters:**
- `loan-id` (uint): Loan being repaid
- `amount` (uint): Payment amount

**Returns:** Repayment result object

**Restrictions:** Only borrower can repay

**Example:**
```clarity
;; Month 1: Pay 180 tokens (partial payment)
(contract-call? .credit-circle make-repayment u0 u180000000)
;; Returns: (ok { repaid: false, collateral-returned: u0 })
;; Progress: 16.7% (180 / 1,080)

;; Month 2-5: Continue paying...

;; Month 6: Final payment of 180 tokens
(contract-call? .credit-circle make-repayment u0 u180000000)
;; Returns: (ok { repaid: true, collateral-returned: u850000000 })
;; ✅ Loan complete!
;; Collateral returned to borrower
;; Credit score: +1 loan completed, +1 on-time payment
```

#### `claim-default`
Lender claims collateral when borrower defaults.

**Parameters:**
- `loan-id` (uint): Defaulted loan

**Returns:** Collateral amount claimed

**Restrictions:** Only lender, must be overdue and unpaid

**Example:**
```clarity
;; 6 months pass, borrower paid only 400 of 1,080 tokens due

;; Check if overdue
(contract-call? .credit-circle is-loan-overdue-check u0)
;; Returns: (ok true)  <- Past due date!

;; Lender claims collateral
(contract-call? .credit-circle claim-default u0)
;; Returns: (ok { collateral-claimed: u850000000 })
;; Lender receives 850 tokens
;; Loss: 150 tokens (1,000 lent - 400 repaid - 850 collateral)
;; Borrower credit: +1 loan defaulted
```

### Read-Only Functions

#### `get-loan-request`
Retrieves loan request details.

**Parameters:**
- `loan-id` (uint)

**Returns:** Loan request object
```clarity
{
    borrower: principal,
    amount-requested: uint,
    interest-rate: uint,
    duration-blocks: uint,
    collateral-amount: uint,
    purpose: (string-ascii 256),
    created-at: uint,
    status: uint
}
```

#### `get-active-loan`
Retrieves active loan tracking details.

**Parameters:**
- `loan-id` (uint)

**Returns:** Active loan object
```clarity
{
    lender: principal,
    funded-at: uint,
    due-date: uint,
    total-repayment: uint,
    amount-repaid: uint,
    collateral-locked: uint,
    last-payment: uint
}
```

#### `get-borrower-loans`
Lists all loans for a borrower.

**Parameters:**
- `borrower` (principal)

**Returns:** List of loan IDs (up to 20)

#### `get-lender-loans`
Lists all loans funded by a lender.

**Parameters:**
- `lender` (principal)

**Returns:** List of loan IDs (up to 50)

#### `get-credit-score`
Retrieves user's credit history and score.

**Parameters:**
- `user` (principal)

**Returns:** Credit score object
```clarity
{
    total-borrowed: uint,
    total-repaid: uint,
    loans-completed: uint,
    loans-defaulted: uint,
    on-time-payments: uint,
    late-payments: uint
}
```

**Example:**
```clarity
(contract-call? .credit-circle get-credit-score 'SPBORROWER...)
;; Returns: {
;;   total-borrowed: u5000000000,    ;; 5,000 tokens lifetime
;;   total-repaid: u4500000000,      ;; 4,500 tokens repaid
;;   loans-completed: u3,            ;; 3 successful loans
;;   loans-defaulted: u0,            ;; 0 defaults
;;   on-time-payments: u3,           ;; 3 on-time
;;   late-payments: u0               ;; 0 late
;; }
;; Excellent credit: 100% repayment rate!
```

#### `calculate-repayment`
Calculate total repayment for given principal and rate.

**Parameters:**
- `principal-amount` (uint)
- `interest-rate` (uint): Rate in basis points

**Returns:** Total repayment amount

**Formula:** `Total = Principal + (Principal × Rate ÷ 10,000)`

**Example:**
```clarity
;; Calculate repayment for 1,000 tokens at 12%
(contract-call? .credit-circle calculate-repayment
    u1000000000
    u1200  ;; 12%
)
;; Returns: (ok u1120000000)  <- 1,120 tokens
;; Interest: 120 tokens
```

#### `is-loan-overdue-check`
Check if a loan is past its due date.

**Parameters:**
- `loan-id` (uint)

**Returns:** Boolean

#### `get-repayment-progress`
Shows detailed repayment progress.

**Parameters:**
- `loan-id` (uint)

**Returns:** Progress object
```clarity
{
    total-due: uint,
    amount-repaid: uint,
    remaining: uint,
    percentage-complete: uint
}
```

**Example:**
```clarity
(contract-call? .credit-circle get-repayment-progress u0)
;; Returns: {
;;   total-due: u1080000000,      ;; 1,080 tokens due
;;   amount-repaid: u540000000,   ;; 540 paid so far
;;   remaining: u540000000,       ;; 540 remaining
;;   percentage-complete: u50     ;; 50% complete
;; }
```

## Loan Status Codes

| Code | Status | Description |
|------|--------|-------------|
| u1 | OPEN | Loan request created, awaiting lender |
| u2 | FUNDED | Lender funded, awaiting repayment |
| u3 | ACTIVE | Same as FUNDED (in progress) |
| u4 | REPAID | Fully repaid, collateral returned |
| u5 | DEFAULTED | Overdue, collateral claimed by lender |

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u1600 | err-owner-only | Only admin can perform |
| u1601 | err-not-found | Loan not found |
| u1602 | err-insufficient-collateral | Collateral < 80% of loan |
| u1603 | err-already-funded | Loan already has lender |
| u1604 | err-not-borrower | Only borrower can perform |
| u1605 | err-not-lender | Only lender can perform |
| u1606 | err-loan-defaulted | Loan in default status |
| u1607 | err-invalid-parameters | Invalid input values |
| u1608 | err-repayment-complete | Loan already repaid |

## Complete Lending Journey Examples

### Example 1: Successful Small Business Loan

```clarity
;; === BORROWER: ALICE (BAKERY OWNER) ===

;; 1. Alice needs capital for new oven
(contract-call? .credit-circle create-loan-request
    u2000000000    ;; 2,000 tokens
    u1000          ;; 10% interest
    u52560         ;; 1 year
    u1800000000    ;; 1,800 tokens collateral (90%)
    "Commercial oven purchase for bakery expansion"
)
;; Returns: (ok u0)

;; === LENDER: BOB (CRYPTO INVESTOR) ===

;; 2. Bob reviews Alice's credit score
(contract-call? .credit-circle get-credit-score 'SPALICE...)
;; Returns: { loans-completed: u2, loans-defaulted: u0, ... }
;; Good borrower!

;; 3. Bob funds the loan
(contract-call? .credit-circle fund-loan u0)
;; Bob sends: 2,000 tokens
;; Alice receives: 2,000 tokens
;; Total repayment: 2,200 tokens (2,000 + 10%)

;; === REPAYMENT PHASE ===

;; 4. Month 1: Alice pays 200 tokens
(contract-call? .credit-circle make-repayment u0 u200000000)
;; Progress: 9% (200 / 2,200)

;; 5. Month 2-11: Alice pays 200 tokens each month
;; ... (omitted for brevity) ...
;; Progress after 11 months: 2,000 / 2,200 = 91%

;; 6. Month 12: Final payment
(contract-call? .credit-circle make-repayment u0 u200000000)
;; Returns: (ok { repaid: true, collateral-returned: u1800000000 })

;; === RESULTS ===
;; Alice: Got oven, repaid loan, collateral returned, credit improved
;; Bob: Earned 200 tokens interest (10% return)
;; Both happy! ✅
```

### Example 2: Default Scenario

```clarity
;; === BORROWER: CHARLIE ===

;; 1. Charlie borrows for "investment opportunity"
(contract-call? .credit-circle create-loan-request
    u5000000000    ;; 5,000 tokens
    u1500          ;; 15% interest (high risk = high rate)
    u26280         ;; 6 months
    u4000000000    ;; 4,000 tokens collateral (80%)
    "Cryptocurrency trading capital"
)
;; Returns: (ok u5)

;; === LENDER: DIANA ===

;; 2. Diana sees high interest rate, decides to fund
;; (High risk, high reward strategy)
(contract-call? .credit-circle fund-loan u5)
;; Total repayment: 5,750 tokens (5,000 + 15%)

;; === 3 MONTHS PASS ===

;; 3. Charlie makes 1 payment of 1,000 tokens
(contract-call? .credit-circle make-repayment u5 u1000000000)
;; Progress: 17% (1,000 / 5,750)

;; === 3 MORE MONTHS PASS ===

;; 4. Charlie makes no more payments
;; 6-month term expires, only 1,000 of 5,750 paid

;; 5. Diana checks if overdue
(contract-call? .credit-circle is-loan-overdue-check u5)
;; Returns: (ok true)

;; 6. Diana claims collateral
(contract-call? .credit-circle claim-default u5)
;; Diana receives: 4,000 tokens collateral
;; Diana's loss: 1,000 tokens (5,000 - 1,000 - 4,000)
;; Collateral didn't fully cover the default

;; === AFTERMATH ===
;; Charlie's credit: { loans-defaulted: u1, ... }
;; Charlie's reputation: Damaged, hard to get future loans
;; Diana: Lost money, learned lesson about risk assessment
```

### Example 3: Progressive Repayment Tracking

```clarity
;; === LOAN OVERVIEW ===
;; Principal: 3,000 tokens
;; Interest: 9% (270 tokens)
;; Total due: 3,270 tokens
;; Term: 9 months

;; === MONTH-BY-MONTH REPAYMENTS ===

;; Month 1
(contract-call? .credit-circle make-repayment u10 u363000000)
(contract-call? .credit-circle get-repayment-progress u10)
;; Returns: { percentage-complete: u11 }  ;; 11%

;; Month 2
(contract-call? .credit-circle make-repayment u10 u363000000)
(contract-call? .credit-circle get-repayment-progress u10)
;; Returns: { percentage-complete: u22 }  ;; 22%

;; Month 3
(contract-call? .credit-circle make-repayment u10 u363000000)
;; Progress: 33%

;; Month 4
(contract-call? .credit-circle make-repayment u10 u363000000)
;; Progress: 44%

;; Month 5
(contract-call? .credit-circle make-repayment u10 u363000000)
;; Progress: 55%

;; Month 6
(contract-call? .credit-circle make-repayment u10 u363000000)
;; Progress: 66%

;; Month 7
(contract-call? .credit-circle make-repayment u10 u363000000)
;; Progress: 77%

;; Month 8
(contract-call? .credit-circle make-repayment u10 u363000000)
;; Progress: 88%

;; Month 9: Final payment
(contract-call? .credit-circle make-repayment u10 u366000000)
;; Returns: { repaid: true, collateral-returned: u2550000000 }
;; Progress: 100% ✅
```

### Example 4: Lender Portfolio Management

```clarity
;; === LENDER: EVE (PROFESSIONAL LENDER) ===

;; 1. Eve funds 8 loans to diversify risk

;; Loan #20: 1,000 tokens at 8%
;; Loan #21: 2,000 tokens at 10%
;; Loan #22: 500 tokens at 6%
;; Loan #23: 3,000 tokens at 12%
;; Loan #24: 1,500 tokens at 9%
;; Loan #25: 800 tokens at 7%
;; Loan #26: 2,500 tokens at 11%
;; Loan #27: 1,200 tokens at 8%

;; Total deployed: 12,500 tokens

;; 2. Check all loans
(contract-call? .credit-circle get-lender-loans 'SPEVE...)
;; Returns: [u20, u21, u22, u23, u24, u25, u26, u27]

;; 3. Monitor each loan's progress
(contract-call? .credit-circle get-repayment-progress u20)  ;; 45% complete
(contract-call? .credit-circle get-repayment-progress u21)  ;; 80% complete
(contract-call? .credit-circle get-repayment-progress u22)  ;; 100% complete ✅
;; ... etc ...

;; 4. After 1 year:
;; - 7 loans fully repaid
;; - 1 loan defaulted (but collateral covered most loss)
;; - Total interest earned: 1,150 tokens
;; - Return on investment: 9.2% APY
;; - Better than bank savings account!
```

## Interest Rate Examples

| Rate (Basis Points) | APR | Example on 1,000 Tokens |
|---------------------|-----|-------------------------|
| u500 | 5% | Total repay: 1,050 tokens |
| u800 | 8% | Total repay: 1,080 tokens |
| u1000 | 10% | Total repay: 1,100 tokens |
| u1200 | 12% | Total repay: 1,120 tokens |
| u1500 | 15% | Total repay: 1,150 tokens |
| u2000 | 20% | Total repay: 1,200 tokens |

**Rate Setting Strategy:**
```
Lower rates (5-8%): Good credit, low risk
Medium rates (8-12%): Average credit, moderate risk
Higher rates (12-20%): Poor/no credit, high risk
```

## Credit Score Interpretation

### Excellent Credit
```
loans-completed: 10+
loans-defaulted: 0
on-time-payments: 10+
late-payments: 0
→ Eligible for best rates (5-8%)
```

### Good Credit
```
loans-completed: 5+
loans-defaulted: 0-1
on-time-payments: 5+
late-payments: 1-2
→ Eligible for moderate rates (8-12%)
```

### Fair Credit
```
loans-completed: 2+
loans-defaulted: 1-2
on-time-payments: 2+
late-payments: 3+
→ Higher rates required (12-15%)
```

### Poor Credit
```
loans-completed: 0-1
loans-defaulted: 2+
on-time-payments: 0-2
late-payments: 5+
→ Very high rates (15-20%) or rejected
```

## Real-World Comparison

### Traditional Bank Loan
```
- Credit check required
- Wait time: 1-4 weeks
- Interest rate: 6-36% APR
- Fees: Origination, processing, late fees
- Early repayment penalties
- Privacy: All data to credit bureaus
```

### Credit Circle P2P Loan
```
- On-chain credit history only
- Wait time: Hours to days
- Interest rate: Borrower sets (5-20%)
- Fees: Gas fees only
- Early repayment: Allowed, no penalty
- Privacy: Pseudonymous addresses
```

## Advantages Over Traditional Lending

✅ **No Bank Intermediaries**: Direct peer-to-peer, no markup  
✅ **Global Access**: Anyone with crypto can participate  
✅ **Transparent Terms**: All loans publicly visible  
✅ **Faster Processing**: Fund loans in minutes, not weeks  
✅ **Lower Fees**: No origination or processing fees  
✅ **Build On-Chain Credit**: Portable reputation across platforms  
✅ **Collateral Security**: Lenders protected by locked collateral  

## Security Considerations

- **Collateral Requirement**: Minimum 80% protects lenders
- **Default Mechanism**: Lenders can claim collateral
- **Immutable Records**: Cannot alter loan terms after funding
- **Credit Tracking**: Permanent on-chain reputation
- **Borrower Verification**: Only borrower can repay
- **Lender Protection**: Cannot fund own loans (self-dealing)
- **Time Enforcement**: Block-based due dates

## Limitations

- **No Partial Collateral Return**: Must fully repay to get collateral back
- **Fixed Terms**: Cannot extend loan duration
- **No Loan Modification**: Terms locked after funding
- **Collateral Risk**: If token value drops, lender exposed
- **No Insurance**: No FDIC or deposit insurance
- **Limited Recourse**: No legal enforcement beyond collateral
- **Gas Costs**: Each repayment requires gas fee

## Future Enhancements

- **Dynamic Collateral**: Adjust based on token price volatility
- **Partial Collateral Release**: Return collateral progressively
- **Loan Refinancing**: Extend term or modify rate
- **Credit NFTs**: Tradeable credit score certificates
- **Insurance Pool**: Community insurance against defaults
- **Auto-Payments**: Scheduled automatic repayments
- **Credit Delegation**: Lend using others' credit
- **Multi-Token Support**: Accept various tokens as collateral
- **Reputation Staking**: Stake reputation for lower rates
- **DAO Governance**: Community-controlled parameters

## Integration Example

```clarity
;; Check if user qualifies for loan amount

(define-read-only (can-borrow (user principal) (amount uint))
    (match (contract-call? .credit-circle get-credit-score user)
        score 
            (let
                (
                    (default-rate (if (> (get loans-defaulted score) u0)
                                    (/ (* (get loans-defaulted score) u100) 
                                       (+ (get loans-completed score) (get loans-defaulted score)))
                                    u0))
                )
                ;; Allow if default rate < 20%
                (ok (< default-rate u20))
            )
        (ok true)  ;; New user, allow with high collateral
    )
)
```

**Built to democratize lending and make credit accessible to everyone. 💰**