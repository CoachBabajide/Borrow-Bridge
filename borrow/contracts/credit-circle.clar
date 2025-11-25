;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u1600))
(define-constant err-not-found (err u1601))
(define-constant err-insufficient-collateral (err u1602))
(define-constant err-already-funded (err u1603))
(define-constant err-not-borrower (err u1604))
(define-constant err-not-lender (err u1605))
(define-constant err-loan-defaulted (err u1606))
(define-constant err-invalid-parameters (err u1607))
(define-constant err-repayment-complete (err u1608))

;; Data Variables
(define-data-var loan-nonce uint u0)

;; Loan Status
(define-constant status-open u1)
(define-constant status-funded u2)
(define-constant status-active u3)
(define-constant status-repaid u4)
(define-constant status-defaulted u5)

;; Data Maps
(define-map loan-requests
    uint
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
)

(define-map active-loans
    uint
    {
        lender: principal,
        funded-at: uint,
        due-date: uint,
        total-repayment: uint,
        amount-repaid: uint,
        collateral-locked: uint,
        last-payment: uint
    }
)

(define-map borrower-loans
    principal
    (list 20 uint)
)

(define-map lender-loans
    principal
    (list 50 uint)
)

(define-map credit-scores
    principal
    {
        total-borrowed: uint,
        total-repaid: uint,
        loans-completed: uint,
        loans-defaulted: uint,
        on-time-payments: uint,
        late-payments: uint
    }
)

;; Private Functions
(define-private (calculate-total-repayment (principal-amount uint) (interest-rate uint))
    (+ principal-amount (/ (* principal-amount interest-rate) u10000))
)

(define-private (is-loan-overdue (due-date uint))
    (> stacks-block-height due-date)
)

;; Public Functions
(define-public (create-loan-request
    (amount-requested uint)
    (interest-rate uint)
    (duration-blocks uint)
    (collateral-amount uint)
    (purpose (string-ascii 256))
)
    (let
        (
            (loan-id (var-get loan-nonce))
            (borrower-loan-list (default-to (list) (map-get? borrower-loans tx-sender)))
            (borrower-credit (default-to 
                { total-borrowed: u0, total-repaid: u0, loans-completed: u0, loans-defaulted: u0, on-time-payments: u0, late-payments: u0 }
                (map-get? credit-scores tx-sender)))
        )
        (asserts! (> amount-requested u0) err-invalid-parameters)
        (asserts! (> collateral-amount u0) err-invalid-parameters)
        (asserts! (>= collateral-amount (/ (* amount-requested u80) u100)) err-insufficient-collateral)
        
        (map-set loan-requests loan-id
            {
                borrower: tx-sender,
                amount-requested: amount-requested,
                interest-rate: interest-rate,
                duration-blocks: duration-blocks,
                collateral-amount: collateral-amount,
                purpose: purpose,
                created-at: stacks-block-height,
                status: status-open
            }
        )
        
        (map-set borrower-loans tx-sender (unwrap-panic (as-max-len? (append borrower-loan-list loan-id) u20)))
        (var-set loan-nonce (+ loan-id u1))
        (ok loan-id)
    )
)

(define-public (fund-loan (loan-id uint))
    (let
        (
            (loan-request (unwrap! (map-get? loan-requests loan-id) err-not-found))
            (lender-loan-list (default-to (list) (map-get? lender-loans tx-sender)))
            (total-repayment (calculate-total-repayment (get amount-requested loan-request) (get interest-rate loan-request)))
            (borrower-credit (unwrap! (map-get? credit-scores (get borrower loan-request)) err-not-found))
        )
        (asserts! (is-eq (get status loan-request) status-open) err-already-funded)
        (asserts! (not (is-eq tx-sender (get borrower loan-request))) err-not-borrower)
        
        (map-set loan-requests loan-id (merge loan-request { status: status-funded }))
        
        (map-set active-loans loan-id
            {
                lender: tx-sender,
                funded-at: stacks-block-height,
                due-date: (+ stacks-block-height (get duration-blocks loan-request)),
                total-repayment: total-repayment,
                amount-repaid: u0,
                collateral-locked: (get collateral-amount loan-request),
                last-payment: u0
            }
        )
        
        (map-set lender-loans tx-sender (unwrap-panic (as-max-len? (append lender-loan-list loan-id) u50)))
        (map-set credit-scores (get borrower loan-request)
            (merge borrower-credit { total-borrowed: (+ (get total-borrowed borrower-credit) (get amount-requested loan-request)) })
        )
        (ok true)
    )
)

(define-public (make-repayment (loan-id uint) (amount uint))
    (let
        (
            (loan-request (unwrap! (map-get? loan-requests loan-id) err-not-found))
            (active-loan (unwrap! (map-get? active-loans loan-id) err-not-found))
            (borrower-credit (unwrap! (map-get? credit-scores tx-sender) err-not-found))
            (new-amount-repaid (+ (get amount-repaid active-loan) amount))
            (is-complete (>= new-amount-repaid (get total-repayment active-loan)))
            (is-on-time (not (is-loan-overdue (get due-date active-loan))))
        )
        (asserts! (is-eq tx-sender (get borrower loan-request)) err-not-borrower)
        (asserts! (is-eq (get status loan-request) status-funded) err-repayment-complete)
        
        (map-set active-loans loan-id
            (merge active-loan
                {
                    amount-repaid: new-amount-repaid,
                    last-payment: stacks-block-height
                }
            )
        )
        
        (if is-complete
            (begin
                (map-set loan-requests loan-id (merge loan-request { status: status-repaid }))
                (map-set credit-scores tx-sender
                    (merge borrower-credit
                        {
                            total-repaid: (+ (get total-repaid borrower-credit) (get total-repayment active-loan)),
                            loans-completed: (+ (get loans-completed borrower-credit) u1),
                            on-time-payments: (if is-on-time 
                                                (+ (get on-time-payments borrower-credit) u1)
                                                (get on-time-payments borrower-credit)),
                            late-payments: (if is-on-time 
                                            (get late-payments borrower-credit)
                                            (+ (get late-payments borrower-credit) u1))
                        }
                    )
                )
                (ok { repaid: true, collateral-returned: (get collateral-locked active-loan) })
            )
            (ok { repaid: false, collateral-returned: u0 })
        )
    )
)

(define-public (claim-default (loan-id uint))
    (let
        (
            (loan-request (unwrap! (map-get? loan-requests loan-id) err-not-found))
            (active-loan (unwrap! (map-get? active-loans loan-id) err-not-found))
            (borrower-credit (unwrap! (map-get? credit-scores (get borrower loan-request)) err-not-found))
        )
        (asserts! (is-eq tx-sender (get lender active-loan)) err-not-lender)
        (asserts! (is-loan-overdue (get due-date active-loan)) err-invalid-parameters)
        (asserts! (< (get amount-repaid active-loan) (get total-repayment active-loan)) err-repayment-complete)
        
        (map-set loan-requests loan-id (merge loan-request { status: status-defaulted }))
        (map-set credit-scores (get borrower loan-request)
            (merge borrower-credit { loans-defaulted: (+ (get loans-defaulted borrower-credit) u1) })
        )
        (ok { collateral-claimed: (get collateral-locked active-loan) })
    )
)

;; Read-only Functions
(define-read-only (get-loan-request (loan-id uint))
    (map-get? loan-requests loan-id)
)

(define-read-only (get-active-loan (loan-id uint))
    (map-get? active-loans loan-id)
)

(define-read-only (get-borrower-loans (borrower principal))
    (map-get? borrower-loans borrower)
)

(define-read-only (get-lender-loans (lender principal))
    (map-get? lender-loans lender)
)

(define-read-only (get-credit-score (user principal))
    (map-get? credit-scores user)
)

(define-read-only (calculate-repayment (principal-amount uint) (interest-rate uint))
    (ok (calculate-total-repayment principal-amount interest-rate))
)

(define-read-only (is-loan-overdue-check (loan-id uint))
    (match (map-get? active-loans loan-id)
        loan (ok (is-loan-overdue (get due-date loan)))
        (err err-not-found)
    )
)

(define-read-only (get-repayment-progress (loan-id uint))
    (match (map-get? active-loans loan-id)
        loan (ok {
            total-due: (get total-repayment loan),
            amount-repaid: (get amount-repaid loan),
            remaining: (- (get total-repayment loan) (get amount-repaid loan)),
            percentage-complete: (/ (* (get amount-repaid loan) u100) (get total-repayment loan))
        })
        (err err-not-found)
    )
)
