;; Skimming vs Comprehension Delta Contract
;; Measures the gap between scrolling speed and actual understanding

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-invalid-input (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-already-exists (err u104))

;; Data Variables
(define-data-var session-counter uint u0)
(define-data-var total-sessions uint u0)
(define-data-var total-delta-score uint u0)

;; Data Maps
(define-map reading-sessions
  { session-id: uint }
  {
    user: principal,
    content-length: uint,
    reading-duration: uint,
    scroll-speed: uint,
    comprehension-score: uint,
    expected-score: uint,
    delta: int,
    timestamp: uint,
    active: bool
  }
)

(define-map user-stats
  { user: principal }
  {
    total-sessions: uint,
    avg-delta: int,
    total-content-read: uint,
    total-time-spent: uint,
    best-comprehension: uint,
    worst-delta: int
  }
)

(define-map session-notes
  { session-id: uint }
  {
    note: (string-ascii 256),
    tags: (list 5 (string-ascii 20))
  }
)

;; Private Functions
(define-private (calculate-expected-score (content-length uint) (duration uint))
  (let
    (
      (words-per-minute (/ (* content-length u60) duration))
      (base-score u70)
    )
    (if (> words-per-minute u300)
      (- base-score u20)
      (if (> words-per-minute u200)
        (- base-score u10)
        base-score
      )
    )
  )
)

(define-private (calculate-delta (expected uint) (actual uint))
  (- (to-int actual) (to-int expected))
)

(define-private (update-user-statistics (user principal) (delta int) (content-length uint) (duration uint) (comprehension uint))
  (let
    (
      (existing-stats (default-to
        { total-sessions: u0, avg-delta: 0, total-content-read: u0, total-time-spent: u0, best-comprehension: u0, worst-delta: 0 }
        (map-get? user-stats { user: user })
      ))
      (new-sessions (+ (get total-sessions existing-stats) u1))
      (new-total-delta (+ (get avg-delta existing-stats) delta))
      (new-avg-delta (/ new-total-delta (to-int new-sessions)))
    )
    (map-set user-stats
      { user: user }
      {
        total-sessions: new-sessions,
        avg-delta: new-avg-delta,
        total-content-read: (+ (get total-content-read existing-stats) content-length),
        total-time-spent: (+ (get total-time-spent existing-stats) duration),
        best-comprehension: (if (> comprehension (get best-comprehension existing-stats)) comprehension (get best-comprehension existing-stats)),
        worst-delta: (if (< delta (get worst-delta existing-stats)) delta (get worst-delta existing-stats))
      }
    )
  )
)

;; Public Functions
(define-public (create-reading-session (content-length uint) (reading-duration uint) (scroll-speed uint))
  (let
    (
      (session-id (+ (var-get session-counter) u1))
      (expected (calculate-expected-score content-length reading-duration))
    )
    (asserts! (> content-length u0) err-invalid-input)
    (asserts! (> reading-duration u0) err-invalid-input)
    (begin
      (map-set reading-sessions
        { session-id: session-id }
        {
          user: tx-sender,
          content-length: content-length,
          reading-duration: reading-duration,
          scroll-speed: scroll-speed,
          comprehension-score: u0,
          expected-score: expected,
          delta: 0,
          timestamp: stacks-block-height,
          active: true
        }
      )
      (var-set session-counter session-id)
      (var-set total-sessions (+ (var-get total-sessions) u1))
      (ok session-id)
    )
  )
)

(define-public (submit-comprehension-score (session-id uint) (comprehension-score uint))
  (let
    (
      (session (unwrap! (map-get? reading-sessions { session-id: session-id }) err-not-found))
      (expected (get expected-score session))
      (delta (calculate-delta expected comprehension-score))
    )
    (asserts! (is-eq (get user session) tx-sender) err-unauthorized)
    (asserts! (get active session) err-invalid-input)
    (asserts! (<= comprehension-score u100) err-invalid-input)
    (begin
      (map-set reading-sessions
        { session-id: session-id }
        (merge session {
          comprehension-score: comprehension-score,
          delta: delta,
          active: false
        })
      )
      (update-user-statistics
        tx-sender
        delta
        (get content-length session)
        (get reading-duration session)
        comprehension-score
      )
      (var-set total-delta-score (+ (var-get total-delta-score) (if (> delta 0) (to-uint delta) u0)))
      (ok delta)
    )
  )
)

(define-public (add-session-note (session-id uint) (note (string-ascii 256)) (tags (list 5 (string-ascii 20))))
  (let
    (
      (session (unwrap! (map-get? reading-sessions { session-id: session-id }) err-not-found))
    )
    (asserts! (is-eq (get user session) tx-sender) err-unauthorized)
    (map-set session-notes
      { session-id: session-id }
      { note: note, tags: tags }
    )
    (ok true)
  )
)

(define-public (deactivate-session (session-id uint))
  (let
    (
      (session (unwrap! (map-get? reading-sessions { session-id: session-id }) err-not-found))
    )
    (asserts! (is-eq (get user session) tx-sender) err-unauthorized)
    (map-set reading-sessions
      { session-id: session-id }
      (merge session { active: false })
    )
    (ok true)
  )
)

;; Read-only Functions
(define-read-only (get-session (session-id uint))
  (ok (map-get? reading-sessions { session-id: session-id }))
)

(define-read-only (get-user-stats (user principal))
  (ok (map-get? user-stats { user: user }))
)

(define-read-only (get-session-notes (session-id uint))
  (ok (map-get? session-notes { session-id: session-id }))
)

(define-read-only (get-total-sessions)
  (ok (var-get total-sessions))
)

(define-read-only (get-session-counter)
  (ok (var-get session-counter))
)

(define-read-only (get-average-global-delta)
  (let
    (
      (total (var-get total-sessions))
      (total-delta (var-get total-delta-score))
    )
    (ok (if (> total u0) (/ total-delta total) u0))
  )
)

(define-read-only (calculate-reading-speed (content-length uint) (duration uint))
  (ok (/ (* content-length u60) duration))
)

(define-read-only (is-session-active (session-id uint))
  (match (map-get? reading-sessions { session-id: session-id })
    session (ok (get active session))
    (ok false)
  )
)

;; title: skimming-vs-comprehension-delta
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

