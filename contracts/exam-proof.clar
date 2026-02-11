;; ExamProof - On-Chain Exam Verification System
;; Prevents exam fraud through immutable, verifiable proof of exam administration and grading

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-exam-not-found (err u102))
(define-constant err-exam-inactive (err u103))
(define-constant err-already-registered (err u104))
(define-constant err-not-registered (err u105))
(define-constant err-already-submitted (err u106))
(define-constant err-submission-deadline-passed (err u107))
(define-constant err-not-grader (err u108))
(define-constant err-already-graded (err u109))
(define-constant err-no-submission-found (err u110))
(define-constant err-invalid-score (err u111))
(define-constant err-exam-not-passed (err u112))
(define-constant err-certificate-exists (err u113))
(define-constant err-invalid-exam-data (err u114))
(define-constant err-max-attempts-reached (err u115))

;; Data Variables
(define-data-var exam-counter uint u0)
(define-data-var certificate-counter uint u0)

;; Data Maps

;; Exam information
(define-map exams
  { exam-id: uint }
  {
    creator: principal,
    title: (string-ascii 100),
    description: (string-ascii 500),
    duration-minutes: uint,
    passing-score: uint,
    max-score: uint,
    created-at: uint,
    deadline: uint,
    is-active: bool,
    max-attempts: uint,
    total-registered: uint,
    total-submitted: uint
  }
)

;; Authorized graders for each exam
(define-map exam-graders
  { exam-id: uint, grader: principal }
  { authorized: bool, added-at: uint }
)

;; Student registrations
(define-map registrations
  { exam-id: uint, student: principal }
  {
    registered-at: uint,
    is-eligible: bool,
    attempt-count: uint
  }
)

;; Exam submissions
(define-map submissions
  { exam-id: uint, student: principal, attempt: uint }
  {
    submission-hash: (buff 32),
    submitted-at: uint,
    submission-data: (string-ascii 1000),
    is-valid: bool
  }
)

;; Grades
(define-map grades
  { exam-id: uint, student: principal }
  {
    score: uint,
    graded-by: principal,
    graded-at: uint,
    passed: bool,
    feedback: (string-ascii 500)
  }
)

;; Certificates
(define-map certificates
  { certificate-id: uint }
  {
    exam-id: uint,
    student: principal,
    score: uint,
    issued-by: principal,
    issued-at: uint,
    certificate-hash: (buff 32)
  }
)

;; Certificate lookup by student and exam
(define-map student-certificates
  { exam-id: uint, student: principal }
  { certificate-id: uint }
)

;; Administrative Functions

;; Create a new exam
(define-public (create-exam
    (title (string-ascii 100))
    (description (string-ascii 500))
    (duration-minutes uint)
    (passing-score uint)
    (max-score uint)
    (deadline uint)
    (max-attempts uint)
  )
  (let
    (
      (exam-id (+ (var-get exam-counter) u1))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> max-score u0) err-invalid-exam-data)
    (asserts! (<= passing-score max-score) err-invalid-exam-data)
    (asserts! (> deadline stacks-block-height) err-invalid-exam-data)
    (asserts! (> max-attempts u0) err-invalid-exam-data)
    
    (map-set exams
      { exam-id: exam-id }
      {
        creator: tx-sender,
        title: title,
        description: description,
        duration-minutes: duration-minutes,
        passing-score: passing-score,
        max-score: max-score,
        created-at: stacks-block-height,
        deadline: deadline,
        is-active: true,
        max-attempts: max-attempts,
        total-registered: u0,
        total-submitted: u0
      }
    )
    
    ;; Add creator as default grader
    (map-set exam-graders
      { exam-id: exam-id, grader: tx-sender }
      { authorized: true, added-at: stacks-block-height }
    )
    
    (var-set exam-counter exam-id)
    (ok exam-id)
  )
)

;; Update exam status
(define-public (update-exam-status (exam-id uint) (is-active bool))
  (let
    (
      (exam (unwrap! (map-get? exams { exam-id: exam-id }) err-exam-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set exams
      { exam-id: exam-id }
      (merge exam { is-active: is-active })
    )
    (ok true)
  )
)

;; Add authorized grader
(define-public (add-grader (exam-id uint) (grader principal))
  (let
    (
      (exam (unwrap! (map-get? exams { exam-id: exam-id }) err-exam-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set exam-graders
      { exam-id: exam-id, grader: grader }
      { authorized: true, added-at: stacks-block-height }
    )
    (ok true)
  )
)

;; Remove grader authorization
(define-public (remove-grader (exam-id uint) (grader principal))
  (let
    (
      (exam (unwrap! (map-get? exams { exam-id: exam-id }) err-exam-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-delete exam-graders { exam-id: exam-id, grader: grader })
    (ok true)
  )
)

;; Student Functions

;; Register for an exam
(define-public (register-for-exam (exam-id uint))
  (let
    (
      (exam (unwrap! (map-get? exams { exam-id: exam-id }) err-exam-not-found))
      (existing-registration (map-get? registrations { exam-id: exam-id, student: tx-sender }))
    )
    (asserts! (get is-active exam) err-exam-inactive)
    (asserts! (is-none existing-registration) err-already-registered)
    (asserts! (< stacks-block-height (get deadline exam)) err-submission-deadline-passed)
    
    (map-set registrations
      { exam-id: exam-id, student: tx-sender }
      {
        registered-at: stacks-block-height,
        is-eligible: true,
        attempt-count: u0
      }
    )
    
    ;; Update total registered count
    (map-set exams
      { exam-id: exam-id }
      (merge exam { total-registered: (+ (get total-registered exam) u1) })
    )
    
    (ok true)
  )
)

;; Submit exam
(define-public (submit-exam
    (exam-id uint)
    (submission-hash (buff 32))
    (submission-data (string-ascii 1000))
  )
  (let
    (
      (exam (unwrap! (map-get? exams { exam-id: exam-id }) err-exam-not-found))
      (registration (unwrap! (map-get? registrations { exam-id: exam-id, student: tx-sender }) err-not-registered))
      (current-attempt (+ (get attempt-count registration) u1))
    )
    (asserts! (get is-active exam) err-exam-inactive)
    (asserts! (get is-eligible registration) err-not-authorized)
    (asserts! (< stacks-block-height (get deadline exam)) err-submission-deadline-passed)
    (asserts! (<= current-attempt (get max-attempts exam)) err-max-attempts-reached)
    
    ;; Record submission
    (map-set submissions
      { exam-id: exam-id, student: tx-sender, attempt: current-attempt }
      {
        submission-hash: submission-hash,
        submitted-at: stacks-block-height,
        submission-data: submission-data,
        is-valid: true
      }
    )
    
    ;; Update attempt count
    (map-set registrations
      { exam-id: exam-id, student: tx-sender }
      (merge registration { attempt-count: current-attempt })
    )
    
    ;; Update total submitted count (only on first attempt)
    (if (is-eq current-attempt u1)
      (map-set exams
        { exam-id: exam-id }
        (merge exam { total-submitted: (+ (get total-submitted exam) u1) })
      )
      true
    )
    
    (ok current-attempt)
  )
)

;; Grading Functions

;; Submit grade
(define-public (submit-grade
    (exam-id uint)
    (student principal)
    (score uint)
    (feedback (string-ascii 500))
  )
  (let
    (
      (exam (unwrap! (map-get? exams { exam-id: exam-id }) err-exam-not-found))
      (grader-auth (unwrap! (map-get? exam-graders { exam-id: exam-id, grader: tx-sender }) err-not-grader))
      (registration (unwrap! (map-get? registrations { exam-id: exam-id, student: student }) err-not-registered))
      (existing-grade (map-get? grades { exam-id: exam-id, student: student }))
      (passed (>= score (get passing-score exam)))
    )
    (asserts! (get authorized grader-auth) err-not-grader)
    (asserts! (> (get attempt-count registration) u0) err-no-submission-found)
    (asserts! (is-none existing-grade) err-already-graded)
    (asserts! (<= score (get max-score exam)) err-invalid-score)
    
    (map-set grades
      { exam-id: exam-id, student: student }
      {
        score: score,
        graded-by: tx-sender,
        graded-at: stacks-block-height,
        passed: passed,
        feedback: feedback
      }
    )
    
    (ok passed)
  )
)

;; Issue certificate
(define-public (issue-certificate
    (exam-id uint)
    (student principal)
    (certificate-hash (buff 32))
  )
  (let
    (
      (exam (unwrap! (map-get? exams { exam-id: exam-id }) err-exam-not-found))
      (grade (unwrap! (map-get? grades { exam-id: exam-id, student: student }) err-no-submission-found))
      (existing-cert (map-get? student-certificates { exam-id: exam-id, student: student }))
      (cert-id (+ (var-get certificate-counter) u1))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (get passed grade) err-exam-not-passed)
    (asserts! (is-none existing-cert) err-certificate-exists)
    
    (map-set certificates
      { certificate-id: cert-id }
      {
        exam-id: exam-id,
        student: student,
        score: (get score grade),
        issued-by: tx-sender,
        issued-at: stacks-block-height,
        certificate-hash: certificate-hash
      }
    )
    
    (map-set student-certificates
      { exam-id: exam-id, student: student }
      { certificate-id: cert-id }
    )
    
    (var-set certificate-counter cert-id)
    (ok cert-id)
  )
)

;; Read-only Functions

;; Get exam details
(define-read-only (get-exam (exam-id uint))
  (ok (unwrap! (map-get? exams { exam-id: exam-id }) err-exam-not-found))
)

;; Get registration status
(define-read-only (get-registration (exam-id uint) (student principal))
  (ok (unwrap! (map-get? registrations { exam-id: exam-id, student: student }) err-not-registered))
)

;; Get submission
(define-read-only (get-submission (exam-id uint) (student principal) (attempt uint))
  (ok (unwrap! (map-get? submissions { exam-id: exam-id, student: student, attempt: attempt }) err-no-submission-found))
)

;; Get grade
(define-read-only (get-grade (exam-id uint) (student principal))
  (ok (unwrap! (map-get? grades { exam-id: exam-id, student: student }) err-no-submission-found))
)

;; Get certificate by ID
(define-read-only (get-certificate (certificate-id uint))
  (map-get? certificates { certificate-id: certificate-id })
)

;; Get certificate by student and exam
(define-read-only (get-student-certificate (exam-id uint) (student principal))
  (match (map-get? student-certificates { exam-id: exam-id, student: student })
    cert-ref (map-get? certificates { certificate-id: (get certificate-id cert-ref) })
    none
  )
)

;; Check if grader is authorized
(define-read-only (is-authorized-grader (exam-id uint) (grader principal))
  (match (map-get? exam-graders { exam-id: exam-id, grader: grader })
    auth-data (get authorized auth-data)
    false
  )
)

;; Get exam counter
(define-read-only (get-exam-count)
  (ok (var-get exam-counter))
)

;; Get certificate counter
(define-read-only (get-certificate-count)
  (ok (var-get certificate-counter))
)

;; Verify submission authenticity
(define-read-only (verify-submission (exam-id uint) (student principal) (attempt uint) (expected-hash (buff 32)))
  (match (map-get? submissions { exam-id: exam-id, student: student, attempt: attempt })
    submission (ok (is-eq (get submission-hash submission) expected-hash))
    err-no-submission-found
  )
)

;; Get exam statistics
(define-read-only (get-exam-stats (exam-id uint))
  (match (map-get? exams { exam-id: exam-id })
    exam (ok {
      total-registered: (get total-registered exam),
      total-submitted: (get total-submitted exam),
      is-active: (get is-active exam),
      deadline-passed: (>= stacks-block-height (get deadline exam))
    })
    err-exam-not-found
  )
)

;; Check student eligibility
(define-read-only (check-eligibility (exam-id uint) (student principal))
  (match (map-get? registrations { exam-id: exam-id, student: student })
    reg (ok {
      is-eligible: (get is-eligible reg),
      attempts-used: (get attempt-count reg),
      registered-at: (get registered-at reg)
    })
    err-not-registered
  )
)

;; title: exam-proof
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

