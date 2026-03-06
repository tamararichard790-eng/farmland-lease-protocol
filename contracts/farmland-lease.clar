;; Farmland Lease Protocol
;; A smart contract system for managing seasonal agricultural land rentals

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-status (err u104))
(define-constant err-insufficient-payment (err u105))
(define-constant err-land-unavailable (err u106))
(define-constant err-lease-not-active (err u107))
(define-constant err-invalid-amount (err u108))
(define-constant err-payment-failed (err u109))
(define-constant err-already-paid (err u110))

;; Data Variables
(define-data-var land-nonce uint u0)
(define-data-var lease-nonce uint u0)

;; Land Status Options
(define-constant status-available u1)
(define-constant status-leased u2)
(define-constant status-maintenance u3)
(define-constant status-inactive u4)

;; Lease Status Options
(define-constant lease-pending u1)
(define-constant lease-active u2)
(define-constant lease-completed u3)
(define-constant lease-terminated u4)
(define-constant lease-rejected u5)

;; Season Definitions
(define-constant season-spring u1)
(define-constant season-summer u2)
(define-constant season-fall u3)
(define-constant season-winter u4)

;; Data Maps

;; Store farmland details
(define-map lands
  { land-id: uint }
  {
    owner: principal,
    acreage: uint,
    location: (string-ascii 100),
    soil-type: (string-ascii 50),
    rental-rate-per-season: uint,
    security-deposit: uint,
    status: uint,
    created-at: uint,
    total-leases: uint
  }
)

;; Store lease agreements
(define-map leases
  { lease-id: uint }
  {
    land-id: uint,
    tenant: principal,
    owner: principal,
    start-season: uint,
    end-season: uint,
    rental-rate: uint,
    security-deposit: uint,
    total-paid: uint,
    status: uint,
    created-at: uint,
    activated-at: uint,
    completed-at: uint
  }
)

;; Track payment records
(define-map payment-records
  { lease-id: uint, payment-number: uint }
  {
    amount: uint,
    paid-at: uint,
    season: uint
  }
)

;; Track lands by owner
(define-map owner-lands
  { owner: principal, land-id: uint }
  { active: bool }
)

;; Track leases by tenant
(define-map tenant-leases
  { tenant: principal, lease-id: uint }
  { active: bool }
)

;; Track payment count per lease
(define-map lease-payment-count
  { lease-id: uint }
  { count: uint }
)

;; Private Functions

(define-private (transfer-stx (amount uint) (sender principal) (recipient principal))
  (stx-transfer? amount sender recipient)
)

;; Read-only Functions

(define-read-only (get-land-details (land-id uint))
  (map-get? lands { land-id: land-id })
)

(define-read-only (get-lease-details (lease-id uint))
  (map-get? leases { lease-id: lease-id })
)

(define-read-only (get-payment-record (lease-id uint) (payment-number uint))
  (map-get? payment-records { lease-id: lease-id, payment-number: payment-number })
)

(define-read-only (get-land-nonce)
  (var-get land-nonce)
)

(define-read-only (get-lease-nonce)
  (var-get lease-nonce)
)

(define-read-only (check-land-availability (land-id uint))
  (match (map-get? lands { land-id: land-id })
    land-data (is-eq (get status land-data) status-available)
    false
  )
)

(define-read-only (get-lease-payment-count (lease-id uint))
  (default-to 
    { count: u0 }
    (map-get? lease-payment-count { lease-id: lease-id })
  )
)

(define-read-only (is-land-owner (land-id uint) (caller principal))
  (match (map-get? lands { land-id: land-id })
    land-data (is-eq (get owner land-data) caller)
    false
  )
)

(define-read-only (is-lease-tenant (lease-id uint) (caller principal))
  (match (map-get? leases { lease-id: lease-id })
    lease-data (is-eq (get tenant lease-data) caller)
    false
  )
)

;; Public Functions

;; Register new farmland
(define-public (register-land 
    (acreage uint)
    (location (string-ascii 100))
    (soil-type (string-ascii 50))
    (rental-rate-per-season uint)
    (security-deposit uint)
  )
  (let
    (
      (new-land-id (+ (var-get land-nonce) u1))
      (current-block stacks-block-height)
    )
    (asserts! (> acreage u0) err-invalid-amount)
    (asserts! (> rental-rate-per-season u0) err-invalid-amount)
    (asserts! (> security-deposit u0) err-invalid-amount)
    
    (map-set lands
      { land-id: new-land-id }
      {
        owner: tx-sender,
        acreage: acreage,
        location: location,
        soil-type: soil-type,
        rental-rate-per-season: rental-rate-per-season,
        security-deposit: security-deposit,
        status: status-available,
        created-at: current-block,
        total-leases: u0
      }
    )
    
    (map-set owner-lands
      { owner: tx-sender, land-id: new-land-id }
      { active: true }
    )
    
    (var-set land-nonce new-land-id)
    (ok new-land-id)
  )
)

;; Update land status
(define-public (update-land-status (land-id uint) (new-status uint))
  (let
    (
      (land-data (unwrap! (map-get? lands { land-id: land-id }) err-not-found))
    )
    (asserts! (is-eq (get owner land-data) tx-sender) err-unauthorized)
    (asserts! (<= new-status u4) err-invalid-status)
    
    (map-set lands
      { land-id: land-id }
      (merge land-data { status: new-status })
    )
    (ok true)
  )
)

;; Apply for lease
(define-public (apply-for-lease
    (land-id uint)
    (start-season uint)
    (end-season uint)
  )
  (let
    (
      (land-data (unwrap! (map-get? lands { land-id: land-id }) err-not-found))
      (new-lease-id (+ (var-get lease-nonce) u1))
      (current-block stacks-block-height)
      (security-amount (get security-deposit land-data))
    )
    (asserts! (is-eq (get status land-data) status-available) err-land-unavailable)
    (asserts! (<= start-season u4) err-invalid-status)
    (asserts! (<= end-season u4) err-invalid-status)
    (asserts! (<= start-season end-season) err-invalid-status)
    
    ;; Transfer security deposit
    (unwrap! (transfer-stx security-amount tx-sender (as-contract tx-sender)) err-payment-failed)
    
    (map-set leases
      { lease-id: new-lease-id }
      {
        land-id: land-id,
        tenant: tx-sender,
        owner: (get owner land-data),
        start-season: start-season,
        end-season: end-season,
        rental-rate: (get rental-rate-per-season land-data),
        security-deposit: security-amount,
        total-paid: u0,
        status: lease-pending,
        created-at: current-block,
        activated-at: u0,
        completed-at: u0
      }
    )
    
    (map-set tenant-leases
      { tenant: tx-sender, lease-id: new-lease-id }
      { active: true }
    )
    
    (map-set lease-payment-count
      { lease-id: new-lease-id }
      { count: u0 }
    )
    
    (var-set lease-nonce new-lease-id)
    (ok new-lease-id)
  )
)

;; Approve lease application
(define-public (approve-lease (lease-id uint))
  (let
    (
      (lease-data (unwrap! (map-get? leases { lease-id: lease-id }) err-not-found))
      (land-id (get land-id lease-data))
      (land-data (unwrap! (map-get? lands { land-id: land-id }) err-not-found))
      (current-block stacks-block-height)
    )
    (asserts! (is-eq (get owner lease-data) tx-sender) err-unauthorized)
    (asserts! (is-eq (get status lease-data) lease-pending) err-invalid-status)
    
    ;; Update lease status
    (map-set leases
      { lease-id: lease-id }
      (merge lease-data 
        { 
          status: lease-active,
          activated-at: current-block
        }
      )
    )
    
    ;; Update land status
    (map-set lands
      { land-id: land-id }
      (merge land-data 
        { 
          status: status-leased,
          total-leases: (+ (get total-leases land-data) u1)
        }
      )
    )
    
    (ok true)
  )
)

;; Reject lease application
(define-public (reject-lease (lease-id uint))
  (let
    (
      (lease-data (unwrap! (map-get? leases { lease-id: lease-id }) err-not-found))
      (security-amount (get security-deposit lease-data))
      (tenant (get tenant lease-data))
    )
    (asserts! (is-eq (get owner lease-data) tx-sender) err-unauthorized)
    (asserts! (is-eq (get status lease-data) lease-pending) err-invalid-status)
    
    ;; Return security deposit
    (unwrap! (as-contract (transfer-stx security-amount tx-sender tenant)) err-payment-failed)
    
    ;; Update lease status
    (map-set leases
      { lease-id: lease-id }
      (merge lease-data { status: lease-rejected })
    )
    
    (ok true)
  )
)

;; Make rental payment
(define-public (make-rental-payment (lease-id uint) (season uint))
  (let
    (
      (lease-data (unwrap! (map-get? leases { lease-id: lease-id }) err-not-found))
      (payment-count-data (get-lease-payment-count lease-id))
      (current-payment-count (get count payment-count-data))
      (new-payment-number (+ current-payment-count u1))
      (rental-amount (get rental-rate lease-data))
      (current-block stacks-block-height)
    )
    (asserts! (is-eq (get tenant lease-data) tx-sender) err-unauthorized)
    (asserts! (is-eq (get status lease-data) lease-active) err-lease-not-active)
    (asserts! (<= season u4) err-invalid-status)
    
    ;; Check payment doesn't already exist
    (asserts! (is-none (map-get? payment-records { lease-id: lease-id, payment-number: new-payment-number })) err-already-paid)
    
    ;; Transfer rental payment to owner
    (unwrap! (transfer-stx rental-amount tx-sender (get owner lease-data)) err-payment-failed)
    
    ;; Record payment
    (map-set payment-records
      { lease-id: lease-id, payment-number: new-payment-number }
      {
        amount: rental-amount,
        paid-at: current-block,
        season: season
      }
    )
    
    ;; Update payment count
    (map-set lease-payment-count
      { lease-id: lease-id }
      { count: new-payment-number }
    )
    
    ;; Update lease total paid
    (map-set leases
      { lease-id: lease-id }
      (merge lease-data { total-paid: (+ (get total-paid lease-data) rental-amount) })
    )
    
    (ok new-payment-number)
  )
)

;; Complete lease and return security deposit
(define-public (complete-lease (lease-id uint))
  (let
    (
      (lease-data (unwrap! (map-get? leases { lease-id: lease-id }) err-not-found))
      (land-id (get land-id lease-data))
      (land-data (unwrap! (map-get? lands { land-id: land-id }) err-not-found))
      (security-amount (get security-deposit lease-data))
      (tenant (get tenant lease-data))
      (current-block stacks-block-height)
    )
    (asserts! (is-eq (get owner lease-data) tx-sender) err-unauthorized)
    (asserts! (is-eq (get status lease-data) lease-active) err-invalid-status)
    
    ;; Return security deposit to tenant
    (unwrap! (as-contract (transfer-stx security-amount tx-sender tenant)) err-payment-failed)
    
    ;; Update lease status
    (map-set leases
      { lease-id: lease-id }
      (merge lease-data 
        { 
          status: lease-completed,
          completed-at: current-block
        }
      )
    )
    
    ;; Update land status back to available
    (map-set lands
      { land-id: land-id }
      (merge land-data { status: status-available })
    )
    
    (ok true)
  )
)

;; Terminate lease early
(define-public (terminate-lease (lease-id uint))
  (let
    (
      (lease-data (unwrap! (map-get? leases { lease-id: lease-id }) err-not-found))
      (land-id (get land-id lease-data))
      (land-data (unwrap! (map-get? lands { land-id: land-id }) err-not-found))
      (security-amount (get security-deposit lease-data))
      (owner (get owner lease-data))
      (current-block stacks-block-height)
    )
    (asserts! (is-eq (get owner lease-data) tx-sender) err-unauthorized)
    (asserts! (is-eq (get status lease-data) lease-active) err-invalid-status)
    
    ;; Transfer security deposit to owner as penalty
    (unwrap! (as-contract (transfer-stx security-amount tx-sender owner)) err-payment-failed)
    
    ;; Update lease status
    (map-set leases
      { lease-id: lease-id }
      (merge lease-data 
        { 
          status: lease-terminated,
          completed-at: current-block
        }
      )
    )
    
    ;; Update land status back to available
    (map-set lands
      { land-id: land-id }
      (merge land-data { status: status-available })
    )
    
    (ok true)
  )
)

;; Renew lease for additional seasons
(define-public (renew-lease
    (lease-id uint)
    (new-end-season uint)
  )
  (let
    (
      (lease-data (unwrap! (map-get? leases { lease-id: lease-id }) err-not-found))
    )
    (asserts! (is-eq (get tenant lease-data) tx-sender) err-unauthorized)
    (asserts! (is-eq (get status lease-data) lease-active) err-invalid-status)
    (asserts! (<= new-end-season u4) err-invalid-status)
    (asserts! (> new-end-season (get end-season lease-data)) err-invalid-status)
    
    ;; Update lease end season
    (map-set leases
      { lease-id: lease-id }
      (merge lease-data { end-season: new-end-season })
    )
    
    (ok true)
  )
)

;; Update land rental terms
(define-public (update-rental-terms
    (land-id uint)
    (new-rental-rate uint)
    (new-security-deposit uint)
  )
  (let
    (
      (land-data (unwrap! (map-get? lands { land-id: land-id }) err-not-found))
    )
    (asserts! (is-eq (get owner land-data) tx-sender) err-unauthorized)
    (asserts! (> new-rental-rate u0) err-invalid-amount)
    (asserts! (> new-security-deposit u0) err-invalid-amount)
    
    (map-set lands
      { land-id: land-id }
      (merge land-data 
        {
          rental-rate-per-season: new-rental-rate,
          security-deposit: new-security-deposit
        }
      )
    )
    
    (ok true)
  )
)

;; title: farmland-lease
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

