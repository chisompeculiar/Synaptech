;; Synaptech Smart Contract
;; Comprehensive cryptocurrency portfolio management with real-time pricing, fee calculation, and user rewards

;; Error constants
(define-constant ERR-UNAUTHORIZED (err u100))
(define-constant ERR-INVALID-AMOUNT (err u101))
(define-constant ERR-PRICE-NOT-FOUND (err u102))
(define-constant ERR-INSUFFICIENT-BALANCE (err u103))
(define-constant ERR-PRICE-RANGE-ERROR (err u104))
(define-constant ERR-UNSUPPORTED-TOKEN (err u105))
(define-constant ERR-INVALID-REWARD-CODE (err u106))
(define-constant ERR-WITHDRAWAL-DENIED (err u107))
(define-constant ERR-INVALID-TIME-PERIOD (err u108))
(define-constant ERR-TRANSFER-ERROR (err u109))
(define-constant ERR-INVALID-INPUT (err u110))

;; Core system variables
(define-data-var contract-owner principal tx-sender)
(define-data-var min-transaction-amount uint u100)

;; Supported cryptocurrency tokens
(define-data-var active-tokens (list 20 (string-ascii 10)) (list ))

;; Real-time price feed (scaled by 1e8 for precision)
(define-map token-prices
    { symbol: (string-ascii 10) }
    { current-price: uint,
      price-timestamp: uint,
      is-available: bool }
)

;; Dynamic fee structure with multiple tiers
(define-map fee-structures
    { structure-name: (string-ascii 24) }
    {
        tier-levels: (list 10 {
            minimum-amount: uint,
            fee-rate: uint,
            description: (string-ascii 64)
        }),
        base-token: (string-ascii 10),
        last-updated: uint
    }
)

;; Reward system configuration
(define-map reward-programs
    { program-code: (string-ascii 10) }
    {
        program-name: (string-ascii 64),
        max-reward-amount: uint,
        reward-percentage: uint,
        requires_approval: bool
    }
)

;; User portfolio and activity tracking
(define-map user-accounts
    principal
    {
        total-fees: uint,
        total-withdrawals: uint,
        last-activity: uint,
        account-level: (string-ascii 24),
        active-rewards: (list 20 {
            program-code: (string-ascii 10),
            reward-amount: uint,
            is-approved: bool
        }),
        portfolio-history: (list 50 {
            transaction-amount: uint,
            block-timestamp: uint,
            token-symbol: (string-ascii 10)
        })
    }
)

;; Token validation helper
(define-private (is-token-supported (token-symbol (string-ascii 10)))
    (is-some (index-of (var-get active-tokens) token-symbol))
)

;; Reward program validation helper
(define-private (is-reward-program-valid (program-code (string-ascii 10)))
    (is-some (map-get? reward-programs { program-code: program-code }))
)

;; Public read-only functions for data access
(define-read-only (get-user-account (user principal))
    (map-get? user-accounts user)
)

(define-read-only (get-fee-structure (structure-name (string-ascii 24)))
    (map-get? fee-structures { structure-name: structure-name })
)

(define-read-only (get-token-price (symbol (string-ascii 10)))
    (map-get? token-prices { symbol: symbol })
)

(define-read-only (get-reward-program (program-code (string-ascii 10)))
    (map-get? reward-programs { program-code: program-code })
)

;; Cross-token conversion utility
(define-read-only (convert-token-amount (amount uint) (source-token (string-ascii 10)) (target-token (string-ascii 10)))
    (let (
        (source-price-data (unwrap! (get-token-price source-token) ERR-UNSUPPORTED-TOKEN))
        (target-price-data (unwrap! (get-token-price target-token) ERR-UNSUPPORTED-TOKEN))
    )
        (ok (/ (* amount (get current-price target-price-data)) (get current-price source-price-data)))
    )
)

;; Advanced fee calculation with tier system
(define-read-only (calculate-portfolio-fee (amount uint) (structure-name (string-ascii 24)))
    (match (map-get? fee-structures { structure-name: structure-name })
        structure-data
        (let ((calculation-result u0))
            (ok (fold calculate-tier-fee 
                (get tier-levels structure-data)
                { remaining-amount: amount, total-fee: u0 })))
        ERR-PRICE-NOT-FOUND
    )
)

;; Tier calculation helper function
(define-private (calculate-tier-fee 
    (tier { minimum-amount: uint, fee-rate: uint, description: (string-ascii 64) })
    (state { remaining-amount: uint, total-fee: uint }))
    (let (
        (tier-applicable-amount (if (> (get remaining-amount state) (get minimum-amount tier))
            (- (get remaining-amount state) (get minimum-amount tier))
            u0))
        (tier-fee (/ (* tier-applicable-amount (get fee-rate tier)) u100))
    )
        { 
            remaining-amount: (get remaining-amount state),
            total-fee: (+ (get total-fee state) tier-fee)
        }
    )
)

;; Reward approval helper function
(define-private (approve-reward-at-index 
    (target-index uint) 
    (current-index uint) 
    (reward { program-code: (string-ascii 10), reward-amount: uint, is-approved: bool })
    (index-to-approve uint))
    (if (is-eq current-index index-to-approve)
        {
            program-code: (get program-code reward),
            reward-amount: (get reward-amount reward),
            is-approved: true
        }
        reward)
)

;; Administrative functions with comprehensive validation
(define-public (update-token-price (symbol (string-ascii 10)) (price uint))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-UNAUTHORIZED)
        (asserts! (is-token-supported symbol) ERR-UNSUPPORTED-TOKEN)
        (asserts! (> price u0) ERR-INVALID-AMOUNT)
        
        (ok (map-set token-prices
            { symbol: symbol }
            { current-price: price,
              price-timestamp: block-height,
              is-available: true }
        ))
    )
)

;; Add new supported token
(define-public (add-supported-token (symbol (string-ascii 10)))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-UNAUTHORIZED)
        (asserts! (not (is-token-supported symbol)) ERR-INVALID-INPUT)
        (asserts! (< (len (var-get active-tokens)) u20) ERR-INVALID-INPUT)
        
        (ok (var-set active-tokens 
            (unwrap! (as-max-len? (append (var-get active-tokens) symbol) u20) 
            ERR-INVALID-INPUT)))
    )
)

;; Register new reward program
(define-public (create-reward-program (program-code (string-ascii 10)) (program-name (string-ascii 64)) 
               (max-amount uint) (reward-rate uint) (requires-approval bool))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-UNAUTHORIZED)
        (asserts! (<= reward-rate u100) ERR-PRICE-RANGE-ERROR)
        (asserts! (> max-amount u0) ERR-INVALID-AMOUNT)
        (asserts! (> (len program-code) u0) ERR-INVALID-INPUT)
        (asserts! (> (len program-name) u0) ERR-INVALID-INPUT)
        (asserts! (not (is-reward-program-valid program-code)) ERR-INVALID-REWARD-CODE)
        
        (ok (map-set reward-programs
            { program-code: program-code }
            { program-name: program-name,
              max-reward-amount: max-amount,
              reward-percentage: reward-rate,
              requires_approval: requires-approval }
        ))
    )
)

;; User reward enrollment
(define-public (enroll-in-reward-program (program-code (string-ascii 10)) (reward-amount uint))
    (let (
        (program-details (unwrap! (get-reward-program program-code) ERR-INVALID-REWARD-CODE))
        (user-account (default-to 
            {
                total-fees: u0,
                total-withdrawals: u0,
                last-activity: u0,
                account-level: "",
                active-rewards: (list ),
                portfolio-history: (list )
            }
            (get-user-account tx-sender)))
    )
        (begin
            (asserts! (is-reward-program-valid program-code) ERR-INVALID-REWARD-CODE)
            (asserts! (<= reward-amount (get max-reward-amount program-details)) ERR-INVALID-AMOUNT)
            (asserts! (> reward-amount u0) ERR-INVALID-AMOUNT)
            
            (ok (map-set user-accounts
                tx-sender
                {
                    total-fees: (get total-fees user-account),
                    total-withdrawals: (get total-withdrawals user-account),
                    last-activity: (get last-activity user-account),
                    account-level: (get account-level user-account),
                    active-rewards: (unwrap-panic (as-max-len? 
                        (append (get active-rewards user-account)
                            {
                                program-code: program-code,
                                reward-amount: reward-amount,
                                is-approved: (not (get requires_approval program-details))
                            })
                        u20)),
                    portfolio-history: (get portfolio-history user-account)
                }
            ))
        )
    )
)

;; Administrative reward approval
(define-public (approve-user-reward (user principal) (reward-index uint))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-UNAUTHORIZED)
        
        (let (
            (user-account (unwrap! (get-user-account user) ERR-PRICE-NOT-FOUND))
            (current-rewards (get active-rewards user-account))
        )
            (asserts! (< reward-index (len current-rewards)) ERR-INVALID-REWARD-CODE)
            
            (let (
                (validated-fees (get total-fees user-account))
                (validated-withdrawals (get total-withdrawals user-account))
                (validated-activity (get last-activity user-account))
                (validated-level (get account-level user-account))
                (validated-history (get portfolio-history user-account))
                (updated-rewards (unwrap-panic (as-max-len? 
                    (map approve-reward-at-index 
                        (list reward-index)
                        (list u0)
                        current-rewards
                        (list reward-index))
                    u20)))
            )
                (ok (map-set user-accounts
                    user
                    {
                        total-fees: validated-fees,
                        total-withdrawals: validated-withdrawals,
                        last-activity: validated-activity,
                        account-level: validated-level,
                        active-rewards: updated-rewards,
                        portfolio-history: validated-history
                    }
                ))
            )
        )
    )
)

;; Process user withdrawal with validation
(define-public (process-withdrawal (user principal) (withdrawal-amount uint) (token-symbol (string-ascii 10)))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-UNAUTHORIZED)
        (asserts! (is-token-supported token-symbol) ERR-UNSUPPORTED-TOKEN)
        (asserts! (> withdrawal-amount u0) ERR-INVALID-AMOUNT)
        
        (let (
            (user-account (unwrap! (get-user-account user) ERR-PRICE-NOT-FOUND))
            (converted-amount (unwrap! (convert-token-amount withdrawal-amount token-symbol "STX") ERR-UNSUPPORTED-TOKEN))
        )
            (asserts! (<= converted-amount (get total-fees user-account)) ERR-WITHDRAWAL-DENIED)
            
            (let (
                (validated-fees (get total-fees user-account))
                (validated-withdrawals (get total-withdrawals user-account))
                (validated-activity (get last-activity user-account))
                (validated-level (get account-level user-account))
                (validated-rewards (get active-rewards user-account))
                (validated-history (get portfolio-history user-account))
                (new-withdrawal-total (+ validated-withdrawals converted-amount))
                (withdrawal-entry {
                    transaction-amount: (- u0 converted-amount),
                    block-timestamp: block-height,
                    token-symbol: token-symbol
                })
                (updated-history (unwrap-panic (as-max-len? (append validated-history withdrawal-entry) u50)))
            )
                (try! (stx-transfer? converted-amount (var-get contract-owner) user))
                
                (ok (map-set user-accounts
                    user
                    {
                        total-fees: validated-fees,
                        total-withdrawals: new-withdrawal-total,
                        last-activity: validated-activity,
                        account-level: validated-level, 
                        active-rewards: validated-rewards,
                        portfolio-history: updated-history
                    }
                ))
            )
        )
    )
)

;; Comprehensive portfolio reporting
(define-read-only (generate-portfolio-report (user principal) (report-period uint))
    (let (
        (user-account (unwrap! (get-user-account user) ERR-PRICE-NOT-FOUND))
    )
        (ok {
            total-fees-paid: (get total-fees user-account),
            total-withdrawn: (get total-withdrawals user-account),
            net-portfolio-value: (- (get total-fees user-account) (get total-withdrawals user-account)),
            active-rewards: (get active-rewards user-account),
            transaction-history: (get portfolio-history user-account)
        })
    )
)

;; Calculate net user balance after approved rewards
(define-read-only (calculate-net-balance (user principal))
    (let (
        (user-account (unwrap! (get-user-account user) ERR-PRICE-NOT-FOUND))
        (total-approved-rewards (fold sum-approved-rewards
            (get active-rewards user-account)
            u0))
    )
        (ok (- (get total-fees user-account) total-approved-rewards))
    )
)

;; Helper for summing approved rewards
(define-private (sum-approved-rewards 
    (reward { program-code: (string-ascii 10), reward-amount: uint, is-approved: bool }) 
    (total uint))
    (if (get is-approved reward)
        (+ total (get reward-amount reward))
        total)
)