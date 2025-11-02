;; Crop Insurance Handler Smart Contract
;; Manages parametric crop insurance with automated weather-based payouts

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-policy-expired (err u103))
(define-constant err-policy-inactive (err u104))
(define-constant err-insufficient-pool (err u105))
(define-constant err-invalid-amount (err u106))
(define-constant err-already-paid (err u107))
(define-constant err-no-damage (err u108))

;; Policy Status
(define-constant status-active u1)
(define-constant status-expired u2)
(define-constant status-claimed u3)
(define-constant status-cancelled u4)

;; Weather Event Types
(define-constant event-drought u1)
(define-constant event-flood u2)
(define-constant event-frost u3)
(define-constant event-hail u4)
(define-constant event-storm u5)

;; Data Variables
(define-data-var policy-nonce uint u0)
(define-data-var claim-nonce uint u0)
(define-data-var insurance-pool uint u0)
(define-data-var total-payouts uint u0)

;; Data Maps

;; Farm Policies
(define-map farm-policies
    { policy-id: uint }
    {
        farmer: principal,
        farm-location: (string-ascii 100),
        crop-type: (string-ascii 50),
        coverage-amount: uint,
        premium-paid: uint,
        start-date: uint,
        end-date: uint,
        status: uint,
        weather-threshold: uint,
        created-at: uint
    }
)

;; Weather Events
(define-map weather-events
    { event-id: uint }
    {
        location: (string-ascii 100),
        event-type: uint,
        severity: uint,
        timestamp: uint,
        reported-by: principal
    }
)

;; Claims Records
(define-map claims
    { claim-id: uint }
    {
        policy-id: uint,
        farmer: principal,
        event-id: uint,
        damage-percentage: uint,
        payout-amount: uint,
        claim-date: uint,
        processed: bool,
        approved: bool
    }
)

;; Policy Claims Index
(define-map policy-claims-count
    { policy-id: uint }
    { count: uint }
)

;; Farmer Policies Index
(define-map farmer-policy-count
    { farmer: principal }
    { count: uint }
)

;; Oracle Authorization
(define-map authorized-oracles
    { oracle: principal }
    { is-authorized: bool }
)

;; Read-only functions

(define-read-only (get-policy (policy-id uint))
    (map-get? farm-policies { policy-id: policy-id })
)

(define-read-only (get-weather-event (event-id uint))
    (map-get? weather-events { event-id: event-id })
)

(define-read-only (get-claim (claim-id uint))
    (map-get? claims { claim-id: claim-id })
)

(define-read-only (get-pool-balance)
    (ok (var-get insurance-pool))
)

(define-read-only (get-total-payouts)
    (ok (var-get total-payouts))
)

(define-read-only (is-authorized-oracle (oracle principal))
    (default-to false
        (get is-authorized (map-get? authorized-oracles { oracle: oracle }))
    )
)

(define-read-only (get-policy-claims-count (policy-id uint))
    (default-to u0
        (get count (map-get? policy-claims-count { policy-id: policy-id }))
    )
)

(define-read-only (calculate-payout (coverage-amount uint) (damage-percentage uint))
    (/ (* coverage-amount damage-percentage) u100)
)

;; Public functions

;; Register farm insurance policy
(define-public (register-farm-policy
    (farm-location (string-ascii 100))
    (crop-type (string-ascii 50))
    (coverage-amount uint)
    (premium uint)
    (duration-blocks uint)
    (weather-threshold uint)
)
    (let
        (
            (policy-id (+ (var-get policy-nonce) u1))
            (farmer tx-sender)
            (current-height stacks-block-height)
            (end-date (+ current-height duration-blocks))
            (farmer-count (default-to u0 (get count (map-get? farmer-policy-count { farmer: farmer }))))
        )
        (asserts! (> coverage-amount u0) err-invalid-amount)
        (asserts! (> premium u0) err-invalid-amount)
        (map-set farm-policies
            { policy-id: policy-id }
            {
                farmer: farmer,
                farm-location: farm-location,
                crop-type: crop-type,
                coverage-amount: coverage-amount,
                premium-paid: premium,
                start-date: current-height,
                end-date: end-date,
                status: status-active,
                weather-threshold: weather-threshold,
                created-at: current-height
            }
        )
        (map-set farmer-policy-count
            { farmer: farmer }
            { count: (+ farmer-count u1) }
        )
        (var-set insurance-pool (+ (var-get insurance-pool) premium))
        (var-set policy-nonce policy-id)
        (ok policy-id)
    )
)

;; Oracle submits weather data
(define-public (submit-weather-data
    (location (string-ascii 100))
    (event-type uint)
    (severity uint)
)
    (let
        (
            (event-id (+ (var-get claim-nonce) u1))
            (current-height stacks-block-height)
        )
        (asserts! (is-authorized-oracle tx-sender) err-unauthorized)
        (asserts! (and (>= event-type event-drought) (<= event-type event-storm)) err-invalid-amount)
        (map-set weather-events
            { event-id: event-id }
            {
                location: location,
                event-type: event-type,
                severity: severity,
                timestamp: current-height,
                reported-by: tx-sender
            }
        )
        (var-set claim-nonce event-id)
        (ok event-id)
    )
)

;; Verify crop damage and create claim
(define-public (verify-crop-damage
    (policy-id uint)
    (event-id uint)
    (damage-percentage uint)
)
    (let
        (
            (policy (unwrap! (map-get? farm-policies { policy-id: policy-id }) err-not-found))
            (event (unwrap! (map-get? weather-events { event-id: event-id }) err-not-found))
            (claim-id (+ (var-get claim-nonce) u1))
            (current-height stacks-block-height)
            (claims-count (get-policy-claims-count policy-id))
        )
        (asserts! (is-authorized-oracle tx-sender) err-unauthorized)
        (asserts! (is-eq (get status policy) status-active) err-policy-inactive)
        (asserts! (<= current-height (get end-date policy)) err-policy-expired)
        (asserts! (<= damage-percentage u100) err-invalid-amount)
        (asserts! (>= (get severity event) (get weather-threshold policy)) err-no-damage)
        (map-set claims
            { claim-id: claim-id }
            {
                policy-id: policy-id,
                farmer: (get farmer policy),
                event-id: event-id,
                damage-percentage: damage-percentage,
                payout-amount: (calculate-payout (get coverage-amount policy) damage-percentage),
                claim-date: current-height,
                processed: false,
                approved: false
            }
        )
        (map-set policy-claims-count
            { policy-id: policy-id }
            { count: (+ claims-count u1) }
        )
        (var-set claim-nonce claim-id)
        (ok claim-id)
    )
)

;; Process automatic payout
(define-public (process-automatic-payout (claim-id uint))
    (let
        (
            (claim (unwrap! (map-get? claims { claim-id: claim-id }) err-not-found))
            (policy (unwrap! (map-get? farm-policies { policy-id: (get policy-id claim) }) err-not-found))
            (payout (get payout-amount claim))
            (current-pool (var-get insurance-pool))
        )
        (asserts! (or (is-authorized-oracle tx-sender) (is-eq tx-sender contract-owner)) err-unauthorized)
        (asserts! (not (get processed claim)) err-already-paid)
        (asserts! (>= current-pool payout) err-insufficient-pool)
        (map-set claims
            { claim-id: claim-id }
            (merge claim {
                processed: true,
                approved: true
            })
        )
        (map-set farm-policies
            { policy-id: (get policy-id claim) }
            (merge policy { status: status-claimed })
        )
        (var-set insurance-pool (- current-pool payout))
        (var-set total-payouts (+ (var-get total-payouts) payout))
        (ok payout)
    )
)

;; Contribute to insurance pool
(define-public (contribute-to-pool (amount uint))
    (begin
        (asserts! (> amount u0) err-invalid-amount)
        (var-set insurance-pool (+ (var-get insurance-pool) amount))
        (ok true)
    )
)

;; Authorize oracle
(define-public (authorize-oracle (oracle principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (map-set authorized-oracles
            { oracle: oracle }
            { is-authorized: true }
        )
        (ok true)
    )
)

;; Revoke oracle authorization
(define-public (revoke-oracle (oracle principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (map-set authorized-oracles
            { oracle: oracle }
            { is-authorized: false }
        )
        (ok true)
    )
)

;; Cancel policy
(define-public (cancel-policy (policy-id uint))
    (let
        (
            (policy (unwrap! (map-get? farm-policies { policy-id: policy-id }) err-not-found))
        )
        (asserts! (is-eq tx-sender (get farmer policy)) err-unauthorized)
        (asserts! (is-eq (get status policy) status-active) err-policy-inactive)
        (map-set farm-policies
            { policy-id: policy-id }
            (merge policy { status: status-cancelled })
        )
        (ok true)
    )
)

;; Renew policy
(define-public (renew-policy (policy-id uint) (additional-premium uint) (extension-blocks uint))
    (let
        (
            (policy (unwrap! (map-get? farm-policies { policy-id: policy-id }) err-not-found))
            (new-end-date (+ (get end-date policy) extension-blocks))
        )
        (asserts! (is-eq tx-sender (get farmer policy)) err-unauthorized)
        (asserts! (> additional-premium u0) err-invalid-amount)
        (map-set farm-policies
            { policy-id: policy-id }
            (merge policy {
                end-date: new-end-date,
                premium-paid: (+ (get premium-paid policy) additional-premium),
                status: status-active
            })
        )
        (var-set insurance-pool (+ (var-get insurance-pool) additional-premium))
        (ok true)
    )
)

