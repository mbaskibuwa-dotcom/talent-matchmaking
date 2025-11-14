;; Decentralized Talent Matchmaking Platform
;; A trustless marketplace for freelancers and clients

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-not-authorized (err u100))
(define-constant err-already-registered (err u101))
(define-constant err-not-registered (err u102))
(define-constant err-invalid-rating (err u103))
(define-constant err-job-not-found (err u104))
(define-constant err-invalid-status (err u105))
(define-constant err-insufficient-payment (err u106))
(define-constant err-not-job-owner (err u107))
(define-constant err-skill-not-found (err u108))
(define-constant err-work-not-found (err u109))
(define-constant err-invalid-amount (err u110))
(define-constant err-already-hired (err u111))
(define-constant err-not-available (err u112))

;; Data Variables
(define-data-var next-freelancer-id uint u1)
(define-data-var next-job-id uint u1)
(define-data-var next-work-id uint u1)
(define-data-var next-skill-id uint u1)
(define-data-var platform-fee-percentage uint u5) ;; 5% platform fee

;; Data Maps

;; Freelancer profile storage
(define-map freelancers
  principal
  {
    freelancer-id: uint,
    name: (string-ascii 100),
    bio: (string-utf8 500),
    hourly-rate: uint,
    total-earned: uint,
    completed-jobs: uint,
    average-rating: uint,
    total-ratings: uint,
    is-available: bool,
    registration-block: uint
  }
)

;; Job postings
(define-map jobs
  uint
  {
    client: principal,
    title: (string-utf8 200),
    description: (string-utf8 1000),
    budget: uint,
    deadline-days: uint,
    required-skill: (string-ascii 50),
    status: (string-ascii 20),
    hired-freelancer: (optional principal),
    created-block: uint,
    escrow-amount: uint
  }
)

;; Work history records
(define-map work-records
  uint
  {
    job-id: uint,
    freelancer: principal,
    client: principal,
    rating: uint,
    review: (string-utf8 500),
    payment-amount: uint,
    completion-block: uint,
    verified: bool
  }
)

;; Skills registry
(define-map skills
  { freelancer: principal, skill-name: (string-ascii 50) }
  {
    skill-id: uint,
    endorsement-count: uint,
    years-experience: uint,
    verified: bool
  }
)

;; Job to work record mapping
(define-map job-work-record
  uint
  uint
)

;; Freelancer earnings tracking
(define-map freelancer-earnings
  { freelancer: principal, month: uint }
  uint
)

;; Client spending tracking
(define-map client-spending
  { client: principal, month: uint }
  uint
)

;; Read-only functions

(define-read-only (get-freelancer-profile (freelancer principal))
  (ok (map-get? freelancers freelancer))
)

(define-read-only (get-job-details (job-id uint))
  (ok (map-get? jobs job-id))
)

(define-read-only (get-work-record (work-id uint))
  (ok (map-get? work-records work-id))
)

(define-read-only (get-freelancer-skill (freelancer principal) (skill-name (string-ascii 50)))
  (ok (map-get? skills { freelancer: freelancer, skill-name: skill-name }))
)

(define-read-only (get-platform-fee)
  (ok (var-get platform-fee-percentage))
)

(define-read-only (calculate-platform-fee (amount uint))
  (ok (/ (* amount (var-get platform-fee-percentage)) u100))
)

(define-read-only (get-next-job-id)
  (ok (var-get next-job-id))
)

(define-read-only (get-next-work-id)
  (ok (var-get next-work-id))
)

(define-read-only (is-freelancer-registered (freelancer principal))
  (ok (is-some (map-get? freelancers freelancer)))
)

(define-read-only (get-freelancer-monthly-earnings (freelancer principal) (month uint))
  (ok (default-to u0 (map-get? freelancer-earnings { freelancer: freelancer, month: month })))
)

(define-read-only (get-client-monthly-spending (client principal) (month uint))
  (ok (default-to u0 (map-get? client-spending { client: client, month: month })))
)

;; Public functions

;; Register as a freelancer
(define-public (register-freelancer (name (string-ascii 100)) (bio (string-utf8 500)) (hourly-rate uint))
  (let
    (
      (caller tx-sender)
      (freelancer-id (var-get next-freelancer-id))
    )
    (asserts! (is-none (map-get? freelancers caller)) err-already-registered)
    (asserts! (> hourly-rate u0) err-invalid-amount)
    
    (map-set freelancers
      caller
      {
        freelancer-id: freelancer-id,
        name: name,
        bio: bio,
        hourly-rate: hourly-rate,
        total-earned: u0,
        completed-jobs: u0,
        average-rating: u0,
        total-ratings: u0,
        is-available: true,
        registration-block: stacks-block-height
      }
    )
    
    (var-set next-freelancer-id (+ freelancer-id u1))
    (ok freelancer-id)
  )
)

;; Update freelancer profile
(define-public (update-freelancer-profile (bio (string-utf8 500)) (hourly-rate uint) (is-available bool))
  (let
    (
      (caller tx-sender)
      (profile (unwrap! (map-get? freelancers caller) err-not-registered))
    )
    (asserts! (> hourly-rate u0) err-invalid-amount)
    
    (map-set freelancers
      caller
      (merge profile {
        bio: bio,
        hourly-rate: hourly-rate,
        is-available: is-available
      })
    )
    (ok true)
  )
)

;; Add a skill to freelancer profile
(define-public (add-skill (skill-name (string-ascii 50)) (years-experience uint))
  (let
    (
      (caller tx-sender)
      (skill-id (var-get next-skill-id))
    )
    (asserts! (is-some (map-get? freelancers caller)) err-not-registered)
    
    (map-set skills
      { freelancer: caller, skill-name: skill-name }
      {
        skill-id: skill-id,
        endorsement-count: u0,
        years-experience: years-experience,
        verified: false
      }
    )
    
    (var-set next-skill-id (+ skill-id u1))
    (ok skill-id)
  )
)

;; Endorse a freelancer's skill
(define-public (endorse-skill (freelancer principal) (skill-name (string-ascii 50)))
  (let
    (
      (caller tx-sender)
      (skill-data (unwrap! (map-get? skills { freelancer: freelancer, skill-name: skill-name }) err-skill-not-found))
    )
    (asserts! (is-some (map-get? freelancers freelancer)) err-not-registered)
    (asserts! (not (is-eq caller freelancer)) err-not-authorized)
    
    (map-set skills
      { freelancer: freelancer, skill-name: skill-name }
      (merge skill-data {
        endorsement-count: (+ (get endorsement-count skill-data) u1)
      })
    )
    (ok true)
  )
)

;; Post a job
(define-public (post-job (title (string-utf8 200)) (description (string-utf8 1000)) (budget uint) (deadline-days uint) (required-skill (string-ascii 50)))
  (let
    (
      (caller tx-sender)
      (job-id (var-get next-job-id))
    )
    (asserts! (> budget u0) err-invalid-amount)
    (asserts! (> deadline-days u0) err-invalid-amount)
    
    (map-set jobs
      job-id
      {
        client: caller,
        title: title,
        description: description,
        budget: budget,
        deadline-days: deadline-days,
        required-skill: required-skill,
        status: "open",
        hired-freelancer: none,
        created-block: stacks-block-height,
        escrow-amount: u0
      }
    )
    
    (var-set next-job-id (+ job-id u1))
    (ok job-id)
  )
)

;; Hire a freelancer for a job
(define-public (hire-freelancer (job-id uint) (freelancer principal))
  (let
    (
      (caller tx-sender)
      (job (unwrap! (map-get? jobs job-id) err-job-not-found))
      (freelancer-profile (unwrap! (map-get? freelancers freelancer) err-not-registered))
      (escrow-amount (get budget job))
    )
    (asserts! (is-eq caller (get client job)) err-not-job-owner)
    (asserts! (is-eq (get status job) "open") err-invalid-status)
    (asserts! (get is-available freelancer-profile) err-not-available)
    (asserts! (is-none (get hired-freelancer job)) err-already-hired)
    
    ;; Transfer funds to contract as escrow
    (try! (stx-transfer? escrow-amount caller (as-contract tx-sender)))
    
    (map-set jobs
      job-id
      (merge job {
        status: "in-progress",
        hired-freelancer: (some freelancer),
        escrow-amount: escrow-amount
      })
    )
    
    (ok true)
  )
)

;; Complete work and submit for review
(define-public (submit-work (job-id uint))
  (let
    (
      (caller tx-sender)
      (job (unwrap! (map-get? jobs job-id) err-job-not-found))
    )
    (asserts! (is-eq (some caller) (get hired-freelancer job)) err-not-authorized)
    (asserts! (is-eq (get status job) "in-progress") err-invalid-status)
    
    (map-set jobs
      job-id
      (merge job {
        status: "submitted"
      })
    )
    (ok true)
  )
)

;; Client approves work and releases payment
(define-public (complete-work (job-id uint) (rating uint) (review (string-utf8 500)))
  (let
    (
      (caller tx-sender)
      (job (unwrap! (map-get? jobs job-id) err-job-not-found))
      (freelancer (unwrap! (get hired-freelancer job) err-not-registered))
      (freelancer-profile (unwrap! (map-get? freelancers freelancer) err-not-registered))
      (work-id (var-get next-work-id))
      (payment-amount (get escrow-amount job))
      (platform-fee (/ (* payment-amount (var-get platform-fee-percentage)) u100))
      (freelancer-payment (- payment-amount platform-fee))
      (current-month (/ stacks-block-height u4320)) ;; Approximate month based on blocks
    )
    (asserts! (is-eq caller (get client job)) err-not-job-owner)
    (asserts! (is-eq (get status job) "submitted") err-invalid-status)
    (asserts! (and (>= rating u1) (<= rating u5)) err-invalid-rating)
    
    ;; Release payment to freelancer
    (try! (as-contract (stx-transfer? freelancer-payment tx-sender freelancer)))
    
    ;; Platform fee to contract owner
    (try! (as-contract (stx-transfer? platform-fee tx-sender contract-owner)))
    
    ;; Create work record
    (map-set work-records
      work-id
      {
        job-id: job-id,
        freelancer: freelancer,
        client: caller,
        rating: rating,
        review: review,
        payment-amount: freelancer-payment,
        completion-block: stacks-block-height,
        verified: true
      }
    )
    
    ;; Link job to work record
    (map-set job-work-record job-id work-id)
    
    ;; Update freelancer stats
    (let
      (
        (new-total-earned (+ (get total-earned freelancer-profile) freelancer-payment))
        (new-completed-jobs (+ (get completed-jobs freelancer-profile) u1))
        (new-total-ratings (+ (get total-ratings freelancer-profile) u1))
        (new-rating-sum (+ (* (get average-rating freelancer-profile) (get total-ratings freelancer-profile)) rating))
        (new-average-rating (/ new-rating-sum new-total-ratings))
      )
      (map-set freelancers
        freelancer
        (merge freelancer-profile {
          total-earned: new-total-earned,
          completed-jobs: new-completed-jobs,
          average-rating: new-average-rating,
          total-ratings: new-total-ratings
        })
      )
    )
    
    ;; Track monthly earnings
    (map-set freelancer-earnings
      { freelancer: freelancer, month: current-month }
      (+ (default-to u0 (map-get? freelancer-earnings { freelancer: freelancer, month: current-month })) freelancer-payment)
    )
    
    ;; Track monthly spending
    (map-set client-spending
      { client: caller, month: current-month }
      (+ (default-to u0 (map-get? client-spending { client: caller, month: current-month })) payment-amount)
    )
    
    ;; Update job status
    (map-set jobs
      job-id
      (merge job {
        status: "completed"
      })
    )
    
    (var-set next-work-id (+ work-id u1))
    (ok work-id)
  )
)

;; Cancel job (only if not hired)
(define-public (cancel-job (job-id uint))
  (let
    (
      (caller tx-sender)
      (job (unwrap! (map-get? jobs job-id) err-job-not-found))
    )
    (asserts! (is-eq caller (get client job)) err-not-job-owner)
    (asserts! (is-eq (get status job) "open") err-invalid-status)
    (asserts! (is-none (get hired-freelancer job)) err-already-hired)
    
    (map-set jobs
      job-id
      (merge job {
        status: "cancelled"
      })
    )
    (ok true)
  )
)

;; Dispute a job
(define-public (dispute-job (job-id uint))
  (let
    (
      (caller tx-sender)
      (job (unwrap! (map-get? jobs job-id) err-job-not-found))
      (freelancer (unwrap! (get hired-freelancer job) err-not-registered))
    )
    (asserts! (or (is-eq caller (get client job)) (is-eq caller freelancer)) err-not-authorized)
    (asserts! (is-eq (get status job) "in-progress") err-invalid-status)
    
    (map-set jobs
      job-id
      (merge job {
        status: "disputed"
      })
    )
    (ok true)
  )
)

;; Admin function to update platform fee
(define-public (update-platform-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-not-authorized)
    (asserts! (<= new-fee u20) err-invalid-amount) ;; Max 20% fee
    (var-set platform-fee-percentage new-fee)
    (ok true)
  )
)

;; Admin function to resolve disputes
(define-public (resolve-dispute (job-id uint) (award-to-freelancer bool))
  (let
    (
      (job (unwrap! (map-get? jobs job-id) err-job-not-found))
      (freelancer (unwrap! (get hired-freelancer job) err-not-registered))
      (client (get client job))
      (escrow-amount (get escrow-amount job))
    )
    (asserts! (is-eq tx-sender contract-owner) err-not-authorized)
    (asserts! (is-eq (get status job) "disputed") err-invalid-status)
    
    ;; Award escrow based on decision
    (if award-to-freelancer
      (try! (as-contract (stx-transfer? escrow-amount tx-sender freelancer)))
      (try! (as-contract (stx-transfer? escrow-amount tx-sender client)))
    )
    
    (map-set jobs
      job-id
      (merge job {
        status: "resolved"
      })
    )
    (ok true)
  )
)

;; title: talent-matchmaking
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

