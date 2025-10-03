;; title: conversation-starter-cringe-maximizer
;; version: 0.1.0
;; summary: Store simple pickup lines and iterate through them.
;; description: Minimal list/rotation of pickup lines with simple controls.

;; constants
(define-constant MAX-LINE-LEN u200)

;; data vars
(define-data-var line-count uint u0)
(define-data-var next-index uint u1)

;; data maps
(define-map lines
  { idx: uint }
  { text: (string-ascii 200), enabled: bool })

;; public functions

;; Add a new pickup line. Returns the index assigned to the line.
(define-public (add-line (text (string-ascii 200)))
  (let (
        (count (var-get line-count))
        (new-idx (+ (var-get line-count) u1))
       )
    (begin
      (map-set lines { idx: new-idx } { text: text, enabled: true })
      (var-set line-count new-idx)
      (ok new-idx))))

;; Disable a line by index (no-op if it doesn't exist)
(define-public (disable-line (idx uint))
  (let ((current (map-get? lines { idx: idx })))
    (match current
      some-line
        (begin (map-set lines { idx: idx } { text: (get text some-line), enabled: false }) (ok true))
        (ok false))))

;; read-only functions

(define-read-only (get-count)
  (var-get line-count))

(define-read-only (get-line (idx uint))
  (map-get? lines { idx: idx }))

;; Returns the next line text (if present) and advances the rotation pointer.
;; This simple version does not skip disabled lines; callers can check enabled flag.
(define-public (next-line)
  (let (
        (count (var-get line-count))
        (idx (var-get next-index))
        (current (map-get? lines { idx: (var-get next-index) }))
       )
    (if (is-eq count u0)
        (ok none)
        (begin
          ;; advance pointer (wrap to 1..count)
          (if (>= idx count)
              (var-set next-index u1)
              (var-set next-index (+ idx u1)))
          (ok current)))))

;; A small convenience that returns just the text if found and enabled.
(define-read-only (next-line-preview)
  (let ((idx (var-get next-index))
        (row (map-get? lines { idx: (var-get next-index) })))
    (match row
      some-row
        (if (get enabled some-row)
            (some (get text some-row))
            none)
        none)))

