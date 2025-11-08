;; TL;DR Tolerance Curve Contract
;; Models when your eyes revolt against long paragraphs

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-invalid-input (err u202))
(define-constant err-unauthorized (err u203))
(define-constant err-duplicate (err u204))

;; Thresholds for content length categories
(define-constant short-content-max u500)
(define-constant medium-content-max u2000)
(define-constant long-content-max u5000)

;; Data Variables
(define-data-var content-counter uint u0)
(define-data-var total-abandonment-rate uint u0)
(define-data-var total-tracked-content uint u0)

;; Data Maps
(define-map content-entries
  { content-id: uint }
  {
    user: principal,
    content-length: uint,
    abandonment-point: uint,
    completion-percentage: uint,
    content-type: (string-ascii 20),
    difficulty-rating: uint,
    timestamp: uint,
    completed: bool
  }
)

(define-map user-tolerance-profile
  { user: principal }
  {
    total-content-viewed: uint,
    total-abandoned: uint,
    avg-abandonment-point: uint,
    preferred-length: uint,
    tolerance-score: uint,
    short-content-completed: uint,
    medium-content-completed: uint,
    long-content-completed: uint
  }
)

(define-map content-categories
  { category: (string-ascii 20) }
  {
    total-entries: uint,
    avg-completion: uint,
    most-common-abandonment: uint
  }
)

(define-map daily-stats
  { user: principal, day: uint }
  {
    content-viewed: uint,
    avg-length: uint,
    completion-rate: uint
  }
)

;; Private Functions
(define-private (calculate-completion-percentage (abandonment-point uint) (total-length uint))
  (if (is-eq total-length u0)
    u0
    (/ (* abandonment-point u100) total-length)
  )
)

(define-private (calculate-tolerance-score (completed uint) (abandoned uint))
  (let
    (
      (total (+ completed abandoned))
    )
    (if (is-eq total u0)
      u50
      (/ (* completed u100) total)
    )
  )
)

(define-private (categorize-content-length (length uint))
  (if (<= length short-content-max)
    "short"
    (if (<= length medium-content-max)
      "medium"
      (if (<= length long-content-max)
        "long"
        "very-long"
      )
    )
  )
)

(define-private (update-tolerance-profile (user principal) (content-length uint) (completed bool) (abandonment-point uint))
  (let
    (
      (existing-profile (default-to
        {
          total-content-viewed: u0,
          total-abandoned: u0,
          avg-abandonment-point: u0,
          preferred-length: u0,
          tolerance-score: u50,
          short-content-completed: u0,
          medium-content-completed: u0,
          long-content-completed: u0
        }
        (map-get? user-tolerance-profile { user: user })
      ))
      (new-viewed (+ (get total-content-viewed existing-profile) u1))
      (new-abandoned (if completed (get total-abandoned existing-profile) (+ (get total-abandoned existing-profile) u1)))
      (new-avg-abandonment (/ (+ (* (get avg-abandonment-point existing-profile) (get total-content-viewed existing-profile)) abandonment-point) new-viewed))
      (new-tolerance (calculate-tolerance-score (- new-viewed new-abandoned) new-abandoned))
      (is-short (<= content-length short-content-max))
      (is-medium (and (> content-length short-content-max) (<= content-length medium-content-max)))
      (is-long (> content-length medium-content-max))
    )
    (map-set user-tolerance-profile
      { user: user }
      {
        total-content-viewed: new-viewed,
        total-abandoned: new-abandoned,
        avg-abandonment-point: new-avg-abandonment,
        preferred-length: (get preferred-length existing-profile),
        tolerance-score: new-tolerance,
        short-content-completed: (if (and completed is-short) (+ (get short-content-completed existing-profile) u1) (get short-content-completed existing-profile)),
        medium-content-completed: (if (and completed is-medium) (+ (get medium-content-completed existing-profile) u1) (get medium-content-completed existing-profile)),
        long-content-completed: (if (and completed is-long) (+ (get long-content-completed existing-profile) u1) (get long-content-completed existing-profile))
      }
    )
  )
)

;; Public Functions
(define-public (track-content (content-length uint) (content-type (string-ascii 20)) (difficulty-rating uint))
  (let
    (
      (content-id (+ (var-get content-counter) u1))
    )
    (asserts! (> content-length u0) err-invalid-input)
    (asserts! (<= difficulty-rating u10) err-invalid-input)
    (begin
      (map-set content-entries
        { content-id: content-id }
        {
          user: tx-sender,
          content-length: content-length,
          abandonment-point: u0,
          completion-percentage: u0,
          content-type: content-type,
          difficulty-rating: difficulty-rating,
          timestamp: stacks-block-height,
          completed: false
        }
      )
      (var-set content-counter content-id)
      (var-set total-tracked-content (+ (var-get total-tracked-content) u1))
      (ok content-id)
    )
  )
)

(define-public (record-abandonment (content-id uint) (abandonment-point uint))
  (let
    (
      (content (unwrap! (map-get? content-entries { content-id: content-id }) err-not-found))
      (completion-pct (calculate-completion-percentage abandonment-point (get content-length content)))
    )
    (asserts! (is-eq (get user content) tx-sender) err-unauthorized)
    (asserts! (<= abandonment-point (get content-length content)) err-invalid-input)
    (begin
      (map-set content-entries
        { content-id: content-id }
        (merge content {
          abandonment-point: abandonment-point,
          completion-percentage: completion-pct,
          completed: false
        })
      )
      (update-tolerance-profile tx-sender (get content-length content) false abandonment-point)
      (var-set total-abandonment-rate (+ (var-get total-abandonment-rate) u1))
      (ok completion-pct)
    )
  )
)

(define-public (record-completion (content-id uint))
  (let
    (
      (content (unwrap! (map-get? content-entries { content-id: content-id }) err-not-found))
    )
    (asserts! (is-eq (get user content) tx-sender) err-unauthorized)
    (begin
      (map-set content-entries
        { content-id: content-id }
        (merge content {
          abandonment-point: (get content-length content),
          completion-percentage: u100,
          completed: true
        })
      )
      (update-tolerance-profile tx-sender (get content-length content) true (get content-length content))
      (ok true)
    )
  )
)

(define-public (update-preferred-length (user principal) (preferred-length uint))
  (let
    (
      (profile (unwrap! (map-get? user-tolerance-profile { user: user }) err-not-found))
    )
    (asserts! (is-eq user tx-sender) err-unauthorized)
    (map-set user-tolerance-profile
      { user: user }
      (merge profile { preferred-length: preferred-length })
    )
    (ok true)
  )
)

(define-public (record-daily-activity (content-viewed uint) (avg-length uint) (completion-rate uint))
  (let
    (
      (day (/ stacks-block-height u144))
    )
    (asserts! (<= completion-rate u100) err-invalid-input)
    (map-set daily-stats
      { user: tx-sender, day: day }
      {
        content-viewed: content-viewed,
        avg-length: avg-length,
        completion-rate: completion-rate
      }
    )
    (ok true)
  )
)

;; Read-only Functions
(define-read-only (get-content-entry (content-id uint))
  (ok (map-get? content-entries { content-id: content-id }))
)

(define-read-only (get-user-tolerance-profile (user principal))
  (ok (map-get? user-tolerance-profile { user: user }))
)

(define-read-only (get-daily-stats (user principal) (day uint))
  (ok (map-get? daily-stats { user: user, day: day }))
)

(define-read-only (get-content-counter)
  (ok (var-get content-counter))
)

(define-read-only (get-global-abandonment-rate)
  (let
    (
      (total (var-get total-tracked-content))
      (abandoned (var-get total-abandonment-rate))
    )
    (ok (if (> total u0) (/ (* abandoned u100) total) u0))
  )
)

(define-read-only (calculate-user-tolerance-score (user principal))
  (match (map-get? user-tolerance-profile { user: user })
    profile (ok (get tolerance-score profile))
    (ok u50)
  )
)

(define-read-only (get-content-length-category (length uint))
  (ok (categorize-content-length length))
)

(define-read-only (is-content-completed (content-id uint))
  (match (map-get? content-entries { content-id: content-id })
    content (ok (get completed content))
    (ok false)
  )
)

;; title: tl-dr-tolerance-curve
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

