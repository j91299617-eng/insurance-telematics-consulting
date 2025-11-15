
(define-constant ERR_UNAUTHORIZED u401)
(define-constant ERR_INVALID_DEVICE u402)
(define-constant ERR_PROGRAM_NOT_FOUND u403)
(define-constant ERR_INVALID_METRIC u404)
(define-constant ERR_INSUFFICIENT_DATA u405)

(define-map insurance-programs
  { program-id: uint }
  {
    operator: principal,
    device-type: (string-ascii 50),
    name: (string-ascii 100),
    status: (string-ascii 20),
    participants: uint,
    avg-discount-rate: uint,
    total-data-points: uint,
    created-at: uint
  }
)

(define-map pricing-models
  { program-id: uint }
  {
    base-premium: uint,
    discount-percentage: uint,
    behavior-factor: uint,
    safety-multiplier: uint
  }
)

(define-map participant-data
  { program-id: uint, participant: principal }
  {
    enrolled: bool,
    total-miles: uint,
    safe-events: uint,
    risk-events: uint,
    current-discount: uint,
    last-updated: uint
  }
)

(define-data-var next-program-id uint u1)
(define-data-var total-programs-active uint u0)

(define-public (create-program
  (device-type (string-ascii 50))
  (name (string-ascii 100))
  (base-premium uint)
  (discount-pct uint))
  (if (and (> base-premium u0) (< discount-pct u101))
    (let ((program-id (var-get next-program-id)))
      (begin
        (map-set insurance-programs
          { program-id: program-id }
          {
            operator: tx-sender,
            device-type: device-type,
            name: name,
            status: "active",
            participants: u0,
            avg-discount-rate: u0,
            total-data-points: u0,
            created-at: burn-block-height
          }
        )
        (map-set pricing-models
          { program-id: program-id }
          {
            base-premium: base-premium,
            discount-percentage: discount-pct,
            behavior-factor: u50,
            safety-multiplier: u100
          }
        )
        (var-set next-program-id (+ program-id u1))
        (var-set total-programs-active (+ (var-get total-programs-active) u1))
        (ok program-id)
      )
    )
    (err ERR_INVALID_METRIC)
  )
)

(define-public (enroll-participant (program-id uint))
  (match (map-get? insurance-programs { program-id: program-id })
    program (if (is-eq (get status program) "active")
      (begin
        (map-set participant-data
          { program-id: program-id, participant: tx-sender }
          {
            enrolled: true,
            total-miles: u0,
            safe-events: u0,
            risk-events: u0,
            current-discount: u0,
            last-updated: burn-block-height
          }
        )
        (map-set insurance-programs
          { program-id: program-id }
          (merge program { participants: (+ (get participants program) u1) })
        )
        (ok true)
      )
      (err ERR_INVALID_DEVICE)
    )
    (err ERR_PROGRAM_NOT_FOUND)
  )
)

(define-public (record-telemetry
  (program-id uint)
  (miles uint)
  (safe-events uint)
  (risk-events uint))
  (match (map-get? participant-data { program-id: program-id, participant: tx-sender })
    participant-entry (if (get enrolled participant-entry)
      (let ((new-total-miles (+ (get total-miles participant-entry) miles))
            (new-safe-events (+ (get safe-events participant-entry) safe-events))
            (new-risk-events (+ (get risk-events participant-entry) risk-events))
            (total-events (+ (+ safe-events risk-events) u1)))
        (begin
          (map-set participant-data
            { program-id: program-id, participant: tx-sender }
            (merge participant-entry {
              total-miles: new-total-miles,
              safe-events: new-safe-events,
              risk-events: new-risk-events,
              last-updated: burn-block-height
            })
          )
          (ok true)
        )
      )
      (err ERR_UNAUTHORIZED)
    )
    (err ERR_INSUFFICIENT_DATA)
  )
)

(define-public (calculate-discount
  (program-id uint))
  (match (map-get? participant-data { program-id: program-id, participant: tx-sender })
    participant-entry (if (get enrolled participant-entry)
      (match (map-get? pricing-models { program-id: program-id })
        pricing (if (> (get total-miles participant-entry) u0)
          (let ((safe-ratio (/ (get safe-events participant-entry) (+ (get total-miles participant-entry) u1)))
                (calculated-discount (/ (* (get discount-percentage pricing) safe-ratio) u100)))
            (begin
              (map-set participant-data
                { program-id: program-id, participant: tx-sender }
                (merge participant-entry { current-discount: calculated-discount })
              )
              (ok calculated-discount)
            )
          )
          (ok u0)
        )
        (err ERR_PROGRAM_NOT_FOUND)
      )
      (err ERR_UNAUTHORIZED)
    )
    (err ERR_INSUFFICIENT_DATA)
  )
)

(define-public (update-pricing
  (program-id uint)
  (new-discount-pct uint))
  (match (map-get? insurance-programs { program-id: program-id })
    program (if (is-eq (get operator program) tx-sender)
      (if (< new-discount-pct u101)
        (match (map-get? pricing-models { program-id: program-id })
          pricing (begin
            (map-set pricing-models
              { program-id: program-id }
              (merge pricing { discount-percentage: new-discount-pct })
            )
            (ok true)
          )
          (err ERR_PROGRAM_NOT_FOUND)
        )
        (err ERR_INVALID_METRIC)
      )
      (err ERR_UNAUTHORIZED)
    )
    (err ERR_PROGRAM_NOT_FOUND)
  )
)

(define-read-only (get-program (program-id uint))
  (map-get? insurance-programs { program-id: program-id })
)

(define-read-only (get-pricing (program-id uint))
  (map-get? pricing-models { program-id: program-id })
)

(define-read-only (get-participant-data (program-id uint) (participant principal))
  (map-get? participant-data { program-id: program-id, participant: participant })
)

(define-read-only (get-active-programs)
  (var-get total-programs-active)
)

