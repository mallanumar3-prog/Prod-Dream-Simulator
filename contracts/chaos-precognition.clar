;; title: chaos-precognition
;; version: 1.0.0
;; summary: Predicts outages before they aspire to happen
;; description: A smart contract for tracking and predicting system outages with severity levels,
;; probability scores, and outcome tracking for continuous improvement of prediction accuracy.

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-probability (err u103))
(define-constant err-invalid-severity (err u104))
(define-constant err-unauthorized (err u105))
(define-constant err-already-resolved (err u106))
(define-constant err-invalid-status (err u107))

;; Severity levels: 1 (low) to 5 (critical)
(define-constant min-severity u1)
(define-constant max-severity u5)

;; Probability range: 0-100
(define-constant min-probability u0)
(define-constant max-probability u100)

;; Prediction statuses
(define-constant status-active u1)
(define-constant status-resolved-correct u2)
(define-constant status-resolved-incorrect u3)
(define-constant status-cancelled u4)

;; Data Variables
(define-data-var prediction-counter uint u0)
(define-data-var total-predictions uint u0)
(define-data-var correct-predictions uint u0)
(define-data-var active-predictions uint u0)

;; Data Maps
(define-map predictions
  { prediction-id: uint }
  {
    description: (string-ascii 256),
    probability: uint,
    severity: uint,
    created-at: uint,
    created-by: principal,
    status: uint,
    resolved-at: (optional uint),
    was-correct: (optional bool)
  }
)

(define-map user-predictions
  { user: principal }
  { prediction-count: uint, accuracy-score: uint }
)

(define-map prediction-history
  { user: principal, index: uint }
  { prediction-id: uint }
)

;; Private Functions
(define-private (is-valid-probability (prob uint))
  (and (>= prob min-probability) (<= prob max-probability))
)

(define-private (is-valid-severity (sev uint))
  (and (>= sev min-severity) (<= sev max-severity))
)

(define-private (calculate-accuracy (correct uint) (total uint))
  (if (is-eq total u0)
    u0
    (/ (* correct u100) total)
  )
)

(define-private (update-user-stats (user principal) (was-correct bool))
  (let
    (
      (current-stats (default-to 
        { prediction-count: u0, accuracy-score: u0 }
        (map-get? user-predictions { user: user })
      ))
      (new-count (+ (get prediction-count current-stats) u1))
      (correct-count (if was-correct u1 u0))
    )
    (map-set user-predictions
      { user: user }
      {
        prediction-count: new-count,
        accuracy-score: (calculate-accuracy correct-count new-count)
      }
    )
  )
)

;; Public Functions
(define-public (register-prediction (description (string-ascii 256)) (probability uint) (severity uint))
  (let
    (
      (prediction-id (+ (var-get prediction-counter) u1))
      (current-block stacks-block-height)
    )
    (asserts! (is-valid-probability probability) err-invalid-probability)
    (asserts! (is-valid-severity severity) err-invalid-severity)
    (asserts! (> (len description) u0) err-not-found)
    
    (map-set predictions
      { prediction-id: prediction-id }
      {
        description: description,
        probability: probability,
        severity: severity,
        created-at: current-block,
        created-by: tx-sender,
        status: status-active,
        resolved-at: none,
        was-correct: none
      }
    )
    
    ;; Update counters
    (var-set prediction-counter prediction-id)
    (var-set total-predictions (+ (var-get total-predictions) u1))
    (var-set active-predictions (+ (var-get active-predictions) u1))
    
    ;; Track prediction for user
    (let
      (
        (user-stats (default-to 
          { prediction-count: u0, accuracy-score: u0 }
          (map-get? user-predictions { user: tx-sender })
        ))
        (user-index (get prediction-count user-stats))
      )
      (map-set prediction-history
        { user: tx-sender, index: user-index }
        { prediction-id: prediction-id }
      )
    )
    
    (ok prediction-id)
  )
)

(define-public (resolve-prediction (prediction-id uint) (was-correct bool))
  (let
    (
      (prediction (unwrap! (map-get? predictions { prediction-id: prediction-id }) err-not-found))
    )
    (asserts! (is-eq (get created-by prediction) tx-sender) err-unauthorized)
    (asserts! (is-eq (get status prediction) status-active) err-already-resolved)
    
    (map-set predictions
      { prediction-id: prediction-id }
      (merge prediction {
        status: (if was-correct status-resolved-correct status-resolved-incorrect),
        resolved-at: (some stacks-block-height),
        was-correct: (some was-correct)
      })
    )
    
    ;; Update global stats
    (var-set active-predictions (- (var-get active-predictions) u1))
    (if was-correct
      (var-set correct-predictions (+ (var-get correct-predictions) u1))
      true
    )
    
    ;; Update user stats
    (update-user-stats tx-sender was-correct)
    
    (ok true)
  )
)

(define-public (cancel-prediction (prediction-id uint))
  (let
    (
      (prediction (unwrap! (map-get? predictions { prediction-id: prediction-id }) err-not-found))
    )
    (asserts! (is-eq (get created-by prediction) tx-sender) err-unauthorized)
    (asserts! (is-eq (get status prediction) status-active) err-invalid-status)
    
    (map-set predictions
      { prediction-id: prediction-id }
      (merge prediction {
        status: status-cancelled,
        resolved-at: (some stacks-block-height)
      })
    )
    
    (var-set active-predictions (- (var-get active-predictions) u1))
    (ok true)
  )
)

;; Read-Only Functions
(define-read-only (get-prediction (prediction-id uint))
  (ok (map-get? predictions { prediction-id: prediction-id }))
)

(define-read-only (get-user-stats (user principal))
  (ok (map-get? user-predictions { user: user }))
)

(define-read-only (get-user-prediction-at-index (user principal) (index uint))
  (ok (map-get? prediction-history { user: user, index: index }))
)

(define-read-only (get-global-stats)
  (ok {
    total-predictions: (var-get total-predictions),
    correct-predictions: (var-get correct-predictions),
    active-predictions: (var-get active-predictions),
    overall-accuracy: (calculate-accuracy 
      (var-get correct-predictions) 
      (- (var-get total-predictions) (var-get active-predictions))
    )
  })
)

(define-read-only (get-prediction-counter)
  (ok (var-get prediction-counter))
)

(define-read-only (is-prediction-active (prediction-id uint))
  (match (map-get? predictions { prediction-id: prediction-id })
    prediction (ok (is-eq (get status prediction) status-active))
    err-not-found
  )
)

(define-read-only (get-prediction-status (prediction-id uint))
  (match (map-get? predictions { prediction-id: prediction-id })
    prediction (ok (get status prediction))
    err-not-found
  )
)

