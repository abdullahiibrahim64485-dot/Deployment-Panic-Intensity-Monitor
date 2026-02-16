;; Friday Evening Deploy Risk Calculator
;; Predicts probability of ruining your weekend based on deployment time and code confidence

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-invalid-confidence (err u101))
(define-constant err-invalid-time (err u102))
(define-constant err-invalid-day (err u103))
(define-constant err-deployment-not-found (err u104))
(define-constant err-already-completed (err u105))
(define-constant err-unauthorized (err u106))

;; Risk multipliers (percentage points)
(define-constant friday-evening-multiplier u40)
(define-constant low-confidence-multiplier u30)
(define-constant late-night-multiplier u25)
(define-constant base-risk u10)

;; Data Variables
(define-data-var deployment-counter uint u0)
(define-data-var total-deployments uint u0)
(define-data-var failed-deployments uint u0)
(define-data-var successful-deployments uint u0)

;; Data Maps
(define-map deployments
  { deployment-id: uint }
  {
    deployer: principal,
    confidence-level: uint,
    hour-of-day: uint,
    day-of-week: uint,
    risk-score: uint,
    timestamp: uint,
    outcome: (optional bool),
    change-magnitude: uint
  }
)

(define-map user-deployment-history
  { deployer: principal }
  {
    total-deploys: uint,
    successful-deploys: uint,
    failed-deploys: uint,
    average-risk: uint,
    last-deployment-id: uint
  }
)

(define-map deployment-stats
  { stat-key: (string-ascii 32) }
  { value: uint }
)

;; Private Functions

;; Calculate risk based on day of week
(define-private (calculate-day-risk (day uint))
  (if (is-eq day u5)
    friday-evening-multiplier
    (if (or (is-eq day u6) (is-eq day u7))
      u30
      u0
    )
  )
)

;; Calculate risk based on hour of day
(define-private (calculate-hour-risk (hour uint))
  (if (or (>= hour u17) (<= hour u6))
    late-night-multiplier
    u0
  )
)

;; Calculate risk based on confidence level
(define-private (calculate-confidence-risk (confidence uint))
  (if (<= confidence u3)
    low-confidence-multiplier
    (if (<= confidence u6)
      u15
      u5
    )
  )
)

;; Calculate total risk score
(define-private (compute-risk-score (confidence uint) (hour uint) (day uint) (magnitude uint))
  (let
    (
      (day-risk (calculate-day-risk day))
      (hour-risk (calculate-hour-risk hour))
      (confidence-risk (calculate-confidence-risk confidence))
      (magnitude-risk (/ magnitude u10))
      (total-risk (+ base-risk day-risk hour-risk confidence-risk magnitude-risk))
    )
    (if (> total-risk u100)
      u100
      total-risk
    )
  )
)

;; Update user statistics
(define-private (update-user-stats (deployer principal) (deployment-id uint))
  (let
    (
      (current-stats (default-to
        { total-deploys: u0, successful-deploys: u0, failed-deploys: u0, average-risk: u0, last-deployment-id: u0 }
        (map-get? user-deployment-history { deployer: deployer })
      ))
    )
    (map-set user-deployment-history
      { deployer: deployer }
      (merge current-stats {
        total-deploys: (+ (get total-deploys current-stats) u1),
        last-deployment-id: deployment-id
      })
    )
  )
)

;; Public Functions

;; Calculate deployment risk without recording
(define-read-only (calculate-deployment-risk (confidence uint) (hour uint) (day uint) (magnitude uint))
  (begin
    (asserts! (and (>= confidence u1) (<= confidence u10)) err-invalid-confidence)
    (asserts! (<= hour u23) err-invalid-time)
    (asserts! (and (>= day u1) (<= day u7)) err-invalid-day)
    (ok (compute-risk-score confidence hour day magnitude))
  )
)

;; Record a deployment attempt
(define-public (record-deployment-attempt (confidence uint) (hour uint) (day uint) (magnitude uint))
  (let
    (
      (deployment-id (+ (var-get deployment-counter) u1))
      (risk-score (unwrap! (calculate-deployment-risk confidence hour day magnitude) err-invalid-confidence))
    )
    (map-set deployments
      { deployment-id: deployment-id }
      {
        deployer: tx-sender,
        confidence-level: confidence,
        hour-of-day: hour,
        day-of-week: day,
        risk-score: risk-score,
        timestamp: stacks-block-height,
        outcome: none,
        change-magnitude: magnitude
      }
    )
    (var-set deployment-counter deployment-id)
    (var-set total-deployments (+ (var-get total-deployments) u1))
    (update-user-stats tx-sender deployment-id)
    (ok deployment-id)
  )
)

;; Update deployment outcome
(define-public (update-deployment-outcome (deployment-id uint) (success bool))
  (let
    (
      (deployment (unwrap! (map-get? deployments { deployment-id: deployment-id }) err-deployment-not-found))
    )
    (asserts! (is-eq (get deployer deployment) tx-sender) err-unauthorized)
    (asserts! (is-none (get outcome deployment)) err-already-completed)
    
    (map-set deployments
      { deployment-id: deployment-id }
      (merge deployment { outcome: (some success) })
    )
    
    (if success
      (var-set successful-deployments (+ (var-get successful-deployments) u1))
      (var-set failed-deployments (+ (var-get failed-deployments) u1))
    )
    
    (let
      (
        (user-stats (unwrap! (map-get? user-deployment-history { deployer: tx-sender }) err-deployment-not-found))
      )
      (map-set user-deployment-history
        { deployer: tx-sender }
        (merge user-stats {
          successful-deploys: (if success (+ (get successful-deploys user-stats) u1) (get successful-deploys user-stats)),
          failed-deploys: (if success (get failed-deploys user-stats) (+ (get failed-deploys user-stats) u1))
        })
      )
    )
    (ok success)
  )
)

;; Read-only functions

;; Get deployment details
(define-read-only (get-deployment (deployment-id uint))
  (map-get? deployments { deployment-id: deployment-id })
)

;; Get user deployment history
(define-read-only (get-user-history (deployer principal))
  (map-get? user-deployment-history { deployer: deployer })
)

;; Get overall statistics
(define-read-only (get-overall-stats)
  (ok {
    total-deployments: (var-get total-deployments),
    successful-deployments: (var-get successful-deployments),
    failed-deployments: (var-get failed-deployments),
    success-rate: (if (> (var-get total-deployments) u0)
      (/ (* (var-get successful-deployments) u100) (var-get total-deployments))
      u0
    )
  })
)

;; Get current deployment counter
(define-read-only (get-deployment-counter)
  (ok (var-get deployment-counter))
)

;; Get risk prediction for specific scenario
(define-read-only (predict-friday-evening-risk (confidence uint) (magnitude uint))
  (calculate-deployment-risk confidence u18 u5 magnitude)
)

;; Check if deployment is high risk
(define-read-only (is-high-risk (deployment-id uint))
  (match (map-get? deployments { deployment-id: deployment-id })
    deployment (ok (>= (get risk-score deployment) u70))
    err-deployment-not-found
  )
)

;; Get user success rate
(define-read-only (get-user-success-rate (deployer principal))
  (match (map-get? user-deployment-history { deployer: deployer })
    history
      (ok (if (> (get total-deploys history) u0)
        (/ (* (get successful-deploys history) u100) (get total-deploys history))
        u0
      ))
    (ok u0)
  )
)

;; title: friday-evening-deploy-risk-calculator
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

