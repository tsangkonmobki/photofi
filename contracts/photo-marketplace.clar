;; PhotoFi - Decentralized Photography Marketplace
;; A smart contract for managing photo ownership, licensing, and marketplace transactions

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-price (err u104))
(define-constant err-insufficient-funds (err u105))
(define-constant err-invalid-license (err u106))
(define-constant err-license-expired (err u107))
(define-constant err-license-exists (err u108))
(define-constant err-transfer-failed (err u109))
(define-constant err-invalid-parameters (err u110))
(define-constant err-exclusive-exists (err u111))
(define-constant err-withdrawal-failed (err u112))

;; License types
(define-constant license-personal u1)
(define-constant license-commercial u2)
(define-constant license-exclusive u3)

;; Data Variables
(define-data-var photo-id-nonce uint u0)
(define-data-var license-id-nonce uint u0)
(define-data-var total-photos-registered uint u0)
(define-data-var total-licenses-issued uint u0)
(define-data-var total-revenue uint u0)
(define-data-var platform-fee-percentage uint u5) ;; 5% platform fee

;; Data Maps

;; Photo metadata and ownership
(define-map photos
  { photo-id: uint }
  {
    owner: principal,
    title: (string-ascii 100),
    description: (string-utf8 500),
    ipfs-hash: (string-ascii 64),
    width: uint,
    height: uint,
    capture-date: uint,
    registration-date: uint,
    is-active: bool,
    personal-price: uint,
    commercial-price: uint,
    exclusive-price: uint,
    total-licenses-sold: uint,
    has-exclusive-license: bool
  }
)

;; License records
(define-map licenses
  { license-id: uint }
  {
    photo-id: uint,
    licensee: principal,
    license-type: uint,
    purchase-date: uint,
    expiration-date: (optional uint),
    price-paid: uint,
    is-active: bool,
    is-transferable: bool
  }
)

;; User license ownership tracking
(define-map user-licenses
  { user: principal, photo-id: uint, license-type: uint }
  { license-id: uint, is-active: bool }
)

;; Photographer earnings
(define-map photographer-balances
  { photographer: principal }
  { balance: uint, total-earned: uint, photos-count: uint }
)

;; Photo ownership by photographer
(define-map photographer-photos
  { photographer: principal, index: uint }
  { photo-id: uint }
)

;; License count per photo
(define-map photo-license-counts
  { photo-id: uint, license-type: uint }
  { count: uint }
)

;; Read-only functions

(define-read-only (get-photo (photo-id uint))
  (map-get? photos { photo-id: photo-id })
)

(define-read-only (get-license (license-id uint))
  (map-get? licenses { license-id: license-id })
)

(define-read-only (get-user-license (user principal) (photo-id uint) (license-type uint))
  (map-get? user-licenses { user: user, photo-id: photo-id, license-type: license-type })
)

(define-read-only (get-photographer-balance (photographer principal))
  (default-to 
    { balance: u0, total-earned: u0, photos-count: u0 }
    (map-get? photographer-balances { photographer: photographer })
  )
)

(define-read-only (get-platform-stats)
  (ok {
    total-photos: (var-get total-photos-registered),
    total-licenses: (var-get total-licenses-issued),
    total-revenue: (var-get total-revenue),
    platform-fee: (var-get platform-fee-percentage)
  })
)

(define-read-only (get-photo-license-count (photo-id uint) (license-type uint))
  (default-to 
    { count: u0 }
    (map-get? photo-license-counts { photo-id: photo-id, license-type: license-type })
  )
)

(define-read-only (verify-license (user principal) (photo-id uint) (license-type uint))
  (let
    (
      (user-license-data (map-get? user-licenses { user: user, photo-id: photo-id, license-type: license-type }))
    )
    (match user-license-data
      license-info
        (let
          (
            (license-data (map-get? licenses { license-id: (get license-id license-info) }))
          )
          (match license-data
            lic
              (if (get is-active lic)
                (match (get expiration-date lic)
                  exp-date (ok (< stacks-block-height exp-date))
                  (ok true)
                )
                (ok false)
              )
            (ok false)
          )
        )
      (ok false)
    )
  )
)

(define-read-only (get-next-photo-id)
  (ok (var-get photo-id-nonce))
)

(define-read-only (get-next-license-id)
  (ok (var-get license-id-nonce))
)

;; Private functions

(define-private (calculate-platform-fee (amount uint))
  (/ (* amount (var-get platform-fee-percentage)) u100)
)

(define-private (calculate-photographer-earnings (amount uint))
  (- amount (calculate-platform-fee amount))
)

(define-private (increment-photo-id)
  (let ((current-id (var-get photo-id-nonce)))
    (var-set photo-id-nonce (+ current-id u1))
    current-id
  )
)

(define-private (increment-license-id)
  (let ((current-id (var-get license-id-nonce)))
    (var-set license-id-nonce (+ current-id u1))
    current-id
  )
)

;; Public functions

(define-public (register-photo 
    (title (string-ascii 100))
    (description (string-utf8 500))
    (ipfs-hash (string-ascii 64))
    (width uint)
    (height uint)
    (capture-date uint)
    (personal-price uint)
    (commercial-price uint)
    (exclusive-price uint)
  )
  (let
    (
      (new-photo-id (increment-photo-id))
      (photographer tx-sender)
      (current-balance (get-photographer-balance photographer))
    )
    (asserts! (> width u0) err-invalid-parameters)
    (asserts! (> height u0) err-invalid-parameters)
    (asserts! (>= personal-price u0) err-invalid-price)
    (asserts! (>= commercial-price personal-price) err-invalid-price)
    (asserts! (>= exclusive-price commercial-price) err-invalid-price)
    
    (map-set photos
      { photo-id: new-photo-id }
      {
        owner: photographer,
        title: title,
        description: description,
        ipfs-hash: ipfs-hash,
        width: width,
        height: height,
        capture-date: capture-date,
        registration-date: stacks-block-height,
        is-active: true,
        personal-price: personal-price,
        commercial-price: commercial-price,
        exclusive-price: exclusive-price,
        total-licenses-sold: u0,
        has-exclusive-license: false
      }
    )
    
    (map-set photographer-balances
      { photographer: photographer }
      {
        balance: (get balance current-balance),
        total-earned: (get total-earned current-balance),
        photos-count: (+ (get photos-count current-balance) u1)
      }
    )
    
    (map-set photographer-photos
      { photographer: photographer, index: (get photos-count current-balance) }
      { photo-id: new-photo-id }
    )
    
    (var-set total-photos-registered (+ (var-get total-photos-registered) u1))
    (ok new-photo-id)
  )
)

(define-public (update-photo-prices
    (photo-id uint)
    (personal-price uint)
    (commercial-price uint)
    (exclusive-price uint)
  )
  (let
    (
      (photo-data (unwrap! (map-get? photos { photo-id: photo-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get owner photo-data)) err-unauthorized)
    (asserts! (>= commercial-price personal-price) err-invalid-price)
    (asserts! (>= exclusive-price commercial-price) err-invalid-price)
    
    (map-set photos
      { photo-id: photo-id }
      (merge photo-data {
        personal-price: personal-price,
        commercial-price: commercial-price,
        exclusive-price: exclusive-price
      })
    )
    (ok true)
  )
)

(define-public (purchase-license (photo-id uint) (license-type uint) (duration (optional uint)))
  (let
    (
      (photo-data (unwrap! (map-get? photos { photo-id: photo-id }) err-not-found))
      (buyer tx-sender)
      (price (if (is-eq license-type license-personal)
                (get personal-price photo-data)
                (if (is-eq license-type license-commercial)
                  (get commercial-price photo-data)
                  (get exclusive-price photo-data)
                )
              ))
      (photographer (get owner photo-data))
      (photographer-earnings (calculate-photographer-earnings price))
      (platform-fee (calculate-platform-fee price))
      (new-license-id (increment-license-id))
      (existing-license (get-user-license buyer photo-id license-type))
      (expiration (match duration
                    dur (some (+ stacks-block-height dur))
                    none
                  ))
    )
    (asserts! (get is-active photo-data) err-not-found)
    (asserts! (or (is-eq license-type license-personal)
                  (is-eq license-type license-commercial)
                  (is-eq license-type license-exclusive)) err-invalid-license)
    (asserts! (> price u0) err-invalid-price)
    
    ;; Check if exclusive license already exists
    (asserts! (not (and (is-eq license-type license-exclusive) 
                       (get has-exclusive-license photo-data))) err-exclusive-exists)
    
    ;; Check if user already has this license
    (asserts! (is-none existing-license) err-license-exists)
    
    ;; Transfer payment from buyer
    (unwrap! (stx-transfer? price buyer (as-contract tx-sender)) err-transfer-failed)
    
    ;; Create license record
    (map-set licenses
      { license-id: new-license-id }
      {
        photo-id: photo-id,
        licensee: buyer,
        license-type: license-type,
        purchase-date: stacks-block-height,
        expiration-date: expiration,
        price-paid: price,
        is-active: true,
        is-transferable: (not (is-eq license-type license-exclusive))
      }
    )
    
    ;; Track user license
    (map-set user-licenses
      { user: buyer, photo-id: photo-id, license-type: license-type }
      { license-id: new-license-id, is-active: true }
    )
    
    ;; Update photo license count
    (let
      (
        (current-count (get count (get-photo-license-count photo-id license-type)))
      )
      (map-set photo-license-counts
        { photo-id: photo-id, license-type: license-type }
        { count: (+ current-count u1) }
      )
    )
    
    ;; Update photographer balance
    (let
      (
        (current-balance (get-photographer-balance photographer))
      )
      (map-set photographer-balances
        { photographer: photographer }
        {
          balance: (+ (get balance current-balance) photographer-earnings),
          total-earned: (+ (get total-earned current-balance) photographer-earnings),
          photos-count: (get photos-count current-balance)
        }
      )
    )
    
    ;; Update photo data
    (map-set photos
      { photo-id: photo-id }
      (merge photo-data {
        total-licenses-sold: (+ (get total-licenses-sold photo-data) u1),
        has-exclusive-license: (if (is-eq license-type license-exclusive) true (get has-exclusive-license photo-data))
      })
    )
    
    ;; Update platform stats
    (var-set total-licenses-issued (+ (var-get total-licenses-issued) u1))
    (var-set total-revenue (+ (var-get total-revenue) price))
    
    (ok new-license-id)
  )
)

(define-public (revoke-license (license-id uint))
  (let
    (
      (license-data (unwrap! (map-get? licenses { license-id: license-id }) err-not-found))
      (photo-data (unwrap! (map-get? photos { photo-id: (get photo-id license-data) }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get owner photo-data)) err-unauthorized)
    
    (map-set licenses
      { license-id: license-id }
      (merge license-data { is-active: false })
    )
    
    (map-set user-licenses
      { user: (get licensee license-data), photo-id: (get photo-id license-data), license-type: (get license-type license-data) }
      { license-id: license-id, is-active: false }
    )
    
    (ok true)
  )
)

(define-public (transfer-license (license-id uint) (new-owner principal))
  (let
    (
      (license-data (unwrap! (map-get? licenses { license-id: license-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get licensee license-data)) err-unauthorized)
    (asserts! (get is-transferable license-data) err-unauthorized)
    (asserts! (get is-active license-data) err-invalid-license)
    
    ;; Deactivate old user license
    (map-set user-licenses
      { user: tx-sender, photo-id: (get photo-id license-data), license-type: (get license-type license-data) }
      { license-id: license-id, is-active: false }
    )
    
    ;; Update license with new owner
    (map-set licenses
      { license-id: license-id }
      (merge license-data { licensee: new-owner })
    )
    
    ;; Create new user license entry
    (map-set user-licenses
      { user: new-owner, photo-id: (get photo-id license-data), license-type: (get license-type license-data) }
      { license-id: license-id, is-active: true }
    )
    
    (ok true)
  )
)

(define-public (withdraw-earnings)
  (let
    (
      (photographer tx-sender)
      (balance-data (get-photographer-balance photographer))
      (withdrawal-amount (get balance balance-data))
    )
    (asserts! (> withdrawal-amount u0) err-insufficient-funds)
    
    ;; Transfer earnings from contract to photographer
    (unwrap! (as-contract (stx-transfer? withdrawal-amount tx-sender photographer)) err-withdrawal-failed)
    
    ;; Update photographer balance
    (map-set photographer-balances
      { photographer: photographer }
      {
        balance: u0,
        total-earned: (get total-earned balance-data),
        photos-count: (get photos-count balance-data)
      }
    )
    
    (ok withdrawal-amount)
  )
)

(define-public (deactivate-photo (photo-id uint))
  (let
    (
      (photo-data (unwrap! (map-get? photos { photo-id: photo-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get owner photo-data)) err-unauthorized)
    
    (map-set photos
      { photo-id: photo-id }
      (merge photo-data { is-active: false })
    )
    
    (ok true)
  )
)

(define-public (reactivate-photo (photo-id uint))
  (let
    (
      (photo-data (unwrap! (map-get? photos { photo-id: photo-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get owner photo-data)) err-unauthorized)
    
    (map-set photos
      { photo-id: photo-id }
      (merge photo-data { is-active: true })
    )
    
    (ok true)
  )
)

(define-public (update-platform-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-fee u20) err-invalid-parameters) ;; Max 20% fee
    (var-set platform-fee-percentage new-fee)
    (ok true)
  )
)

;; title: photo-marketplace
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

