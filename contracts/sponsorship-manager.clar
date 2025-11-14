;; Sports Sponsorship Manager Contract
;; Manages transparent milestone-based sponsorship deals between sponsors and athletes

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-insufficient-funds (err u104))
(define-constant err-already-verified (err u105))
(define-constant err-deal-inactive (err u106))
(define-constant err-milestone-not-verified (err u107))
(define-constant err-invalid-milestone (err u108))
(define-constant err-deal-exists (err u109))
(define-constant err-invalid-duration (err u110))
(define-constant err-milestone-exists (err u111))
(define-constant err-no-payment-due (err u112))
(define-constant err-transfer-failed (err u113))

;; Data Variables
(define-data-var deal-nonce uint u0)
(define-data-var milestone-nonce uint u0)

;; Data Maps
(define-map deals
  { deal-id: uint }
  {
    sponsor: principal,
    athlete: principal,
    total-amount: uint,
    deposited-amount: uint,
    paid-amount: uint,
    start-block: uint,
    end-block: uint,
    active: bool,
    milestone-count: uint
  }
)

(define-map milestones
  { deal-id: uint, milestone-id: uint }
  {
    description: (string-ascii 256),
    amount: uint,
    verified: bool,
    verified-at-block: uint,
    claimed: bool
  }
)

(define-map deal-balances
  { deal-id: uint }
  { balance: uint }
)

(define-map athlete-pending-payments
  { deal-id: uint, athlete: principal }
  { amount: uint }
)

(define-map sponsor-deals
  { sponsor: principal, index: uint }
  { deal-id: uint }
)

(define-map athlete-deals
  { athlete: principal, index: uint }
  { deal-id: uint }
)

(define-map sponsor-deal-count
  { sponsor: principal }
  { count: uint }
)

(define-map athlete-deal-count
  { athlete: principal }
  { count: uint }
)

;; Private Functions
(define-private (increment-deal-nonce)
  (let ((current-nonce (var-get deal-nonce)))
    (var-set deal-nonce (+ current-nonce u1))
    current-nonce
  )
)

(define-private (increment-milestone-nonce)
  (let ((current-nonce (var-get milestone-nonce)))
    (var-set milestone-nonce (+ current-nonce u1))
    current-nonce
  )
)

(define-private (is-sponsor (deal-id uint) (sender principal))
  (match (map-get? deals { deal-id: deal-id })
    deal (is-eq (get sponsor deal) sender)
    false
  )
)

(define-private (is-athlete (deal-id uint) (sender principal))
  (match (map-get? deals { deal-id: deal-id })
    deal (is-eq (get athlete deal) sender)
    false
  )
)

(define-private (get-deal-balance-internal (deal-id uint))
  (default-to u0
    (get balance (map-get? deal-balances { deal-id: deal-id }))
  )
)

(define-private (update-deal-balance (deal-id uint) (new-balance uint))
  (map-set deal-balances
    { deal-id: deal-id }
    { balance: new-balance }
  )
)

(define-private (add-to-pending-payment (deal-id uint) (athlete principal) (amount uint))
  (let
    (
      (current-pending (default-to u0
        (get amount (map-get? athlete-pending-payments { deal-id: deal-id, athlete: athlete }))
      ))
    )
    (map-set athlete-pending-payments
      { deal-id: deal-id, athlete: athlete }
      { amount: (+ current-pending amount) }
    )
  )
)

(define-private (clear-pending-payment (deal-id uint) (athlete principal))
  (map-set athlete-pending-payments
    { deal-id: deal-id, athlete: athlete }
    { amount: u0 }
  )
)

(define-private (increment-sponsor-deal-count (sponsor principal) (deal-id uint))
  (let
    (
      (current-count (default-to u0
        (get count (map-get? sponsor-deal-count { sponsor: sponsor }))
      ))
    )
    (map-set sponsor-deal-count { sponsor: sponsor } { count: (+ current-count u1) })
    (map-set sponsor-deals { sponsor: sponsor, index: current-count } { deal-id: deal-id })
  )
)

(define-private (increment-athlete-deal-count (athlete principal) (deal-id uint))
  (let
    (
      (current-count (default-to u0
        (get count (map-get? athlete-deal-count { athlete: athlete }))
      ))
    )
    (map-set athlete-deal-count { athlete: athlete } { count: (+ current-count u1) })
    (map-set athlete-deals { athlete: athlete, index: current-count } { deal-id: deal-id })
  )
)

;; Public Functions

;; Create a new sponsorship deal
(define-public (create-deal (athlete principal) (total-amount uint) (duration uint))
  (let
    (
      (deal-id (increment-deal-nonce))
      (start-block stacks-block-height)
      (end-block (+ stacks-block-height duration))
    )
    (asserts! (> total-amount u0) err-invalid-amount)
    (asserts! (> duration u0) err-invalid-duration)
    (asserts! (not (is-eq tx-sender athlete)) err-unauthorized)
    
    (map-set deals
      { deal-id: deal-id }
      {
        sponsor: tx-sender,
        athlete: athlete,
        total-amount: total-amount,
        deposited-amount: u0,
        paid-amount: u0,
        start-block: start-block,
        end-block: end-block,
        active: true,
        milestone-count: u0
      }
    )
    
    (map-set deal-balances
      { deal-id: deal-id }
      { balance: u0 }
    )
    
    (increment-sponsor-deal-count tx-sender deal-id)
    (increment-athlete-deal-count athlete deal-id)
    
    (print {
      event: "deal-created",
      deal-id: deal-id,
      sponsor: tx-sender,
      athlete: athlete,
      total-amount: total-amount,
      end-block: end-block
    })
    
    (ok deal-id)
  )
)

;; Add a milestone to an existing deal
(define-public (add-milestone (deal-id uint) (description (string-ascii 256)) (amount uint))
  (let
    (
      (deal (unwrap! (map-get? deals { deal-id: deal-id }) err-not-found))
      (current-milestone-count (get milestone-count deal))
    )
    (asserts! (is-sponsor deal-id tx-sender) err-unauthorized)
    (asserts! (get active deal) err-deal-inactive)
    (asserts! (> amount u0) err-invalid-amount)
    
    (map-set milestones
      { deal-id: deal-id, milestone-id: current-milestone-count }
      {
        description: description,
        amount: amount,
        verified: false,
        verified-at-block: u0,
        claimed: false
      }
    )
    
    (map-set deals
      { deal-id: deal-id }
      (merge deal { milestone-count: (+ current-milestone-count u1) })
    )
    
    (print {
      event: "milestone-added",
      deal-id: deal-id,
      milestone-id: current-milestone-count,
      description: description,
      amount: amount
    })
    
    (ok current-milestone-count)
  )
)

;; Deposit funds into a deal
(define-public (deposit-funds (deal-id uint) (amount uint))
  (let
    (
      (deal (unwrap! (map-get? deals { deal-id: deal-id }) err-not-found))
      (current-balance (get-deal-balance-internal deal-id))
    )
    (asserts! (is-sponsor deal-id tx-sender) err-unauthorized)
    (asserts! (get active deal) err-deal-inactive)
    (asserts! (> amount u0) err-invalid-amount)
    
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    (map-set deals
      { deal-id: deal-id }
      (merge deal { deposited-amount: (+ (get deposited-amount deal) amount) })
    )
    
    (update-deal-balance deal-id (+ current-balance amount))
    
    (print {
      event: "funds-deposited",
      deal-id: deal-id,
      amount: amount,
      new-balance: (+ current-balance amount)
    })
    
    (ok true)
  )
)

;; Verify a milestone completion
(define-public (verify-milestone (deal-id uint) (milestone-id uint))
  (let
    (
      (deal (unwrap! (map-get? deals { deal-id: deal-id }) err-not-found))
      (milestone (unwrap! (map-get? milestones { deal-id: deal-id, milestone-id: milestone-id }) err-invalid-milestone))
      (current-balance (get-deal-balance-internal deal-id))
      (milestone-amount (get amount milestone))
    )
    (asserts! (is-sponsor deal-id tx-sender) err-unauthorized)
    (asserts! (get active deal) err-deal-inactive)
    (asserts! (not (get verified milestone)) err-already-verified)
    (asserts! (>= current-balance milestone-amount) err-insufficient-funds)
    
    (map-set milestones
      { deal-id: deal-id, milestone-id: milestone-id }
      (merge milestone {
        verified: true,
        verified-at-block: stacks-block-height
      })
    )
    
    (add-to-pending-payment deal-id (get athlete deal) milestone-amount)
    
    (print {
      event: "milestone-verified",
      deal-id: deal-id,
      milestone-id: milestone-id,
      amount: milestone-amount,
      athlete: (get athlete deal)
    })
    
    (ok true)
  )
)

;; Claim payment for verified milestones
(define-public (claim-payment (deal-id uint))
  (let
    (
      (deal (unwrap! (map-get? deals { deal-id: deal-id }) err-not-found))
      (pending-amount (default-to u0
        (get amount (map-get? athlete-pending-payments { deal-id: deal-id, athlete: tx-sender }))
      ))
      (current-balance (get-deal-balance-internal deal-id))
    )
    (asserts! (is-athlete deal-id tx-sender) err-unauthorized)
    (asserts! (> pending-amount u0) err-no-payment-due)
    (asserts! (>= current-balance pending-amount) err-insufficient-funds)
    
    (try! (as-contract (stx-transfer? pending-amount tx-sender (get athlete deal))))
    
    (map-set deals
      { deal-id: deal-id }
      (merge deal { paid-amount: (+ (get paid-amount deal) pending-amount) })
    )
    
    (update-deal-balance deal-id (- current-balance pending-amount))
    (clear-pending-payment deal-id tx-sender)
    
    (print {
      event: "payment-claimed",
      deal-id: deal-id,
      athlete: tx-sender,
      amount: pending-amount
    })
    
    (ok pending-amount)
  )
)

;; Deactivate a deal
(define-public (deactivate-deal (deal-id uint))
  (let
    (
      (deal (unwrap! (map-get? deals { deal-id: deal-id }) err-not-found))
    )
    (asserts! (is-sponsor deal-id tx-sender) err-unauthorized)
    (asserts! (get active deal) err-deal-inactive)
    
    (map-set deals
      { deal-id: deal-id }
      (merge deal { active: false })
    )
    
    (print {
      event: "deal-deactivated",
      deal-id: deal-id
    })
    
    (ok true)
  )
)

;; Read-only Functions

;; Get deal information
(define-read-only (get-deal (deal-id uint))
  (ok (unwrap! (map-get? deals { deal-id: deal-id }) err-not-found))
)

;; Get milestone information
(define-read-only (get-milestone (deal-id uint) (milestone-id uint))
  (ok (unwrap! (map-get? milestones { deal-id: deal-id, milestone-id: milestone-id }) err-invalid-milestone))
)

;; Get deal balance
(define-read-only (get-deal-balance (deal-id uint))
  (ok (get-deal-balance-internal deal-id))
)

;; Get pending payment for athlete
(define-read-only (get-pending-payment (deal-id uint) (athlete principal))
  (ok (default-to u0
    (get amount (map-get? athlete-pending-payments { deal-id: deal-id, athlete: athlete }))
  ))
)

;; Get total amount paid out for a deal
(define-read-only (get-total-paid (deal-id uint))
  (match (map-get? deals { deal-id: deal-id })
    deal (ok (get paid-amount deal))
    err-not-found
  )
)

;; Get sponsor deal count
(define-read-only (get-sponsor-deal-count (sponsor principal))
  (ok (default-to u0
    (get count (map-get? sponsor-deal-count { sponsor: sponsor }))
  ))
)

;; Get athlete deal count
(define-read-only (get-athlete-deal-count (athlete principal))
  (ok (default-to u0
    (get count (map-get? athlete-deal-count { athlete: athlete }))
  ))
)

;; Get sponsor deal by index
(define-read-only (get-sponsor-deal-by-index (sponsor principal) (index uint))
  (ok (unwrap! (map-get? sponsor-deals { sponsor: sponsor, index: index }) err-not-found))
)

;; Get athlete deal by index
(define-read-only (get-athlete-deal-by-index (athlete principal) (index uint))
  (ok (unwrap! (map-get? athlete-deals { athlete: athlete, index: index }) err-not-found))
)

;; Check if deal is active
(define-read-only (is-deal-active (deal-id uint))
  (match (map-get? deals { deal-id: deal-id })
    deal (ok (get active deal))
    err-not-found
  )
)

;; Get current deal nonce
(define-read-only (get-current-deal-nonce)
  (ok (var-get deal-nonce))
)

;; Get deal milestone count
(define-read-only (get-deal-milestone-count (deal-id uint))
  (match (map-get? deals { deal-id: deal-id })
    deal (ok (get milestone-count deal))
    err-not-found
  )
)

;; title: sponsorship-manager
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

