;; Rollback Speedrun Leaderboard
;; Tracks personal best times from 'deployed' to 'oh god revert revert revert'

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-already-started (err u202))
(define-constant err-not-started (err u203))
(define-constant err-already-completed (err u204))
(define-constant err-unauthorized (err u205))
(define-constant err-invalid-time (err u206))
(define-constant err-no-records (err u207))

;; Achievement thresholds (in blocks)
(define-constant lightning-fast-threshold u10)
(define-constant fast-threshold u30)
(define-constant moderate-threshold u60)

;; Data Variables
(define-data-var rollback-counter uint u0)
(define-data-var total-rollbacks uint u0)
(define-data-var fastest-rollback-time uint u999999)
(define-data-var fastest-rollback-holder (optional principal) none)

;; Data Maps

;; Track individual rollback incidents
(define-map rollback-incidents
  { incident-id: uint }
  {
    deployer: principal,
    deployment-id: uint,
    start-block: uint,
    detection-block: (optional uint),
    completion-block: (optional uint),
    total-duration: (optional uint),
    status: (string-ascii 20)
  }
)

;; Track user personal records
(define-map user-records
  { user: principal }
  {
    total-rollbacks: uint,
    fastest-rollback: uint,
    average-rollback-time: uint,
    total-rollback-time: uint,
    lightning-fast-count: uint,
    fast-count: uint,
    moderate-count: uint,
    slow-count: uint
  }
)

;; Track active rollbacks
(define-map active-rollbacks
  { deployment-id: uint }
  { incident-id: uint, deployer: principal }
)

;; Leaderboard entries (top performers)
(define-map leaderboard-entries
  { rank: uint }
  {
    user: principal,
    fastest-time: uint,
    total-rollbacks: uint
  }
)

;; Private Functions

;; Calculate achievement level based on duration
(define-private (get-achievement-level (duration uint))
  (if (<= duration lightning-fast-threshold)
    "lightning-fast"
    (if (<= duration fast-threshold)
      "fast"
      (if (<= duration moderate-threshold)
        "moderate"
        "slow"
      )
    )
  )
)

;; Update user statistics after rollback completion
(define-private (update-user-records (user principal) (duration uint))
  (let
    (
      (current-record (default-to
        {
          total-rollbacks: u0,
          fastest-rollback: u999999,
          average-rollback-time: u0,
          total-rollback-time: u0,
          lightning-fast-count: u0,
          fast-count: u0,
          moderate-count: u0,
          slow-count: u0
        }
        (map-get? user-records { user: user })
      ))
      (new-total-rollbacks (+ (get total-rollbacks current-record) u1))
      (new-total-time (+ (get total-rollback-time current-record) duration))
      (new-average (/ new-total-time new-total-rollbacks))
      (new-fastest (if (< duration (get fastest-rollback current-record)) duration (get fastest-rollback current-record)))
      (achievement (get-achievement-level duration))
    )
    (map-set user-records
      { user: user }
      {
        total-rollbacks: new-total-rollbacks,
        fastest-rollback: new-fastest,
        average-rollback-time: new-average,
        total-rollback-time: new-total-time,
        lightning-fast-count: (if (is-eq achievement "lightning-fast") 
          (+ (get lightning-fast-count current-record) u1) 
          (get lightning-fast-count current-record)),
        fast-count: (if (is-eq achievement "fast") 
          (+ (get fast-count current-record) u1) 
          (get fast-count current-record)),
        moderate-count: (if (is-eq achievement "moderate") 
          (+ (get moderate-count current-record) u1) 
          (get moderate-count current-record)),
        slow-count: (if (is-eq achievement "slow") 
          (+ (get slow-count current-record) u1) 
          (get slow-count current-record))
      }
    )
    (if (< duration (var-get fastest-rollback-time))
      (begin
        (var-set fastest-rollback-time duration)
        (var-set fastest-rollback-holder (some user))
      )
      true
    )
  )
)

;; Public Functions

;; Start a rollback timer when deployment fails
(define-public (start-rollback-timer (deployment-id uint))
  (let
    (
      (incident-id (+ (var-get rollback-counter) u1))
    )
    (asserts! (is-none (map-get? active-rollbacks { deployment-id: deployment-id })) err-already-started)
    
    (map-set rollback-incidents
      { incident-id: incident-id }
      {
        deployer: tx-sender,
        deployment-id: deployment-id,
        start-block: stacks-block-height,
        detection-block: none,
        completion-block: none,
        total-duration: none,
        status: "in-progress"
      }
    )
    
    (map-set active-rollbacks
      { deployment-id: deployment-id }
      { incident-id: incident-id, deployer: tx-sender }
    )
    
    (var-set rollback-counter incident-id)
    (ok incident-id)
  )
)

;; Mark detection time (when issue was discovered)
(define-public (mark-detection (deployment-id uint))
  (let
    (
      (active-rollback (unwrap! (map-get? active-rollbacks { deployment-id: deployment-id }) err-not-started))
      (incident-id (get incident-id active-rollback))
      (incident (unwrap! (map-get? rollback-incidents { incident-id: incident-id }) err-not-found))
    )
    (asserts! (is-eq (get deployer incident) tx-sender) err-unauthorized)
    (asserts! (is-none (get detection-block incident)) err-already-completed)
    
    (map-set rollback-incidents
      { incident-id: incident-id }
      (merge incident { detection-block: (some stacks-block-height) })
    )
    (ok true)
  )
)

;; Complete rollback and record final time
(define-public (complete-rollback (deployment-id uint))
  (let
    (
      (active-rollback (unwrap! (map-get? active-rollbacks { deployment-id: deployment-id }) err-not-started))
      (incident-id (get incident-id active-rollback))
      (incident (unwrap! (map-get? rollback-incidents { incident-id: incident-id }) err-not-found))
      (duration (- stacks-block-height (get start-block incident)))
    )
    (asserts! (is-eq (get deployer incident) tx-sender) err-unauthorized)
    (asserts! (is-none (get completion-block incident)) err-already-completed)
    (asserts! (> duration u0) err-invalid-time)
    
    (map-set rollback-incidents
      { incident-id: incident-id }
      (merge incident {
        completion-block: (some stacks-block-height),
        total-duration: (some duration),
        status: "completed"
      })
    )
    
    (map-delete active-rollbacks { deployment-id: deployment-id })
    (var-set total-rollbacks (+ (var-get total-rollbacks) u1))
    (update-user-records tx-sender duration)
    (ok duration)
  )
)

;; Cancel a rollback (false alarm)
(define-public (cancel-rollback (deployment-id uint))
  (let
    (
      (active-rollback (unwrap! (map-get? active-rollbacks { deployment-id: deployment-id }) err-not-started))
      (incident-id (get incident-id active-rollback))
      (incident (unwrap! (map-get? rollback-incidents { incident-id: incident-id }) err-not-found))
    )
    (asserts! (is-eq (get deployer incident) tx-sender) err-unauthorized)
    
    (map-set rollback-incidents
      { incident-id: incident-id }
      (merge incident { status: "cancelled" })
    )
    
    (map-delete active-rollbacks { deployment-id: deployment-id })
    (ok true)
  )
)

;; Read-only Functions

;; Get incident details
(define-read-only (get-incident (incident-id uint))
  (map-get? rollback-incidents { incident-id: incident-id })
)

;; Get user personal records
(define-read-only (get-personal-best (user principal))
  (map-get? user-records { user: user })
)

;; Get user's fastest rollback time
(define-read-only (get-user-fastest-time (user principal))
  (match (map-get? user-records { user: user })
    record (ok (get fastest-rollback record))
    err-no-records
  )
)

;; Get global statistics
(define-read-only (get-global-stats)
  (ok {
    total-rollbacks: (var-get total-rollbacks),
    fastest-rollback-time: (var-get fastest-rollback-time),
    fastest-rollback-holder: (var-get fastest-rollback-holder),
    total-incidents: (var-get rollback-counter)
  })
)

;; Check if deployment has active rollback
(define-read-only (has-active-rollback (deployment-id uint))
  (is-some (map-get? active-rollbacks { deployment-id: deployment-id }))
)

;; Get active rollback for deployment
(define-read-only (get-active-rollback (deployment-id uint))
  (map-get? active-rollbacks { deployment-id: deployment-id })
)

;; Get current rollback counter
(define-read-only (get-rollback-counter)
  (ok (var-get rollback-counter))
)

;; Check if user has any records
(define-read-only (user-has-records (user principal))
  (is-some (map-get? user-records { user: user }))
)

;; Get user achievement counts
(define-read-only (get-user-achievements (user principal))
  (match (map-get? user-records { user: user })
    record (ok {
      lightning-fast: (get lightning-fast-count record),
      fast: (get fast-count record),
      moderate: (get moderate-count record),
      slow: (get slow-count record)
    })
    err-no-records
  )
)

;; Compare two users' performance
(define-read-only (compare-users (user1 principal) (user2 principal))
  (let
    (
      (record1 (map-get? user-records { user: user1 }))
      (record2 (map-get? user-records { user: user2 }))
    )
    (match record1
      r1 (match record2
        r2 (ok {
          user1-fastest: (get fastest-rollback r1),
          user2-fastest: (get fastest-rollback r2),
          user1-average: (get average-rollback-time r1),
          user2-average: (get average-rollback-time r2),
          user1-total: (get total-rollbacks r1),
          user2-total: (get total-rollbacks r2)
        })
        err-no-records
      )
      err-no-records
    )
  )
)

;; title: rollback-speedrun-leaderboard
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

