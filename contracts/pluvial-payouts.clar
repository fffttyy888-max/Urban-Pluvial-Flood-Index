;; Pluvial Payouts Contract
;; Payouts when depth-duration exceeds design standards
;; Manages insurance policy lifecycle and automated payouts

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u300))
(define-constant err-invalid-policy (err u301))
(define-constant err-policy-not-active (err u302))
(define-constant err-insufficient-coverage (err u303))
(define-constant err-claim-already-processed (err u304))
(define-constant err-invalid-amount (err u305))
(define-constant err-policy-exists (err u306))
(define-constant err-transfer-failed (err u307))
(define-constant err-insufficient-pool (err u308))
(define-constant err-invalid-location (err u309))

;; Policy status constants
(define-constant status-active u1)
(define-constant status-expired u2)
(define-constant status-claimed u3)
(define-constant status-cancelled u4)

;; Data Variables
(define-data-var next-policy-id uint u0)
(define-data-var total-policies uint u0)
(define-data-var total-claims-paid uint u0)
(define-data-var total-premium-collected uint u0)
(define-data-var insurance-pool uint u0)
(define-data-var next-claim-id uint u0)

;; Data Maps

;; Policy registry
(define-map policies
  uint
  {
    policy-holder: principal,
    location-id: uint,
    coverage-amount: uint,
    premium-paid: uint,
    start-block: uint,
    end-block: uint,
    status: uint,
    claim-count: uint
  }
)

;; User policies: principal -> list of policy-ids
(define-map user-policies
  principal
  (list 50 uint)
)

;; Claims registry
(define-map claims
  uint
  {
    policy-id: uint,
    claim-amount: uint,
    event-timestamp: uint,
    precipitation-mm: uint,
    duration-minutes: uint,
    exceedance-factor: uint,
    processed-block: uint,
    paid: bool
  }
)

;; Policy claims: policy-id -> list of claim-ids
(define-map policy-claims
  uint
  (list 20 uint)
)

;; Coverage tiers (coverage-amount -> premium-rate per 1000 blocks)
(define-map coverage-tiers
  uint
  uint
)

;; Read-only functions

;; Get policy details
(define-read-only (get-policy (policy-id uint))
  (map-get? policies policy-id)
)

;; Get user policies
(define-read-only (get-user-policies (user principal))
  (map-get? user-policies user)
)

;; Get claim details
(define-read-only (get-claim (claim-id uint))
  (map-get? claims claim-id)
)

;; Get policy claims
(define-read-only (get-policy-claims (policy-id uint))
  (map-get? policy-claims policy-id)
)

;; Get contract statistics
(define-read-only (get-contract-stats)
  {
    total-policies: (var-get total-policies),
    total-claims-paid: (var-get total-claims-paid),
    total-premium-collected: (var-get total-premium-collected),
    insurance-pool: (var-get insurance-pool),
    next-policy-id: (var-get next-policy-id)
  }
)

;; Check if policy is active
(define-read-only (is-policy-active (policy-id uint))
  (match (map-get? policies policy-id)
    policy-data
      (and
        (is-eq (get status policy-data) status-active)
        (<= (get start-block policy-data) stacks-block-height)
        (>= (get end-block policy-data) stacks-block-height)
      )
    false
  )
)

;; Calculate premium for coverage
(define-read-only (calculate-premium (coverage-amount uint) (duration-blocks uint))
  (let
    (
      (rate (default-to u10 (map-get? coverage-tiers coverage-amount)))
      (periods (/ duration-blocks u1000))
    )
    (* (* coverage-amount rate) periods)
  )
)

;; Calculate payout amount based on exceedance
(define-read-only (calculate-payout (coverage-amount uint) (exceedance-factor uint))
  (if (>= exceedance-factor u100)
    ;; Full payout if exceedance >= 100%
    coverage-amount
    ;; Partial payout proportional to exceedance
    (/ (* coverage-amount exceedance-factor) u100)
  )
)

;; Get coverage tier rate
(define-read-only (get-coverage-tier (coverage-amount uint))
  (map-get? coverage-tiers coverage-amount)
)

;; Public functions

;; Purchase policy
(define-public (purchase-policy
  (location-id uint)
  (coverage-amount uint)
  (duration-blocks uint)
)
  (let
    (
      (policy-id (var-get next-policy-id))
      (premium (calculate-premium coverage-amount duration-blocks))
      (caller tx-sender)
    )
    (asserts! (> coverage-amount u0) err-invalid-amount)
    (asserts! (> duration-blocks u0) err-invalid-amount)
    (asserts! (> location-id u0) err-invalid-location)
    
    ;; Transfer premium to contract
    (try! (stx-transfer? premium caller (as-contract tx-sender)))
    
    ;; Create policy
    (map-set policies policy-id
      {
        policy-holder: caller,
        location-id: location-id,
        coverage-amount: coverage-amount,
        premium-paid: premium,
        start-block: stacks-block-height,
        end-block: (+ stacks-block-height duration-blocks),
        status: status-active,
        claim-count: u0
      }
    )
    
    ;; Update user policies
    (match (map-get? user-policies caller)
      existing-policies
        (map-set user-policies caller
          (unwrap-panic (as-max-len? (append existing-policies policy-id) u50))
        )
      (map-set user-policies caller (list policy-id))
    )
    
    ;; Update contract state
    (var-set next-policy-id (+ policy-id u1))
    (var-set total-policies (+ (var-get total-policies) u1))
    (var-set total-premium-collected (+ (var-get total-premium-collected) premium))
    (var-set insurance-pool (+ (var-get insurance-pool) premium))
    
    (ok policy-id)
  )
)

;; Submit claim for payout
(define-public (submit-claim
  (policy-id uint)
  (event-timestamp uint)
  (precipitation-mm uint)
  (duration-minutes uint)
  (exceedance-factor uint)
)
  (let
    (
      (policy (unwrap! (map-get? policies policy-id) err-invalid-policy))
      (claim-id (var-get next-claim-id))
      (payout-amount (calculate-payout (get coverage-amount policy) exceedance-factor))
    )
    ;; Validate policy is active
    (asserts! (is-policy-active policy-id) err-policy-not-active)
    
    ;; Validate caller is policy holder
    (asserts! (is-eq tx-sender (get policy-holder policy)) err-owner-only)
    
    ;; Validate exceedance occurred
    (asserts! (>= exceedance-factor u100) err-insufficient-coverage)
    
    ;; Check insurance pool has sufficient funds
    (asserts! (>= (var-get insurance-pool) payout-amount) err-insufficient-pool)
    
    ;; Transfer payout to policy holder
    (try! (as-contract (stx-transfer? payout-amount tx-sender (get policy-holder policy))))
    
    ;; Create claim record
    (map-set claims claim-id
      {
        policy-id: policy-id,
        claim-amount: payout-amount,
        event-timestamp: event-timestamp,
        precipitation-mm: precipitation-mm,
        duration-minutes: duration-minutes,
        exceedance-factor: exceedance-factor,
        processed-block: stacks-block-height,
        paid: true
      }
    )
    
    ;; Update policy claims list
    (match (map-get? policy-claims policy-id)
      existing-claims
        (map-set policy-claims policy-id
          (unwrap-panic (as-max-len? (append existing-claims claim-id) u20))
        )
      (map-set policy-claims policy-id (list claim-id))
    )
    
    ;; Update policy
    (map-set policies policy-id
      (merge policy
        {
          claim-count: (+ (get claim-count policy) u1),
          status: status-claimed
        }
      )
    )
    
    ;; Update contract state
    (var-set next-claim-id (+ claim-id u1))
    (var-set total-claims-paid (+ (var-get total-claims-paid) payout-amount))
    (var-set insurance-pool (- (var-get insurance-pool) payout-amount))
    
    (ok claim-id)
  )
)

;; Set coverage tier rate (owner only)
(define-public (set-coverage-tier (coverage-amount uint) (rate uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set coverage-tiers coverage-amount rate))
  )
)

;; Cancel policy (owner or policy holder)
(define-public (cancel-policy (policy-id uint))
  (let
    (
      (policy (unwrap! (map-get? policies policy-id) err-invalid-policy))
    )
    (asserts!
      (or
        (is-eq tx-sender contract-owner)
        (is-eq tx-sender (get policy-holder policy))
      )
      err-owner-only
    )
    (asserts! (is-eq (get status policy) status-active) err-policy-not-active)
    
    (ok (map-set policies policy-id
      (merge policy { status: status-cancelled })
    ))
  )
)

;; Deposit to insurance pool (owner only)
(define-public (deposit-to-pool (amount uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (var-set insurance-pool (+ (var-get insurance-pool) amount))
    (ok true)
  )
)

;; Initialize default coverage tiers
(map-set coverage-tiers u1000000 u5)   ;; 1M coverage = 5 per 1000 blocks
(map-set coverage-tiers u5000000 u10)  ;; 5M coverage = 10 per 1000 blocks
(map-set coverage-tiers u10000000 u15) ;; 10M coverage = 15 per 1000 blocks

;; title: pluvial-payouts
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

