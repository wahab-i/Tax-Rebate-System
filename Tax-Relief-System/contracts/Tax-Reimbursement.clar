;; Tax Rebate Automation Smart Contract
;; A comprehensive system for automated tax rebate processing and distribution

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_INVALID_AMOUNT (err u101))
(define-constant ERR_INSUFFICIENT_BALANCE (err u102))
(define-constant ERR_ALREADY_CLAIMED (err u103))
(define-constant ERR_NOT_ELIGIBLE (err u104))
(define-constant ERR_INVALID_TAX_YEAR (err u105))
(define-constant ERR_REBATE_EXPIRED (err u106))
(define-constant ERR_INVALID_PERCENTAGE (err u107))
(define-constant ERR_CALCULATION_OVERFLOW (err u108))
(define-constant ERR_INVALID_INCOME (err u109))
(define-constant ERR_TAXPAYER_NOT_FOUND (err u110))
(define-constant ERR_INVALID_PRINCIPAL (err u111))
(define-constant ERR_INVALID_BRACKET_ID (err u112))

;; Minimum and maximum values for validation
(define-constant MIN_TAX_YEAR u2020)
(define-constant MAX_TAX_YEAR u2030)
(define-constant MAX_REBATE_PERCENTAGE u50) ;; 50% max rebate
(define-constant MIN_INCOME u0)
(define-constant MAX_INCOME u100000000) ;; 1M STX max income
(define-constant REBATE_VALIDITY_PERIOD u5256000) ;; ~1 year in blocks
(define-constant MAX_BRACKET_ID u10)
(define-constant MIN_BRACKET_ID u1)

;; Data Variables
(define-data-var contract-balance uint u0)
(define-data-var total-rebates-distributed uint u0)
(define-data-var current-tax-year uint u2024)
(define-data-var rebate-pool-balance uint u0)
(define-data-var emergency-pause bool false)

;; Data Maps
(define-map taxpayers 
  { taxpayer: principal } 
  {
    annual-income: uint,
    tax-paid: uint,
    rebate-percentage: uint,
    eligible: bool,
    last-updated: uint
  }
)

(define-map rebate-claims
  { taxpayer: principal, tax-year: uint }
  {
    amount: uint,
    claimed: bool,
    claim-date: uint,
    expiry-date: uint,
    calculation-basis: uint
  }
)

(define-map tax-brackets
  { bracket-id: uint }
  {
    min-income: uint,
    max-income: uint,
    rebate-percentage: uint,
    active: bool
  }
)

(define-map authorized-admins
  { admin: principal }
  { authorized: bool }
)

;; Input Validation Functions
(define-private (is-valid-principal (principal-to-check principal))
  (not (is-eq principal-to-check 'SP000000000000000000002Q6VF78))
)

(define-private (is-valid-bracket-id (bracket-id uint))
  (and (>= bracket-id MIN_BRACKET_ID) (<= bracket-id MAX_BRACKET_ID))
)

(define-private (is-valid-tax-year (tax-year uint))
  (and (>= tax-year MIN_TAX_YEAR) (<= tax-year MAX_TAX_YEAR))
)

(define-private (is-valid-income (income uint))
  (and (>= income MIN_INCOME) (<= income MAX_INCOME))
)

(define-private (is-valid-percentage (percentage uint))
  (<= percentage MAX_REBATE_PERCENTAGE)
)

;; Authorization Functions
(define-private (is-owner)
  (is-eq tx-sender CONTRACT_OWNER)
)

(define-private (is-admin)
  (or (is-owner) 
      (default-to false (get authorized (map-get? authorized-admins { admin: tx-sender }))))
)

(define-public (add-admin (admin principal))
  (begin
    (asserts! (is-owner) ERR_UNAUTHORIZED)
    (asserts! (is-valid-principal admin) ERR_INVALID_PRINCIPAL)
    (ok (map-set authorized-admins { admin: admin } { authorized: true }))
  )
)

(define-public (remove-admin (admin principal))
  (begin
    (asserts! (is-owner) ERR_UNAUTHORIZED)
    (asserts! (is-valid-principal admin) ERR_INVALID_PRINCIPAL)
    (ok (map-delete authorized-admins { admin: admin }))
  )
)

;; Emergency Controls
(define-public (toggle-emergency-pause)
  (begin
    (asserts! (is-admin) ERR_UNAUTHORIZED)
    (ok (var-set emergency-pause (not (var-get emergency-pause))))
  )
)

(define-private (not-paused)
  (not (var-get emergency-pause))
)

;; Rebate Calculation Functions
(define-private (calculate-rebate-percentage (income uint))
  (let (
    (bracket-1 (map-get? tax-brackets { bracket-id: u1 }))
    (bracket-2 (map-get? tax-brackets { bracket-id: u2 }))
    (bracket-3 (map-get? tax-brackets { bracket-id: u3 }))
    (bracket-4 (map-get? tax-brackets { bracket-id: u4 }))
    (bracket-5 (map-get? tax-brackets { bracket-id: u5 }))
  )
    (if (and (is-some bracket-1) 
             (get active (unwrap-panic bracket-1))
             (>= income (get min-income (unwrap-panic bracket-1)))
             (<= income (get max-income (unwrap-panic bracket-1))))
      (get rebate-percentage (unwrap-panic bracket-1))
      (if (and (is-some bracket-2) 
               (get active (unwrap-panic bracket-2))
               (>= income (get min-income (unwrap-panic bracket-2)))
               (<= income (get max-income (unwrap-panic bracket-2))))
        (get rebate-percentage (unwrap-panic bracket-2))
        (if (and (is-some bracket-3) 
                 (get active (unwrap-panic bracket-3))
                 (>= income (get min-income (unwrap-panic bracket-3)))
                 (<= income (get max-income (unwrap-panic bracket-3))))
          (get rebate-percentage (unwrap-panic bracket-3))
          (if (and (is-some bracket-4) 
                   (get active (unwrap-panic bracket-4))
                   (>= income (get min-income (unwrap-panic bracket-4)))
                   (<= income (get max-income (unwrap-panic bracket-4))))
            (get rebate-percentage (unwrap-panic bracket-4))
            (if (and (is-some bracket-5) 
                     (get active (unwrap-panic bracket-5))
                     (>= income (get min-income (unwrap-panic bracket-5)))
                     (<= income (get max-income (unwrap-panic bracket-5))))
              (get rebate-percentage (unwrap-panic bracket-5))
              u0)))))
  )
)

(define-private (calculate-rebate-amount (tax-paid uint) (rebate-percentage uint))
  (let ((calculation-result (/ (* tax-paid rebate-percentage) u100)))
    (if (> calculation-result MAX_INCOME)
      ERR_CALCULATION_OVERFLOW
      (ok calculation-result))
  )
)

;; Tax Bracket Management
(define-public (set-tax-bracket 
  (bracket-id uint) 
  (min-income uint) 
  (max-income uint) 
  (rebate-percentage uint))
  (begin
    (asserts! (is-admin) ERR_UNAUTHORIZED)
    (asserts! (not-paused) ERR_UNAUTHORIZED)
    (asserts! (is-valid-bracket-id bracket-id) ERR_INVALID_BRACKET_ID)
    (asserts! (is-valid-percentage rebate-percentage) ERR_INVALID_PERCENTAGE)
    (asserts! (<= min-income max-income) ERR_INVALID_AMOUNT)
    (asserts! (is-valid-income min-income) ERR_INVALID_INCOME)
    (asserts! (is-valid-income max-income) ERR_INVALID_INCOME)
    (ok (map-set tax-brackets 
      { bracket-id: bracket-id }
      {
        min-income: min-income,
        max-income: max-income,
        rebate-percentage: rebate-percentage,
        active: true
      }))
  )
)

(define-public (deactivate-tax-bracket (bracket-id uint))
  (begin
    (asserts! (is-admin) ERR_UNAUTHORIZED)
    (asserts! (not-paused) ERR_UNAUTHORIZED)
    (asserts! (is-valid-bracket-id bracket-id) ERR_INVALID_BRACKET_ID)
    (match (map-get? tax-brackets { bracket-id: bracket-id })
      bracket-data (ok (map-set tax-brackets 
        { bracket-id: bracket-id }
        (merge bracket-data { active: false })))
      ERR_NOT_ELIGIBLE
    )
  )
)

;; Taxpayer Registration and Management
(define-public (register-taxpayer 
  (taxpayer principal) 
  (annual-income uint) 
  (tax-paid uint))
  (begin
    (asserts! (is-admin) ERR_UNAUTHORIZED)
    (asserts! (not-paused) ERR_UNAUTHORIZED)
    (asserts! (is-valid-principal taxpayer) ERR_INVALID_PRINCIPAL)
    (asserts! (is-valid-income annual-income) ERR_INVALID_INCOME)
    (asserts! (> tax-paid u0) ERR_INVALID_AMOUNT)
    (let ((rebate-percentage (calculate-rebate-percentage annual-income)))
      (ok (map-set taxpayers 
        { taxpayer: taxpayer }
        {
          annual-income: annual-income,
          tax-paid: tax-paid,
          rebate-percentage: rebate-percentage,
          eligible: true,
          last-updated: stacks-block-height
        }))
    )
  )
)

(define-public (update-taxpayer-info 
  (taxpayer principal) 
  (annual-income uint) 
  (tax-paid uint))
  (begin
    (asserts! (is-admin) ERR_UNAUTHORIZED)
    (asserts! (not-paused) ERR_UNAUTHORIZED)
    (asserts! (is-valid-principal taxpayer) ERR_INVALID_PRINCIPAL)
    (asserts! (is-valid-income annual-income) ERR_INVALID_INCOME)
    (asserts! (> tax-paid u0) ERR_INVALID_AMOUNT)
    (match (map-get? taxpayers { taxpayer: taxpayer })
      existing-data 
        (let ((rebate-percentage (calculate-rebate-percentage annual-income)))
          (ok (map-set taxpayers 
            { taxpayer: taxpayer }
            (merge existing-data {
              annual-income: annual-income,
              tax-paid: tax-paid,
              rebate-percentage: rebate-percentage,
              last-updated: stacks-block-height
            }))))
      ERR_TAXPAYER_NOT_FOUND
    )
  )
)

;; Rebate Processing Functions
(define-public (process-rebate (taxpayer principal) (tax-year uint))
  (begin
    (asserts! (is-admin) ERR_UNAUTHORIZED)
    (asserts! (not-paused) ERR_UNAUTHORIZED)
    (asserts! (is-valid-principal taxpayer) ERR_INVALID_PRINCIPAL)
    (asserts! (is-valid-tax-year tax-year) ERR_INVALID_TAX_YEAR)
    
    (match (map-get? taxpayers { taxpayer: taxpayer })
      taxpayer-data
        (begin
          (asserts! (get eligible taxpayer-data) ERR_NOT_ELIGIBLE)
          
          ;; Check if already claimed for this tax year
          (match (map-get? rebate-claims { taxpayer: taxpayer, tax-year: tax-year })
            existing-claim 
              (if (get claimed existing-claim)
                ERR_ALREADY_CLAIMED
                (continue-rebate-processing taxpayer taxpayer-data tax-year))
            (continue-rebate-processing taxpayer taxpayer-data tax-year)
          )
        )
      ERR_TAXPAYER_NOT_FOUND
    )
  )
)

(define-private (continue-rebate-processing 
  (taxpayer principal) 
  (taxpayer-data (tuple (annual-income uint) (tax-paid uint) (rebate-percentage uint) (eligible bool) (last-updated uint))) 
  (tax-year uint))
  (let (
    (rebate-amount-result (calculate-rebate-amount 
      (get tax-paid taxpayer-data) 
      (get rebate-percentage taxpayer-data)))
    (expiry-date (+ stacks-block-height REBATE_VALIDITY_PERIOD))
  )
    (match rebate-amount-result
      rebate-amount
        (begin
          (asserts! (<= rebate-amount (var-get rebate-pool-balance)) ERR_INSUFFICIENT_BALANCE)
          
          ;; Record the rebate claim
          (map-set rebate-claims
            { taxpayer: taxpayer, tax-year: tax-year }
            {
              amount: rebate-amount,
              claimed: false,
              claim-date: stacks-block-height,
              expiry-date: expiry-date,
              calculation-basis: (get tax-paid taxpayer-data)
            }
          )
          
          (ok rebate-amount)
        )
      rebate-error (err rebate-error)
    )
  )
)

;; Rebate Distribution Functions
(define-public (distribute-rebate (taxpayer principal) (tax-year uint))
  (begin
    (asserts! (or (is-admin) (is-eq tx-sender taxpayer)) ERR_UNAUTHORIZED)
    (asserts! (not-paused) ERR_UNAUTHORIZED)
    (asserts! (is-valid-principal taxpayer) ERR_INVALID_PRINCIPAL)
    (asserts! (is-valid-tax-year tax-year) ERR_INVALID_TAX_YEAR)
    
    (match (map-get? rebate-claims { taxpayer: taxpayer, tax-year: tax-year })
      claim-data
        (begin
          (asserts! (not (get claimed claim-data)) ERR_ALREADY_CLAIMED)
          (asserts! (<= stacks-block-height (get expiry-date claim-data)) ERR_REBATE_EXPIRED)
          
          (let ((rebate-amount (get amount claim-data)))
            (asserts! (<= rebate-amount (var-get rebate-pool-balance)) ERR_INSUFFICIENT_BALANCE)
            
            ;; Mark as claimed
            (map-set rebate-claims
              { taxpayer: taxpayer, tax-year: tax-year }
              (merge claim-data { claimed: true })
            )
            
            ;; Update balances
            (var-set rebate-pool-balance (- (var-get rebate-pool-balance) rebate-amount))
            (var-set total-rebates-distributed (+ (var-get total-rebates-distributed) rebate-amount))
            
            ;; Transfer the rebate (in a real implementation, this would transfer STX)
            (ok rebate-amount)
          )
        )
      ERR_NOT_ELIGIBLE
    )
  )
)

;; Fund Management Functions
(define-public (add-funds (amount uint))
  (begin
    (asserts! (is-admin) ERR_UNAUTHORIZED)
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    
    ;; In a real implementation, this would handle STX transfer
    (var-set rebate-pool-balance (+ (var-get rebate-pool-balance) amount))
    (var-set contract-balance (+ (var-get contract-balance) amount))
    
    (ok amount)
  )
)

(define-public (withdraw-funds (amount uint))
  (begin
    (asserts! (is-owner) ERR_UNAUTHORIZED)
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    (asserts! (<= amount (var-get contract-balance)) ERR_INSUFFICIENT_BALANCE)
    
    (var-set contract-balance (- (var-get contract-balance) amount))
    
    (ok amount)
  )
)

;; Query Functions
(define-read-only (get-taxpayer-info (taxpayer principal))
  (map-get? taxpayers { taxpayer: taxpayer })
)

(define-read-only (get-rebate-claim (taxpayer principal) (tax-year uint))
  (map-get? rebate-claims { taxpayer: taxpayer, tax-year: tax-year })
)

(define-read-only (get-tax-bracket (bracket-id uint))
  (map-get? tax-brackets { bracket-id: bracket-id })
)

(define-read-only (get-contract-stats)
  {
    contract-balance: (var-get contract-balance),
    rebate-pool-balance: (var-get rebate-pool-balance),
    total-rebates-distributed: (var-get total-rebates-distributed),
    current-tax-year: (var-get current-tax-year),
    emergency-pause: (var-get emergency-pause)
  }
)

(define-read-only (estimate-rebate (taxpayer principal))
  (match (map-get? taxpayers { taxpayer: taxpayer })
    taxpayer-data
      (match (calculate-rebate-amount 
               (get tax-paid taxpayer-data) 
               (get rebate-percentage taxpayer-data))
        amount (some amount)
        error none
      )
    none
  )
)

(define-read-only (check-eligibility (taxpayer principal) (tax-year uint))
  (let (
    (taxpayer-eligible (match (map-get? taxpayers { taxpayer: taxpayer })
      taxpayer-data (get eligible taxpayer-data)
      false
    ))
    (not-already-claimed (match (map-get? rebate-claims { taxpayer: taxpayer, tax-year: tax-year })
      claim-data (not (get claimed claim-data))
      true
    ))
  )
    (and taxpayer-eligible not-already-claimed (is-valid-tax-year tax-year))
  )
)

;; Administrative Functions
(define-public (set-current-tax-year (year uint))
  (begin
    (asserts! (is-admin) ERR_UNAUTHORIZED)
    (asserts! (is-valid-tax-year year) ERR_INVALID_TAX_YEAR)
    (ok (var-set current-tax-year year))
  )
)

(define-public (bulk-process-rebates (taxpayers-list (list 50 principal)) (tax-year uint))
  (begin
    (asserts! (is-admin) ERR_UNAUTHORIZED)
    (asserts! (not-paused) ERR_UNAUTHORIZED)
    (asserts! (is-valid-tax-year tax-year) ERR_INVALID_TAX_YEAR)
    (ok (map process-single-rebate taxpayers-list))
  )
)

(define-private (process-single-rebate (taxpayer principal))
  (process-rebate taxpayer (var-get current-tax-year))
)

;; Utility Functions
(define-read-only (is-claim-expired (taxpayer principal) (tax-year uint))
  (match (map-get? rebate-claims { taxpayer: taxpayer, tax-year: tax-year })
    claim-data (> stacks-block-height (get expiry-date claim-data))
    false
  )
)

(define-read-only (get-blocks-until-expiry (taxpayer principal) (tax-year uint))
  (match (map-get? rebate-claims { taxpayer: taxpayer, tax-year: tax-year })
    claim-data 
      (if (> (get expiry-date claim-data) stacks-block-height)
        (some (- (get expiry-date claim-data) stacks-block-height))
        (some u0))
    none
  )
)

;; Initialize default tax brackets
(map-set tax-brackets { bracket-id: u1 } { min-income: u0, max-income: u50000, rebate-percentage: u10, active: true })
(map-set tax-brackets { bracket-id: u2 } { min-income: u50001, max-income: u100000, rebate-percentage: u15, active: true })
(map-set tax-brackets { bracket-id: u3 } { min-income: u100001, max-income: u250000, rebate-percentage: u20, active: true })
(map-set tax-brackets { bracket-id: u4 } { min-income: u250001, max-income: u500000, rebate-percentage: u25, active: true })
(map-set tax-brackets { bracket-id: u5 } { min-income: u500001, max-income: u100000000, rebate-percentage: u30, active: true })