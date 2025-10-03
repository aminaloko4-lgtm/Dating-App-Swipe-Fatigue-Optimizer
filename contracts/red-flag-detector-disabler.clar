;; title: red-flag-detector-disabler
;; version: 0.1.0
;; summary: Manage per-user disabled red-flags and simple tolerance thresholds.
;; description: This contract lets a user mark certain red flags as disabled and
;;              set a simple numeric tolerance. No traits, no cross-contract calls.

;; constants
(define-constant ERR-NOT-FOUND (err u404))
(define-constant ERR-BAD-INPUT (err u400))
(define-constant OK-TRUE (ok true))
(define-constant OK-FALSE (ok false))

(define-constant FLAG-MAX-LEN u64)

;; data maps
;; A record indicating whether a given flag is disabled for a user
(define-map disabled-flags
  { user: principal, flag: (string-ascii 64) }
  { disabled: bool })

;; Per-user disabled-flag count (kept in sync on enable/disable)
(define-map user-disabled-count
  { user: principal }
  { count: uint })

;; Per-user tolerance threshold
(define-map user-threshold
  { user: principal }
  { threshold: uint })

;; private helpers
(define-private (get-count (user principal))
  (default-to u0 (get count (map-get? user-disabled-count { user: user }))))

(define-private (set-count (user principal) (new-count uint))
  (begin
    (map-set user-disabled-count { user: user } { count: new-count })
    new-count))

(define-private (inc-count (user principal))
  (let ((c (get-count user)))
    (set-count user (+ c u1))))

(define-private (dec-count (user principal))
  (let ((c (get-count user)))
    (if (> c u0)
        (set-count user (- c u1))
        c)))

(define-private (get-threshold* (user principal))
  (default-to u0 (get threshold (map-get? user-threshold { user: user }))))

;; public functions

;; Set caller's tolerance threshold
(define-public (set-threshold (threshold uint))
  (begin
    (map-set user-threshold { user: tx-sender } { threshold: threshold })
    OK-TRUE))

;; Disable a red-flag for the caller; increments personal count only if it was
;; previously not present or not disabled.
(define-public (disable-flag (flag (string-ascii 64)))
  (let (
        (key { user: tx-sender, flag: flag })
        (current (map-get? disabled-flags { user: tx-sender, flag: flag }))
       )
    (match current
      some-current
        (if (get disabled some-current)
            OK-TRUE
            (begin
              (map-set disabled-flags key { disabled: true })
              (inc-count tx-sender)
              OK-TRUE))
        (begin
          (map-set disabled-flags key { disabled: true })
          (inc-count tx-sender)
          OK-TRUE))))

;; Enable (re-allow) a red-flag for the caller; decrements personal count only
;; if previously disabled.
(define-public (enable-flag (flag (string-ascii 64)))
  (let (
        (key { user: tx-sender, flag: flag })
        (current (map-get? disabled-flags key))
       )
    (match current
      some-current
        (if (get disabled some-current)
            (begin
              (map-set disabled-flags key { disabled: false })
              (dec-count tx-sender)
              OK-TRUE)
            OK-TRUE)
        OK-TRUE)))

;; read-only functions

(define-read-only (get-threshold (user principal))
  (get-threshold* user))

(define-read-only (get-disabled-count (user principal))
  (get-count user))

(define-read-only (is-flag-disabled? (user principal) (flag (string-ascii 64)))
  (default-to false (get disabled (map-get? disabled-flags { user: user, flag: flag }))))

;; A convenience that returns whether the given user can "ignore" the flag.
;; If the flag is disabled OR their disabled-count is within threshold, return true.
(define-read-only (can-ignore? (user principal) (flag (string-ascii 64)))
  (let (
        (disabled (default-to false (get disabled (map-get? disabled-flags { user: user, flag: flag }))))
        (count (get-count user))
        (thresh (get-threshold* user))
       )
    (or disabled (<= count thresh))))

