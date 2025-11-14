;; title: tutorial-tab-graveyard-janitor
;; summary: Closes tutorial tabs that have been abandoned for a configurable inactivity period.
;; description: Tracks tutorial sessions ("tabs") and lets users open, ping, close,
;;              and finally bury stale sessions in a graveyard with a short eulogy.

;; -----------------------------------------------------------------------------
;; ERROR CODES AND CONSTANTS
;; -----------------------------------------------------------------------------

(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-TAB-NOT-FOUND (err u101))
(define-constant ERR-TAB-ALREADY-CLOSED (err u102))
(define-constant ERR-GRAVEYARD-FULL (err u103))
(define-constant ERR-EULOGY-TOO-LONG (err u104))
(define-constant ERR-SESSION-EXISTS (err u105))

(define-constant MAX-EULOGY-LEN u140)
(define-constant MAX-GRAVEYARD-SIZE u1000)

;; ~1 day worth of blocks on Stacks (approximate, not exact timing).
(define-data-var inactivity-threshold uint u144)

;; Contract admin (initially the deployer).
(define-data-var admin principal tx-sender)

;; -----------------------------------------------------------------------------
;; DATA STRUCTURES
;; -----------------------------------------------------------------------------

;; Active or closed tutorial sessions.
(define-map sessions
  ((session-id uint))
  ((owner principal)
   (opened-at uint)
   (last-ping uint)
   (is-closed bool)))

;; Graveyard entries for closed or abandoned sessions.
(define-map graveyard
  ((session-id uint))
  ((owner principal)
   (closed-at uint)
   (was-abandoned bool)
   (eulogy (string-ascii 140))))

(define-data-var graveyard-count uint u0)

;; -----------------------------------------------------------------------------
;; INTERNAL HELPERS
;; -----------------------------------------------------------------------------

(define-read-only (now)
  block-height)

(define-read-only (is-admin (who principal))
  (is-eq who (var-get admin)))

(define-private (assert-admin (who principal))
  (if (is-admin who)
      (ok true)
      ERR-NOT-AUTHORIZED))

(define-private (ensure-eulogy-length-ok (msg (string-ascii 140)))
  (let ((len (len msg)))
    (if (<= len MAX-EULOGY-LEN)
        (ok true)
        ERR-EULOGY-TOO-LONG)))

(define-private (increment-graveyard-count)
  (let ((current (var-get graveyard-count)))
    (if (>= current MAX-GRAVEYARD-SIZE)
        ERR-GRAVEYARD-FULL
        (begin
          (var-set graveyard-count (+ current u1))
          (ok (var-get graveyard-count))))))

;; Helper to fetch a session or return an error.
(define-private (get-session-or-err (session-id uint))
  (let ((maybe (map-get? sessions { session-id: session-id })))
    (if (is-none maybe)
        (err ERR-TAB-NOT-FOUND)
        (ok (unwrap-panic maybe)))))

;; -----------------------------------------------------------------------------
;; PUBLIC - ADMIN CONTROLS
;; -----------------------------------------------------------------------------

(define-public (set-inactivity-threshold (new-threshold uint))
  (begin
    (try! (assert-admin tx-sender))
    (var-set inactivity-threshold new-threshold)
    (ok new-threshold)))

(define-public (transfer-admin (new-admin principal))
  (begin
    (try! (assert-admin tx-sender))
    (var-set admin new-admin)
    (ok new-admin)))

;; -----------------------------------------------------------------------------
;; PUBLIC - SESSION LIFECYCLE
;; -----------------------------------------------------------------------------

(define-public (open-session (session-id uint))
  (if (is-some (map-get? sessions { session-id: session-id }))
      ERR-SESSION-EXISTS
      (let ((current (now)))
        (map-set sessions
          { session-id: session-id }
          { owner: tx-sender,
            opened-at: current,
            last-ping: current,
            is-closed: false })
        (ok session-id))))

(define-public (ping-session (session-id uint))
  (let ((session-result (get-session-or-err session-id)))
    (match session-result session
      (begin
        (if (get is-closed session)
            ERR-TAB-ALREADY-CLOSED
            (if (not (is-eq (get owner session) tx-sender))
                ERR-NOT-AUTHORIZED
                (begin
                  (map-set sessions
                    { session-id: session-id }
                    { owner: (get owner session),
                      opened-at: (get opened-at session),
                      last-ping: (now),
                      is-closed: false })
                  (ok (now))))))
      err-value err-value)))

(define-public (close-session (session-id uint) (eulogy (string-ascii 140)))
  (let ((session-result (get-session-or-err session-id)))
    (match session-result session
      (begin
        (if (get is-closed session)
            ERR-TAB-ALREADY-CLOSED
            (if (not (is-eq (get owner session) tx-sender))
                ERR-NOT-AUTHORIZED
                (begin
                  (try! (ensure-eulogy-length-ok eulogy))
                  (try! (increment-graveyard-count))
                  (let ((closed-at (now)))
                    (map-set sessions
                      { session-id: session-id }
                      { owner: (get owner session),
                        opened-at: (get opened-at session),
                        last-ping: (get last-ping session),
                        is-closed: true })
                    (map-set graveyard
                      { session-id: session-id }
                      { owner: (get owner session),
                        closed-at: closed-at,
                        was-abandoned: false,
                        eulogy: eulogy })
                    (ok closed-at)))))
      err-value err-value)))

(define-public (bury-abandoned (session-id uint) (eulogy (string-ascii 140)))
  (let ((session-result (get-session-or-err session-id)))
    (match session-result session
      (begin
        (if (get is-closed session)
            ERR-TAB-ALREADY-CLOSED
            (let ((current (now))
                  (threshold (var-get inactivity-threshold))
                  (last-ping (get last-ping session)))
              (if (< (- current last-ping) threshold)
                  ERR-NOT-AUTHORIZED
                  (begin
                    (try! (ensure-eulogy-length-ok eulogy))
                    (try! (increment-graveyard-count))
                    (let ((closed-at current))
                      (map-set sessions
                        { session-id: session-id }
                        { owner: (get owner session),
                          opened-at: (get opened-at session),
                          last-ping: last-ping,
                          is-closed: true })
                      (map-set graveyard
                        { session-id: session-id }
                        { owner: (get owner session),
                          closed-at: closed-at,
                          was-abandoned: true,
                          eulogy: eulogy })
                      (ok closed-at)))))))
      err-value err-value)))

;; -----------------------------------------------------------------------------
;; READ-ONLY VIEWS
;; -----------------------------------------------------------------------------

(define-read-only (get-session (session-id uint))
  (map-get? sessions { session-id: session-id }))

(define-read-only (get-grave (session-id uint))
  (map-get? graveyard { session-id: session-id }))

(define-read-only (get-inactivity-threshold)
  (var-get inactivity-threshold))

(define-read-only (get-graveyard-count)
  (var-get graveyard-count))

(define-read-only (is-session-eligible-for-burial (session-id uint))
  (let ((maybe-session (map-get? sessions { session-id: session-id })))
    (if (is-none maybe-session)
        false
        (let ((session (unwrap-panic maybe-session))
              (current (now))
              (threshold (var-get inactivity-threshold)))
          (if (get is-closed session)
              false
              (>= (- current (get last-ping session)) threshold)))))))
