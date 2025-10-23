(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-verified (err u103))

(define-map consumption-records
  { client-id: uint, period: uint }
  {
    store-location: (string-ascii 100),
    kwh-usage: uint,
    cost: uint,
    baseline-usage: uint,
    consultant: principal
  }
)

(define-map optimization-recommendations
  { client-id: uint, recommendation-id: uint }
  {
    category: (string-ascii 50),
    description: (string-utf8 256),
    estimated-savings: uint,
    status: (string-ascii 20),
    consultant: principal
  }
)

(define-map savings-verifications
  { client-id: uint, verification-id: uint }
  {
    period: uint,
    actual-savings: uint,
    verified-by: principal,
    verified-at: uint
  }
)

(define-data-var client-nonce uint u0)
(define-data-var recommendation-nonce uint u0)
(define-data-var verification-nonce uint u0)

(define-read-only (get-consumption-record (client-id uint) (period uint))
  (map-get? consumption-records { client-id: client-id, period: period })
)

(define-read-only (get-recommendation (client-id uint) (recommendation-id uint))
  (map-get? optimization-recommendations { client-id: client-id, recommendation-id: recommendation-id })
)

(define-read-only (get-verification (client-id uint) (verification-id uint))
  (map-get? savings-verifications { client-id: client-id, verification-id: verification-id })
)

(define-public (record-consumption (client-id uint) (period uint) (store-location (string-ascii 100)) (kwh-usage uint) (cost uint) (baseline-usage uint))
  (begin
    (map-set consumption-records
      { client-id: client-id, period: period }
      {
        store-location: store-location,
        kwh-usage: kwh-usage,
        cost: cost,
        baseline-usage: baseline-usage,
        consultant: tx-sender
      }
    )
    (ok true)
  )
)

(define-public (create-recommendation (client-id uint) (category (string-ascii 50)) (description (string-utf8 256)) (estimated-savings uint))
  (let
    (
      (new-id (+ (var-get recommendation-nonce) u1))
    )
    (map-set optimization-recommendations
      { client-id: client-id, recommendation-id: new-id }
      {
        category: category,
        description: description,
        estimated-savings: estimated-savings,
        status: "pending",
        consultant: tx-sender
      }
    )
    (var-set recommendation-nonce new-id)
    (ok new-id)
  )
)

(define-public (update-recommendation-status (client-id uint) (recommendation-id uint) (new-status (string-ascii 20)))
  (let
    (
      (recommendation (unwrap! (map-get? optimization-recommendations { client-id: client-id, recommendation-id: recommendation-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get consultant recommendation)) err-unauthorized)
    (map-set optimization-recommendations
      { client-id: client-id, recommendation-id: recommendation-id }
      (merge recommendation { status: new-status })
    )
    (ok true)
  )
)

(define-public (verify-savings (client-id uint) (period uint) (actual-savings uint))
  (let
    (
      (new-id (+ (var-get verification-nonce) u1))
    )
    (map-set savings-verifications
      { client-id: client-id, verification-id: new-id }
      {
        period: period,
        actual-savings: actual-savings,
        verified-by: tx-sender,
        verified-at: stacks-block-height
      }
    )
    (var-set verification-nonce new-id)
    (ok new-id)
  )
)

