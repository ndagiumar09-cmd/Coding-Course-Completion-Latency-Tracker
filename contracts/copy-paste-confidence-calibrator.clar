;; title: copy-paste-confidence-calibrator
;; summary: Adjusts a learner's confidence score based on copy and paste activity.
;; description: Models how often a learner copies and pastes code and derives a
;;              confidence score that rewards healthy spacing and penalizes bursts.

;; -----------------------------------------------------------------------------
;; ERROR CODES AND CONSTANTS
;; -----------------------------------------------------------------------------

(define-constant ERR-NO-PROFILE (err u200))
(define-constant ERR-ALREADY-REGISTERED (err u201))
(define-constant ERR-NON-POSITIVE (err u202))

(define-constant MAX-NOTE-LEN u120)
(define-constant DECAY-RATE u1)
(define-constant HEALTHY-BONUS u3)
(define-constant BURST-PENALTY u5)

(define-data-var admin principal tx-sender)

;; -----------------------------------------------------------------------------
;; DATA STRUCTURES
;; -----------------------------------------------------------------------------

(define-map learners
  ((student principal))
  ((conf-score int)
   (total-copies uint)
   (total-pastes uint)
   (last-activity uint)
   (last-copy uint)
   (last-paste uint)))

(define-map learner-notes
  ((student principal))
  ((note (string-ascii 120))))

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
      (err u403)))

(define-private (ensure-note-length-ok (msg (string-ascii 120)))
  (let ((len (len msg)))
    (if (<= len MAX-NOTE-LEN)
        (ok true)
        (err u204))))

(define-private (decay-confidence (profile { conf-score: int, total-copies: uint, total-pastes: uint, last-activity: uint, last-copy: uint, last-paste: uint }))
  (let ((current (now)))
    (let ((delta (- current (get last-activity profile))))
      (if (<= delta u0)
          profile
          (let ((decay (* (to-int DECAY-RATE) (to-int delta)))
                (current-score (get conf-score profile)))
            (let ((new-score (+ current-score (* -1 decay))))
              { conf-score: new-score,
                total-copies: (get total-copies profile),
                total-pastes: (get total-pastes profile),
                last-activity: current,
                last-copy: (get last-copy profile),
                last-paste: (get last-paste profile) }))))))

(define-private (healthy-interval-ok (last-block uint))
  (let ((delta (- (now) last-block)))
    (and (>= delta u5) (<= delta u200)))

(define-private (burst-interval? (last-block uint))
  (let ((delta (- (now) last-block)))
    (<= delta u2)))

(define-private (get-profile-or-err (who principal))
  (let ((maybe (map-get? learners { student: who })))
    (if (is-none maybe)
        (err ERR-NO-PROFILE)
        (ok (unwrap-panic maybe)))))

;; -----------------------------------------------------------------------------
;; PUBLIC - ADMIN
;; -----------------------------------------------------------------------------

(define-public (transfer-admin (new-admin principal))
  (begin
    (try! (assert-admin tx-sender))
    (var-set admin new-admin)
    (ok new-admin)))

;; -----------------------------------------------------------------------------
;; PUBLIC - LEARNER INTERFACE
;; -----------------------------------------------------------------------------

(define-public (register-learner)
  (if (is-some (map-get? learners { student: tx-sender }))
      ERR-ALREADY-REGISTERED
      (let ((current (now)))
        (map-set learners
          { student: tx-sender }
          { conf-score: (to-int u0),
            total-copies: u0,
            total-pastes: u0,
            last-activity: current,
            last-copy: current,
            last-paste: current })
        (ok tx-sender))))

(define-public (note-copy (count uint))
  (if (<= count u0)
      ERR-NON-POSITIVE
      (let ((profile-result (get-profile-or-err tx-sender)))
        (match profile-result profile
          (let ((decayed (decay-confidence profile))
                (current (now)))
            (let ((prior-copies (get total-copies decayed))
                  (prior-pastes (get total-pastes decayed))
                  (base-score (get conf-score decayed))
                  (last-copy-block (get last-copy decayed)))
              (let ((new-total-copies (+ prior-copies count))
(bonus (if (healthy-interval-ok last-copy-block)
                               (to-int HEALTHY-BONUS)
                               (to-int u0)))
                    (penalty (if (burst-interval? last-copy-block)
                                 (to-int BURST-PENALTY)
                                 (to-int u0)))
                    (delta (+ bonus (* -1 penalty)))
                    (updated-score (+ base-score delta)))
                (map-set learners
                  { student: tx-sender }
                  { conf-score: updated-score,
                    total-copies: new-total-copies,
                    total-pastes: prior-pastes,
                    last-activity: current,
                    last-copy: current,
                    last-paste: (get last-paste decayed) })
                (ok updated-score))))
          err-value err-value))))

(define-public (note-paste (count uint))
  (if (<= count u0)
      ERR-NON-POSITIVE
      (let ((profile-result (get-profile-or-err tx-sender)))
        (match profile-result profile
          (let ((decayed (decay-confidence profile))
                (current (now)))
            (let ((prior-copies (get total-copies decayed))
                  (prior-pastes (get total-pastes decayed))
                  (base-score (get conf-score decayed))
                  (last-paste-block (get last-paste decayed)))
              (let ((new-total-pastes (+ prior-pastes count))
(bonus (if (healthy-interval-ok last-paste-block)
                               (to-int HEALTHY-BONUS)
                               (to-int u0)))
                    (penalty (if (burst-interval? last-paste-block)
                                 (to-int BURST-PENALTY)
                                 (to-int u0)))
                    (delta (+ bonus (* -1 penalty)))
                    (updated-score (+ base-score delta)))
                (map-set learners
                  { student: tx-sender }
                  { conf-score: updated-score,
                    total-copies: prior-copies,
                    total-pastes: new-total-pastes,
                    last-activity: current,
                    last-copy: (get last-copy decayed),
                    last-paste: current })
                (ok updated-score))))
          err-value err-value))))

(define-public (set-note (note (string-ascii 120)))
  (begin
    (try! (ensure-note-length-ok note))
    (let ((profile-result (get-profile-or-err tx-sender)))
      (match profile-result profile
        (let ((decayed (decay-confidence profile)))
          (map-set learners
            { student: tx-sender }
            { conf-score: (get conf-score decayed),
              total-copies: (get total-copies decayed),
              total-pastes: (get total-pastes decayed),
              last-activity: (now),
              last-copy: (get last-copy decayed),
              last-paste: (get last-paste decayed) })
          (map-set learner-notes
            { student: tx-sender }
            { note: note })
          (ok true))
        err-value err-value)))

;; -----------------------------------------------------------------------------
;; READ-ONLY VIEWS
;; -----------------------------------------------------------------------------

(define-read-only (get-profile (who principal))
  (map-get? learners { student: who }))

(define-read-only (get-confidence-score (who principal))
  (let ((maybe (map-get? learners { student: who })))
    (if (is-none maybe)
        none
        (some (get conf-score (unwrap-panic maybe))))))

(define-read-only (get-note (who principal))
  (map-get? learner-notes { student: who }))

(define-read-only (get-admin)
  (var-get admin)))
)
