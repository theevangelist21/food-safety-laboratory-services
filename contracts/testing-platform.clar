;; Testing Platform for Food Safety Laboratory
;; Manages sample collection, analytical testing, result reporting, and consultation services

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-status (err u103))

;; Data Variables
(define-data-var sample-counter uint u0)
(define-data-var test-counter uint u0)

;; Data Maps
(define-map samples
  { sample-id: uint }
  {
    client: principal,
    sample-type: (string-ascii 50),
    collection-date: uint,
    collector: principal,
    location: (string-ascii 100),
    status: (string-ascii 20)
  }
)

(define-map tests
  { test-id: uint }
  {
    sample-id: uint,
    test-type: (string-ascii 50),
    methodology: (string-ascii 100),
    started-date: uint,
    completed-date: (optional uint),
    technician: principal,
    status: (string-ascii 20)
  }
)

(define-map test-results
  { test-id: uint }
  {
    result-value: (string-ascii 100),
    unit-of-measure: (string-ascii 20),
    pass-fail: bool,
    reported-date: uint,
    reviewer: principal,
    notes: (string-ascii 300)
  }
)

(define-map consultations
  { sample-id: uint }
  {
    consultant: principal,
    consultation-date: uint,
    findings: (string-ascii 500),
    recommendations: (string-ascii 500),
    follow-up-required: bool
  }
)

;; Public Functions

(define-public (register-sample (sample-type (string-ascii 50)) (location (string-ascii 100)))
  (let
    (
      (sample-id (+ (var-get sample-counter) u1))
    )
    (map-set samples
      { sample-id: sample-id }
      {
        client: tx-sender,
        sample-type: sample-type,
        collection-date: stacks-block-height,
        collector: tx-sender,
        location: location,
        status: "collected"
      }
    )
    (var-set sample-counter sample-id)
    (ok sample-id)
  )
)

(define-public (start-test (sample-id uint) (test-type (string-ascii 50)) (methodology (string-ascii 100)))
  (let
    (
      (test-id (+ (var-get test-counter) u1))
      (sample (map-get? samples { sample-id: sample-id }))
    )
    (asserts! (is-some sample) err-not-found)
    (map-set tests
      { test-id: test-id }
      {
        sample-id: sample-id,
        test-type: test-type,
        methodology: methodology,
        started-date: stacks-block-height,
        completed-date: none,
        technician: tx-sender,
        status: "in-progress"
      }
    )
    (map-set samples
      { sample-id: sample-id }
      (merge (unwrap-panic sample) { status: "testing" })
    )
    (var-set test-counter test-id)
    (ok test-id)
  )
)

(define-public (report-result (test-id uint) (result-value (string-ascii 100)) (unit-of-measure (string-ascii 20)) (pass-fail bool) (notes (string-ascii 300)))
  (let
    (
      (test (map-get? tests { test-id: test-id }))
    )
    (asserts! (is-some test) err-not-found)
    (asserts! (is-eq (get technician (unwrap-panic test)) tx-sender) err-unauthorized)
    (map-set test-results
      { test-id: test-id }
      {
        result-value: result-value,
        unit-of-measure: unit-of-measure,
        pass-fail: pass-fail,
        reported-date: stacks-block-height,
        reviewer: tx-sender,
        notes: notes
      }
    )
    (map-set tests
      { test-id: test-id }
      (merge (unwrap-panic test) 
        { 
          completed-date: (some stacks-block-height),
          status: "completed"
        }
      )
    )
    (ok true)
  )
)

(define-public (add-consultation (sample-id uint) (findings (string-ascii 500)) (recommendations (string-ascii 500)) (follow-up-required bool))
  (let
    (
      (sample (map-get? samples { sample-id: sample-id }))
    )
    (asserts! (is-some sample) err-not-found)
    (map-set consultations
      { sample-id: sample-id }
      {
        consultant: tx-sender,
        consultation-date: stacks-block-height,
        findings: findings,
        recommendations: recommendations,
        follow-up-required: follow-up-required
      }
    )
    (ok true)
  )
)

(define-public (update-sample-status (sample-id uint) (new-status (string-ascii 20)))
  (let
    (
      (sample (map-get? samples { sample-id: sample-id }))
    )
    (asserts! (is-some sample) err-not-found)
    (map-set samples
      { sample-id: sample-id }
      (merge (unwrap-panic sample) { status: new-status })
    )
    (ok true)
  )
)

;; Read-Only Functions

(define-read-only (get-sample (sample-id uint))
  (ok (map-get? samples { sample-id: sample-id }))
)

(define-read-only (get-test (test-id uint))
  (ok (map-get? tests { test-id: test-id }))
)

(define-read-only (get-test-result (test-id uint))
  (ok (map-get? test-results { test-id: test-id }))
)

(define-read-only (get-consultation (sample-id uint))
  (ok (map-get? consultations { sample-id: sample-id }))
)

(define-read-only (get-sample-count)
  (ok (var-get sample-counter))
)

(define-read-only (get-test-count)
  (ok (var-get test-counter))
)
