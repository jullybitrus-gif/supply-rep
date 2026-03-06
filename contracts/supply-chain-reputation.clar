;; Supply Chain Reputation Score System
;; A transparent blockchain-based reputation system for manufacturers

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-registered (err u102))
(define-constant err-invalid-rating (err u103))
(define-constant err-already-rated (err u104))
(define-constant err-not-manufacturer (err u105))
(define-constant err-unauthorized (err u106))
(define-constant err-inactive-manufacturer (err u107))
(define-constant err-invalid-input (err u108))

;; Minimum and maximum rating values
(define-constant min-rating u1)
(define-constant max-rating u5)

;; Maximum string lengths
(define-constant max-name-length u100)
(define-constant max-details-length u500)
(define-constant max-comment-length u500)

;; Data Variables
(define-data-var total-manufacturers uint u0)
(define-data-var total-ratings uint u0)

;; Data Maps

;; Store manufacturer profiles
(define-map manufacturers
  principal
  {
    name: (string-ascii 100),
    details: (string-ascii 500),
    registration-block: uint,
    total-ratings: uint,
    sum-of-ratings: uint,
    reputation-score: uint,
    is-active: bool
  }
)

;; Store individual ratings
(define-map ratings
  uint ;; rating-id
  {
    manufacturer: principal,
    rater: principal,
    score: uint,
    comment: (string-ascii 500),
    block-height: uint,
    is-disputed: bool
  }
)

;; Track which users have rated which manufacturers
(define-map user-manufacturer-ratings
  { rater: principal, manufacturer: principal }
  uint ;; rating-id
)

;; Map rating IDs to manufacturers for easy lookup
(define-map manufacturer-rating-ids
  { manufacturer: principal, index: uint }
  uint ;; rating-id
)

;; Private Functions

;; Calculate reputation score (average * 100 for precision)
(define-private (compute-reputation (num-ratings uint) (sum-ratings uint))
  (if (is-eq num-ratings u0)
    u0
    (/ (* sum-ratings u100) num-ratings)
  )
)

;; Validate string length
(define-private (is-valid-string-length (str (string-ascii 500)) (max-len uint))
  (<= (len str) max-len)
)

;; Public Functions

;; Register a new manufacturer
(define-public (register-manufacturer (name (string-ascii 100)) (details (string-ascii 500)))
  (let
    (
      (caller tx-sender)
    )
    ;; Validate inputs
    (asserts! (> (len name) u0) err-invalid-input)
    (asserts! (is-valid-string-length name max-name-length) err-invalid-input)
    (asserts! (is-valid-string-length details max-details-length) err-invalid-input)
    
    ;; Check if already registered
    (asserts! (is-none (map-get? manufacturers caller)) err-already-registered)
    
    ;; Create manufacturer profile
    (map-set manufacturers caller
      {
        name: name,
        details: details,
        registration-block: stacks-block-height,
        total-ratings: u0,
        sum-of-ratings: u0,
        reputation-score: u0,
        is-active: true
      }
    )
    
    ;; Increment total manufacturers
    (var-set total-manufacturers (+ (var-get total-manufacturers) u1))
    
    (ok true)
  )
)

;; Submit a rating for a manufacturer
(define-public (submit-rating (manufacturer principal) (score uint) (comment (string-ascii 500)))
  (let
    (
      (caller tx-sender)
      (rating-id (var-get total-ratings))
      (manufacturer-data (unwrap! (map-get? manufacturers manufacturer) err-not-found))
    )
    ;; Validate inputs
    (asserts! (and (>= score min-rating) (<= score max-rating)) err-invalid-rating)
    (asserts! (is-valid-string-length comment max-comment-length) err-invalid-input)
    
    ;; Check manufacturer is active
    (asserts! (get is-active manufacturer-data) err-inactive-manufacturer)
    
    ;; Check if user already rated this manufacturer
    (asserts! (is-none (map-get? user-manufacturer-ratings { rater: caller, manufacturer: manufacturer })) 
              err-already-rated)
    
    ;; Store the rating
    (map-set ratings rating-id
      {
        manufacturer: manufacturer,
        rater: caller,
        score: score,
        comment: comment,
        block-height: stacks-block-height,
        is-disputed: false
      }
    )
    
    ;; Track user-manufacturer rating
    (map-set user-manufacturer-ratings 
      { rater: caller, manufacturer: manufacturer }
      rating-id
    )
    
    ;; Store rating ID for manufacturer
    (map-set manufacturer-rating-ids
      { manufacturer: manufacturer, index: (get total-ratings manufacturer-data) }
      rating-id
    )
    
    ;; Update manufacturer stats
    (let
      (
        (new-total-ratings (+ (get total-ratings manufacturer-data) u1))
        (new-sum (+ (get sum-of-ratings manufacturer-data) score))
        (new-reputation (compute-reputation new-total-ratings new-sum))
      )
      (map-set manufacturers manufacturer
        (merge manufacturer-data
          {
            total-ratings: new-total-ratings,
            sum-of-ratings: new-sum,
            reputation-score: new-reputation
          }
        )
      )
    )
    
    ;; Increment total ratings counter
    (var-set total-ratings (+ rating-id u1))
    
    (ok rating-id)
  )
)

;; Flag a rating as disputed (only by the manufacturer)
(define-public (flag-rating (rating-id uint))
  (let
    (
      (caller tx-sender)
      (rating-data (unwrap! (map-get? ratings rating-id) err-not-found))
    )
    ;; Only the manufacturer can flag their ratings
    (asserts! (is-eq caller (get manufacturer rating-data)) err-unauthorized)
    
    ;; Update rating dispute status
    (map-set ratings rating-id
      (merge rating-data { is-disputed: true })
    )
    
    (ok true)
  )
)

;; Deactivate a manufacturer account (self-deactivation)
(define-public (deactivate-manufacturer)
  (let
    (
      (caller tx-sender)
      (manufacturer-data (unwrap! (map-get? manufacturers caller) err-not-manufacturer))
    )
    ;; Update manufacturer status
    (map-set manufacturers caller
      (merge manufacturer-data { is-active: false })
    )
    
    (ok true)
  )
)

;; Reactivate a manufacturer account
(define-public (reactivate-manufacturer)
  (let
    (
      (caller tx-sender)
      (manufacturer-data (unwrap! (map-get? manufacturers caller) err-not-manufacturer))
    )
    ;; Update manufacturer status
    (map-set manufacturers caller
      (merge manufacturer-data { is-active: true })
    )
    
    (ok true)
  )
)

;; Read-Only Functions

;; Get manufacturer profile
(define-read-only (get-manufacturer (manufacturer principal))
  (ok (unwrap! (map-get? manufacturers manufacturer) err-not-found))
)

;; Get a specific rating by ID
(define-read-only (get-rating (rating-id uint))
  (ok (unwrap! (map-get? ratings rating-id) err-not-found))
)

;; Get rating ID for a user-manufacturer pair
(define-read-only (get-user-rating-for-manufacturer (rater principal) (manufacturer principal))
  (ok (map-get? user-manufacturer-ratings { rater: rater, manufacturer: manufacturer }))
)

;; Get a manufacturer's rating by index
(define-read-only (get-manufacturer-rating-by-index (manufacturer principal) (index uint))
  (ok (map-get? manufacturer-rating-ids { manufacturer: manufacturer, index: index }))
)

;; Get total number of manufacturers
(define-read-only (get-total-manufacturers)
  (ok (var-get total-manufacturers))
)

;; Get total number of ratings
(define-read-only (get-total-ratings)
  (ok (var-get total-ratings))
)

;; Calculate reputation score for a manufacturer
(define-read-only (calculate-reputation-score (manufacturer principal))
  (let
    (
      (manufacturer-data (unwrap! (map-get? manufacturers manufacturer) err-not-found))
    )
    (ok (compute-reputation 
          (get total-ratings manufacturer-data) 
          (get sum-of-ratings manufacturer-data)))
  )
)

;; Check if a principal is a registered manufacturer
(define-read-only (is-registered-manufacturer (account principal))
  (ok (is-some (map-get? manufacturers account)))
)

;; Check if a manufacturer is active
(define-read-only (is-active-manufacturer (manufacturer principal))
  (match (map-get? manufacturers manufacturer)
    manufacturer-data (ok (get is-active manufacturer-data))
    (ok false)
  )
)

;; Get manufacturer rating count
(define-read-only (get-manufacturer-rating-count (manufacturer principal))
  (match (map-get? manufacturers manufacturer)
    manufacturer-data (ok (get total-ratings manufacturer-data))
    err-not-found
  )
)

;; Get manufacturer reputation summary
(define-read-only (get-reputation-summary (manufacturer principal))
  (let
    (
      (manufacturer-data (unwrap! (map-get? manufacturers manufacturer) err-not-found))
    )
    (ok {
      name: (get name manufacturer-data),
      total-ratings: (get total-ratings manufacturer-data),
      reputation-score: (get reputation-score manufacturer-data),
      is-active: (get is-active manufacturer-data)
    })
  )
)

;; title: supply-chain-reputation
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

