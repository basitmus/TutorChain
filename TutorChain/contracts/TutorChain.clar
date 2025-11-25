;; TutorChain - Decentralized Peer-to-Peer Learning Platform
;; A marketplace connecting tutors with students for educational sessions

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-status (err u104))
(define-constant err-insufficient-funds (err u105))
(define-constant err-invalid-amount (err u106))

;; Data Variables
(define-data-var session-counter uint u0)
(define-data-var commission-rate uint u8) ;; 8% platform commission

;; Learning Session Status
(define-constant status-available u1)
(define-constant status-booked u2)
(define-constant status-ongoing u3)
(define-constant status-finished u4)
(define-constant status-withdrawn u5)
(define-constant status-under-review u6)

;; Data Maps
(define-map learning-sessions
  { session-id: uint }
  {
    student: principal,
    tutor: (optional principal),
    subject: (string-ascii 100),
    details: (string-ascii 500),
    topic: (string-ascii 50),
    payment: uint,
    status: uint,
    posted-at: uint,
    finished-at: (optional uint)
  }
)

(define-map tutor-profiles
  { tutor: principal }
  {
    display-name: (string-ascii 50),
    expertise: (string-ascii 200),
    score: uint,
    sessions-taught: uint,
    available: bool
  }
)

(define-map session-proposals
  { session-id: uint, tutor: principal }
  {
    proposed-fee: uint,
    introduction: (string-ascii 300),
    submitted-at: uint
  }
)

(define-map locked-payments
  { session-id: uint }
  { amount: uint }
)

;; Read-Only Functions
(define-read-only (get-learning-session (session-id uint))
  (map-get? learning-sessions { session-id: session-id })
)

(define-read-only (get-tutor-profile (tutor principal))
  (map-get? tutor-profiles { tutor: tutor })
)

(define-read-only (get-proposal (session-id uint) (tutor principal))
  (map-get? session-proposals { session-id: session-id, tutor: tutor })
)

(define-read-only (get-locked-payment (session-id uint))
  (default-to u0 (get amount (map-get? locked-payments { session-id: session-id })))
)

(define-read-only (get-commission-rate)
  (var-get commission-rate)
)

(define-read-only (get-session-counter)
  (var-get session-counter)
)

;; Public Functions

;; Create a learning session request
(define-public (create-learning-session 
  (subject (string-ascii 100))
  (details (string-ascii 500))
  (topic (string-ascii 50))
  (payment uint))
  (let
    (
      (session-id (+ (var-get session-counter) u1))
      (current-height stacks-block-height)
    )
    (asserts! (> payment u0) err-invalid-amount)
    
    ;; Lock payment
    (try! (stx-transfer? payment tx-sender (as-contract tx-sender)))
    
    ;; Create the session
    (map-set learning-sessions
      { session-id: session-id }
      {
        student: tx-sender,
        tutor: none,
        subject: subject,
        details: details,
        topic: topic,
        payment: payment,
        status: status-available,
        posted-at: current-height,
        finished-at: none
      }
    )
    
    ;; Store locked payment
    (map-set locked-payments
      { session-id: session-id }
      { amount: payment }
    )
    
    ;; Increment counter
    (var-set session-counter session-id)
    
    (ok session-id)
  )
)

;; Register as a tutor
(define-public (register-tutor
  (display-name (string-ascii 50))
  (expertise (string-ascii 200)))
  (begin
    (asserts! (is-none (map-get? tutor-profiles { tutor: tx-sender })) err-already-exists)
    
    (map-set tutor-profiles
      { tutor: tx-sender }
      {
        display-name: display-name,
        expertise: expertise,
        score: u0,
        sessions-taught: u0,
        available: true
      }
    )
    (ok true)
  )
)

;; Submit a teaching proposal
(define-public (submit-proposal
  (session-id uint)
  (proposed-fee uint)
  (introduction (string-ascii 300)))
  (let
    (
      (session (unwrap! (map-get? learning-sessions { session-id: session-id }) err-not-found))
      (tutor-profile (unwrap! (map-get? tutor-profiles { tutor: tx-sender }) err-unauthorized))
      (current-height stacks-block-height)
    )
    (asserts! (is-eq (get status session) status-available) err-invalid-status)
    (asserts! (get available tutor-profile) err-unauthorized)
    (asserts! (> proposed-fee u0) err-invalid-amount)
    
    (map-set session-proposals
      { session-id: session-id, tutor: tx-sender }
      {
        proposed-fee: proposed-fee,
        introduction: introduction,
        submitted-at: current-height
      }
    )
    (ok true)
  )
)

;; Book a tutor for the session
(define-public (book-tutor (session-id uint) (tutor principal))
  (let
    (
      (session (unwrap! (map-get? learning-sessions { session-id: session-id }) err-not-found))
      (proposal (unwrap! (map-get? session-proposals { session-id: session-id, tutor: tutor }) err-not-found))
    )
    (asserts! (is-eq (get student session) tx-sender) err-unauthorized)
    (asserts! (is-eq (get status session) status-available) err-invalid-status)
    
    (map-set learning-sessions
      { session-id: session-id }
      (merge session {
        tutor: (some tutor),
        status: status-booked
      })
    )
    (ok true)
  )
)

;; Begin teaching session
(define-public (begin-session (session-id uint))
  (let
    (
      (session (unwrap! (map-get? learning-sessions { session-id: session-id }) err-not-found))
    )
    (asserts! (is-eq (some tx-sender) (get tutor session)) err-unauthorized)
    (asserts! (is-eq (get status session) status-booked) err-invalid-status)
    
    (map-set learning-sessions
      { session-id: session-id }
      (merge session { status: status-ongoing })
    )
    (ok true)
  )
)

;; Mark session as finished
(define-public (finish-session (session-id uint))
  (let
    (
      (session (unwrap! (map-get? learning-sessions { session-id: session-id }) err-not-found))
      (current-height stacks-block-height)
    )
    (asserts! (is-eq (some tx-sender) (get tutor session)) err-unauthorized)
    (asserts! (is-eq (get status session) status-ongoing) err-invalid-status)
    
    (map-set learning-sessions
      { session-id: session-id }
      (merge session {
        status: status-finished,
        finished-at: (some current-height)
      })
    )
    (ok true)
  )
)

;; Distribute payment to tutor
(define-public (distribute-payment (session-id uint))
  (let
    (
      (session (unwrap! (map-get? learning-sessions { session-id: session-id }) err-not-found))
      (locked (get-locked-payment session-id))
      (tutor (unwrap! (get tutor session) err-not-found))
      (commission (/ (* locked (var-get commission-rate)) u100))
      (tutor-earnings (- locked commission))
      (tutor-profile (unwrap! (map-get? tutor-profiles { tutor: tutor }) err-not-found))
    )
    (asserts! (is-eq (get student session) tx-sender) err-unauthorized)
    (asserts! (is-eq (get status session) status-finished) err-invalid-status)
    (asserts! (> locked u0) err-insufficient-funds)
    
    ;; Transfer earnings to tutor
    (try! (as-contract (stx-transfer? tutor-earnings tx-sender tutor)))
    
    ;; Transfer commission to contract owner
    (try! (as-contract (stx-transfer? commission tx-sender contract-owner)))
    
    ;; Update tutor stats
    (map-set tutor-profiles
      { tutor: tutor }
      (merge tutor-profile {
        sessions-taught: (+ (get sessions-taught tutor-profile) u1)
      })
    )
    
    ;; Clear locked payment
    (map-delete locked-payments { session-id: session-id })
    
    (ok true)
  )
)

;; Withdraw a session request (only if not booked)
(define-public (withdraw-session (session-id uint))
  (let
    (
      (session (unwrap! (map-get? learning-sessions { session-id: session-id }) err-not-found))
      (locked (get-locked-payment session-id))
    )
    (asserts! (is-eq (get student session) tx-sender) err-unauthorized)
    (asserts! (is-eq (get status session) status-available) err-invalid-status)
    
    ;; Refund locked payment to student
    (try! (as-contract (stx-transfer? locked tx-sender (get student session))))
    
    ;; Update session status
    (map-set learning-sessions
      { session-id: session-id }
      (merge session { status: status-withdrawn })
    )
    
    ;; Clear locked payment
    (map-delete locked-payments { session-id: session-id })
    
    (ok true)
  )
)

;; Rate tutor after session
(define-public (rate-tutor (tutor principal) (score uint))
  (let
    (
      (tutor-profile (unwrap! (map-get? tutor-profiles { tutor: tutor }) err-not-found))
      (current-score (get score tutor-profile))
      (sessions-taught (get sessions-taught tutor-profile))
      (new-score (if (is-eq current-score u0)
                     score
                     (/ (+ (* current-score sessions-taught) score) (+ sessions-taught u1))))
    )
    (asserts! (<= score u5) err-invalid-amount)
    (asserts! (> score u0) err-invalid-amount)
    
    (map-set tutor-profiles
      { tutor: tutor }
      (merge tutor-profile { score: new-score })
    )
    (ok true)
  )
)

;; Admin function to update commission rate
(define-public (set-commission-rate (new-rate uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-rate u20) err-invalid-amount) ;; Max 20% commission
    (var-set commission-rate new-rate)
    (ok true)
  )
)