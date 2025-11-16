;; FairAid - Decentralized Aid Credit Rating System
;; Ensures transparent and fair disbursement of humanitarian aid through blockchain technology

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-unauthorized (err u100))
(define-constant err-already-registered (err u101))
(define-constant err-not-registered (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-request-not-found (err u104))
(define-constant err-invalid-status (err u105))
(define-constant err-insufficient-score (err u106))
(define-constant err-already-disbursed (err u107))
(define-constant err-not-approved (err u108))
(define-constant err-invalid-score (err u109))
(define-constant err-organization-not-found (err u110))
(define-constant err-not-organization (err u111))
(define-constant err-already-exists (err u112))

;; Minimum and maximum credit scores
(define-constant min-credit-score u300)
(define-constant max-credit-score u850)
(define-constant default-credit-score u500)

;; Aid request statuses
(define-constant status-pending u1)
(define-constant status-approved u2)
(define-constant status-disbursed u3)
(define-constant status-rejected u4)
(define-constant status-repaid u5)

;; Data Variables
(define-data-var next-request-id uint u1)
(define-data-var next-disbursement-id uint u1)
(define-data-var next-organization-id uint u1)
(define-data-var total-aid-disbursed uint u0)
(define-data-var total-recipients uint u0)
(define-data-var total-organizations uint u0)

;; Data Maps

;; Recipient information storage
(define-map recipients
  principal
  {
    registered-at: uint,
    credit-score: uint,
    total-received: uint,
    total-repaid: uint,
    request-count: uint,
    verification-status: bool,
    active-status: bool,
    last-request-at: uint
  }
)

;; Aid requests tracking
(define-map aid-requests
  uint
  {
    recipient: principal,
    amount: uint,
    status: uint,
    requested-at: uint,
    approved-at: uint,
    disbursed-at: uint,
    organization-id: uint,
    justification: (string-ascii 256),
    approved-by: (optional principal)
  }
)

;; Disbursement records
(define-map disbursements
  uint
  {
    request-id: uint,
    recipient: principal,
    amount: uint,
    disbursed-at: uint,
    organization-id: uint,
    disbursed-by: principal
  }
)

;; Organization registry
(define-map organizations
  uint
  {
    name: (string-ascii 64),
    admin: principal,
    registered-at: uint,
    total-disbursed: uint,
    active-status: bool,
    verification-level: uint
  }
)

;; Organization lookup by principal
(define-map organization-principals
  principal
  uint
)

;; Recipient request history
(define-map recipient-requests
  { recipient: principal, index: uint }
  uint
)

;; Recipient disbursement history
(define-map recipient-disbursements
  { recipient: principal, index: uint }
  uint
)

;; Credit score adjustment records
(define-map credit-adjustments
  { recipient: principal, timestamp: uint }
  {
    old-score: uint,
    new-score: uint,
    reason: (string-ascii 128),
    adjusted-by: principal
  }
)

;; Private Functions

;; Calculate maximum aid amount based on credit score
(define-private (calculate-aid-limit (credit-score uint))
  (if (>= credit-score u750)
    u10000000000 ;; 10,000 STX for excellent credit
    (if (>= credit-score u650)
      u5000000000 ;; 5,000 STX for good credit
      (if (>= credit-score u550)
        u2500000000 ;; 2,500 STX for fair credit
        (if (>= credit-score u450)
          u1000000000 ;; 1,000 STX for poor credit
          u500000000 ;; 500 STX for very poor credit
        )
      )
    )
  )
)

;; Validate credit score range
(define-private (is-valid-score (score uint))
  (and (>= score min-credit-score) (<= score max-credit-score))
)

;; Check if recipient exists
(define-private (recipient-exists (recipient principal))
  (is-some (map-get? recipients recipient))
)

;; Check if organization exists
(define-private (organization-exists (org-id uint))
  (is-some (map-get? organizations org-id))
)

;; Get organization ID by principal
(define-private (get-organization-id (principal principal))
  (map-get? organization-principals principal)
)

;; Public Functions

;; Register a new recipient
(define-public (register-recipient)
  (let
    (
      (caller tx-sender)
    )
    (asserts! (not (recipient-exists caller)) err-already-registered)
    (map-set recipients caller
      {
        registered-at: stacks-block-height,
        credit-score: default-credit-score,
        total-received: u0,
        total-repaid: u0,
        request-count: u0,
        verification-status: false,
        active-status: true,
        last-request-at: u0
      }
    )
    (var-set total-recipients (+ (var-get total-recipients) u1))
    (ok true)
  )
)

;; Submit an aid request
(define-public (submit-aid-request (amount uint) (justification (string-ascii 256)) (organization-id uint))
  (let
    (
      (caller tx-sender)
      (request-id (var-get next-request-id))
      (recipient-data (unwrap! (map-get? recipients caller) err-not-registered))
      (credit-score (get credit-score recipient-data))
      (max-amount (calculate-aid-limit credit-score))
    )
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (<= amount max-amount) err-insufficient-score)
    (asserts! (get active-status recipient-data) err-invalid-status)
    (asserts! (organization-exists organization-id) err-organization-not-found)
    
    (map-set aid-requests request-id
      {
        recipient: caller,
        amount: amount,
        status: status-pending,
        requested-at: stacks-block-height,
        approved-at: u0,
        disbursed-at: u0,
        organization-id: organization-id,
        justification: justification,
        approved-by: none
      }
    )
    
    ;; Update recipient data
    (map-set recipients caller
      (merge recipient-data
        {
          request-count: (+ (get request-count recipient-data) u1),
          last-request-at: stacks-block-height
        }
      )
    )
    
    ;; Store request in recipient history
    (map-set recipient-requests
      { recipient: caller, index: (get request-count recipient-data) }
      request-id
    )
    
    (var-set next-request-id (+ request-id u1))
    (ok request-id)
  )
)

;; Approve an aid request (organization only)
(define-public (approve-aid-request (request-id uint))
  (let
    (
      (caller tx-sender)
      (org-id (unwrap! (get-organization-id caller) err-not-organization))
      (request-data (unwrap! (map-get? aid-requests request-id) err-request-not-found))
      (org-data (unwrap! (map-get? organizations org-id) err-organization-not-found))
    )
    (asserts! (is-eq (get status request-data) status-pending) err-invalid-status)
    (asserts! (is-eq (get organization-id request-data) org-id) err-unauthorized)
    (asserts! (get active-status org-data) err-invalid-status)
    
    (map-set aid-requests request-id
      (merge request-data
        {
          status: status-approved,
          approved-at: stacks-block-height,
          approved-by: (some caller)
        }
      )
    )
    (ok true)
  )
)

;; Disburse aid after approval (organization only)
(define-public (disburse-aid (request-id uint))
  (let
    (
      (caller tx-sender)
      (org-id (unwrap! (get-organization-id caller) err-not-organization))
      (request-data (unwrap! (map-get? aid-requests request-id) err-request-not-found))
      (recipient (get recipient request-data))
      (amount (get amount request-data))
      (disbursement-id (var-get next-disbursement-id))
      (recipient-data (unwrap! (map-get? recipients recipient) err-not-registered))
      (org-data (unwrap! (map-get? organizations org-id) err-organization-not-found))
    )
    (asserts! (is-eq (get status request-data) status-approved) err-not-approved)
    (asserts! (is-eq (get organization-id request-data) org-id) err-unauthorized)
    
    ;; Update request status
    (map-set aid-requests request-id
      (merge request-data
        {
          status: status-disbursed,
          disbursed-at: stacks-block-height
        }
      )
    )
    
    ;; Record disbursement
    (map-set disbursements disbursement-id
      {
        request-id: request-id,
        recipient: recipient,
        amount: amount,
        disbursed-at: stacks-block-height,
        organization-id: org-id,
        disbursed-by: caller
      }
    )
    
    ;; Update recipient statistics
    (map-set recipients recipient
      (merge recipient-data
        {
          total-received: (+ (get total-received recipient-data) amount)
        }
      )
    )
    
    ;; Update organization statistics
    (map-set organizations org-id
      (merge org-data
        {
          total-disbursed: (+ (get total-disbursed org-data) amount)
        }
      )
    )
    
    ;; Update global statistics
    (var-set total-aid-disbursed (+ (var-get total-aid-disbursed) amount))
    (var-set next-disbursement-id (+ disbursement-id u1))
    
    (ok disbursement-id)
  )
)

;; Reject an aid request (organization only)
(define-public (reject-aid-request (request-id uint))
  (let
    (
      (caller tx-sender)
      (org-id (unwrap! (get-organization-id caller) err-not-organization))
      (request-data (unwrap! (map-get? aid-requests request-id) err-request-not-found))
    )
    (asserts! (is-eq (get status request-data) status-pending) err-invalid-status)
    (asserts! (is-eq (get organization-id request-data) org-id) err-unauthorized)
    
    (map-set aid-requests request-id
      (merge request-data { status: status-rejected })
    )
    (ok true)
  )
)

;; Update recipient credit score (organization only)
(define-public (update-credit-score (recipient principal) (new-score uint) (reason (string-ascii 128)))
  (let
    (
      (caller tx-sender)
      (org-id (unwrap! (get-organization-id caller) err-not-organization))
      (recipient-data (unwrap! (map-get? recipients recipient) err-not-registered))
      (old-score (get credit-score recipient-data))
    )
    (asserts! (is-valid-score new-score) err-invalid-score)
    
    (map-set recipients recipient
      (merge recipient-data { credit-score: new-score })
    )
    
    (map-set credit-adjustments
      { recipient: recipient, timestamp: stacks-block-height }
      {
        old-score: old-score,
        new-score: new-score,
        reason: reason,
        adjusted-by: caller
      }
    )
    (ok true)
  )
)

;; Register a new aid organization
(define-public (register-organization (name (string-ascii 64)) (admin principal))
  (let
    (
      (caller tx-sender)
      (org-id (var-get next-organization-id))
    )
    (asserts! (or (is-eq caller contract-owner) (is-eq caller admin)) err-unauthorized)
    (asserts! (is-none (get-organization-id admin)) err-already-exists)
    
    (map-set organizations org-id
      {
        name: name,
        admin: admin,
        registered-at: stacks-block-height,
        total-disbursed: u0,
        active-status: true,
        verification-level: u1
      }
    )
    
    (map-set organization-principals admin org-id)
    
    (var-set next-organization-id (+ org-id u1))
    (var-set total-organizations (+ (var-get total-organizations) u1))
    (ok org-id)
  )
)

;; Mark aid as repaid
(define-public (mark-repayment (request-id uint) (amount uint))
  (let
    (
      (caller tx-sender)
      (request-data (unwrap! (map-get? aid-requests request-id) err-request-not-found))
      (recipient (get recipient request-data))
      (recipient-data (unwrap! (map-get? recipients recipient) err-not-registered))
    )
    (asserts! (is-eq caller recipient) err-unauthorized)
    (asserts! (is-eq (get status request-data) status-disbursed) err-invalid-status)
    (asserts! (> amount u0) err-invalid-amount)
    
    (map-set recipients recipient
      (merge recipient-data
        {
          total-repaid: (+ (get total-repaid recipient-data) amount),
          credit-score: (if (< (get credit-score recipient-data) max-credit-score)
                          (+ (get credit-score recipient-data) u10)
                          max-credit-score)
        }
      )
    )
    
    (if (>= (+ (get total-repaid recipient-data) amount) (get amount request-data))
      (map-set aid-requests request-id
        (merge request-data { status: status-repaid })
      )
      true
    )
    (ok true)
  )
)

;; Verify recipient (organization only)
(define-public (verify-recipient (recipient principal))
  (let
    (
      (caller tx-sender)
      (org-id (unwrap! (get-organization-id caller) err-not-organization))
      (recipient-data (unwrap! (map-get? recipients recipient) err-not-registered))
    )
    (map-set recipients recipient
      (merge recipient-data
        {
          verification-status: true,
          credit-score: (if (< (get credit-score recipient-data) u600)
                          u600
                          (get credit-score recipient-data))
        }
      )
    )
    (ok true)
  )
)

;; Deactivate recipient (organization only)
(define-public (deactivate-recipient (recipient principal))
  (let
    (
      (caller tx-sender)
      (org-id (unwrap! (get-organization-id caller) err-not-organization))
      (recipient-data (unwrap! (map-get? recipients recipient) err-not-registered))
    )
    (map-set recipients recipient
      (merge recipient-data { active-status: false })
    )
    (ok true)
  )
)

;; Reactivate recipient (organization only)
(define-public (reactivate-recipient (recipient principal))
  (let
    (
      (caller tx-sender)
      (org-id (unwrap! (get-organization-id caller) err-not-organization))
      (recipient-data (unwrap! (map-get? recipients recipient) err-not-registered))
    )
    (map-set recipients recipient
      (merge recipient-data { active-status: true })
    )
    (ok true)
  )
)

;; Read-Only Functions

;; Get recipient information
(define-read-only (get-recipient-info (recipient principal))
  (map-get? recipients recipient)
)

;; Get recipient credit score
(define-read-only (get-credit-score (recipient principal))
  (match (map-get? recipients recipient)
    recipient-data (ok (get credit-score recipient-data))
    err-not-registered
  )
)

;; Get aid request details
(define-read-only (get-aid-request (request-id uint))
  (map-get? aid-requests request-id)
)

;; Get disbursement details
(define-read-only (get-disbursement (disbursement-id uint))
  (map-get? disbursements disbursement-id)
)

;; Get organization information
(define-read-only (get-organization-info (org-id uint))
  (map-get? organizations org-id)
)

;; Get organization by principal
(define-read-only (get-organization-by-principal (principal principal))
  (match (get-organization-id principal)
    org-id (map-get? organizations org-id)
    none
  )
)

;; Calculate maximum aid amount for recipient
(define-read-only (calculate-max-aid-amount (recipient principal))
  (match (map-get? recipients recipient)
    recipient-data (ok (calculate-aid-limit (get credit-score recipient-data)))
    err-not-registered
  )
)

;; Get recipient request history
(define-read-only (get-recipient-request (recipient principal) (index uint))
  (map-get? recipient-requests { recipient: recipient, index: index })
)

;; Get total aid disbursed globally
(define-read-only (get-total-aid-disbursed)
  (ok (var-get total-aid-disbursed))
)

;; Get total recipients count
(define-read-only (get-total-recipients)
  (ok (var-get total-recipients))
)

;; Get total organizations count
(define-read-only (get-total-organizations)
  (ok (var-get total-organizations))
)

;; Get next request ID
(define-read-only (get-next-request-id)
  (ok (var-get next-request-id))
)

;; Check if recipient is verified
(define-read-only (is-recipient-verified (recipient principal))
  (match (map-get? recipients recipient)
    recipient-data (ok (get verification-status recipient-data))
    err-not-registered
  )
)

;; Check if recipient is active
(define-read-only (is-recipient-active (recipient principal))
  (match (map-get? recipients recipient)
    recipient-data (ok (get active-status recipient-data))
    err-not-registered
  )
)

;; Get credit adjustment history
(define-read-only (get-credit-adjustment (recipient principal) (timestamp uint))
  (map-get? credit-adjustments { recipient: recipient, timestamp: timestamp })
)

;; title: fairaid-core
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

