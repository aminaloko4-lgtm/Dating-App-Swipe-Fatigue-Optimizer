;; title: hope-crushing-algorithm
;; version: 0.1.0
;; summary: Compute a toy mismatch score from distance and compatibility.
;; description: No traits/cross-calls. Owner-configurable weights.

;; data vars
(define-data-var owner principal tx-sender)
(define-data-var weight-distance uint u2)
(define-data-var weight-compat uint u3)

;; public functions

(define-public (set-weights (w-distance uint) (w-compat uint))
  (begin
    (asserts! (is-eq tx-sender (var-get owner)) (err u401))
    (var-set weight-distance w-distance)
    (var-set weight-compat w-compat)
    (ok true)))

(define-public (transfer-ownership (new-owner principal))
  (begin
    (asserts! (is-eq tx-sender (var-get owner)) (err u401))
    (var-set owner new-owner)
    (ok true)))

;; Mismatch = distance * w-distance + (100 - compatibility) * w-compat
;; where compatibility is 0..100.
(define-read-only (compute-mismatch (distance-km uint) (compatibility uint))
  (let ((wd (var-get weight-distance))
        (wc (var-get weight-compat))
        (comp (if (> compatibility u100) u100 compatibility))
        (missing (- u100 (if (> compatibility u100) u100 compatibility))))
    (+ (* distance-km wd) (* missing wc))))

;; read-only helpers
(define-read-only (get-weights)
  { weight-distance: (var-get weight-distance), weight-compat: (var-get weight-compat) })

(define-read-only (get-owner)
  (var-get owner))

