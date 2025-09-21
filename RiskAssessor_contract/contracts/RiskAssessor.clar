
;; title: RiskAssessor
;; version: 1.0.0
;; summary: Address reputation system for financial risk assessment accuracy scoring
;; description: A smart contract that tracks address reputations, manages risk scores,
;;              and provides financial risk assessment capabilities with accuracy tracking

;; traits
;;

;; token definitions
;;

;; constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_INVALID_SCORE (err u101))
(define-constant ERR_ADDRESS_NOT_FOUND (err u102))
(define-constant ERR_INVALID_ASSESSMENT (err u103))
(define-constant ERR_ALREADY_EXISTS (err u104))

;; Risk levels
(define-constant RISK_VERY_LOW u1)
(define-constant RISK_LOW u2)
(define-constant RISK_MEDIUM u3)
(define-constant RISK_HIGH u4)
(define-constant RISK_VERY_HIGH u5)

;; Score bounds
(define-constant MIN_SCORE u0)
(define-constant MAX_SCORE u100)

;; data vars
(define-data-var contract-admin principal CONTRACT_OWNER)
(define-data-var total-assessments uint u0)
(define-data-var total-addresses uint u0)

;; data maps
;; Main reputation data for each address
(define-map address-reputation
  { address: principal }
  {
    risk-score: uint,           ;; 0-100 risk score (higher = more risky)
    reputation-score: uint,     ;; 0-100 reputation score (higher = better reputation)
    total-assessments: uint,    ;; Number of times this address has been assessed
    accurate-assessments: uint, ;; Number of accurate assessments made by this address
    last-updated: uint,         ;; Block height of last update
    is-verified: bool          ;; Whether the address has been verified by admin
  }
)

;; Historical assessments made by addresses
(define-map assessment-history
  { assessor: principal, target: principal, assessment-id: uint }
  {
    predicted-risk: uint,      ;; Risk level predicted (1-5)
    actual-outcome: (optional uint), ;; Actual outcome (1-5) - set later for accuracy calculation
    timestamp: uint,           ;; Block height when assessment was made
    accuracy-score: (optional uint), ;; Calculated accuracy score (0-100)
    is-validated: bool         ;; Whether the outcome has been validated
  }
)

;; Track assessment IDs for each assessor
(define-map assessor-counters
  { assessor: principal }
  { counter: uint }
)

;; Whitelist for verified assessors
(define-map verified-assessors
  { assessor: principal }
  { verified: bool }
)

;; public functions

;; Initialize or update an address reputation
(define-public (initialize-address (address principal))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-admin)) ERR_UNAUTHORIZED)
    (match (map-get? address-reputation { address: address })
      existing-rep (ok false) ;; Address already exists
      (begin
        (map-set address-reputation
          { address: address }
          {
            risk-score: u50,           ;; Start with neutral risk score
            reputation-score: u50,     ;; Start with neutral reputation
            total-assessments: u0,
            accurate-assessments: u0,
            last-updated: block-height,
            is-verified: false
          }
        )
        (var-set total-addresses (+ (var-get total-addresses) u1))
        (ok true)
      )
    )
  )
)

;; Submit a risk assessment for a target address
(define-public (submit-assessment (target principal) (predicted-risk uint))
  (let (
    (assessor tx-sender)
    (current-counter (default-to u0 (get counter (map-get? assessor-counters { assessor: assessor }))))
    (assessment-id (+ current-counter u1))
  )
    ;; Validate inputs
    (asserts! (and (>= predicted-risk RISK_VERY_LOW) (<= predicted-risk RISK_VERY_HIGH)) ERR_INVALID_ASSESSMENT)
    (asserts! (not (is-eq assessor target)) ERR_INVALID_ASSESSMENT)

    ;; Ensure target address exists in our system
    (asserts! (is-some (map-get? address-reputation { address: target })) ERR_ADDRESS_NOT_FOUND)

    ;; Store the assessment
    (map-set assessment-history
      { assessor: assessor, target: target, assessment-id: assessment-id }
      {
        predicted-risk: predicted-risk,
        actual-outcome: none,
        timestamp: block-height,
        accuracy-score: none,
        is-validated: false
      }
    )

    ;; Update assessor counter
    (map-set assessor-counters
      { assessor: assessor }
      { counter: assessment-id }
    )

    ;; Update total assessments
    (var-set total-assessments (+ (var-get total-assessments) u1))

    (ok assessment-id)
  )
)

;; Validate an assessment outcome (admin only)
(define-public (validate-assessment-outcome
  (assessor principal)
  (target principal)
  (assessment-id uint)
  (actual-outcome uint))
  (let (
    (assessment-key { assessor: assessor, target: target, assessment-id: assessment-id })
    (assessment-data (unwrap! (map-get? assessment-history assessment-key) ERR_ADDRESS_NOT_FOUND))
  )
    ;; Only admin can validate outcomes
    (asserts! (is-eq tx-sender (var-get contract-admin)) ERR_UNAUTHORIZED)

    ;; Validate outcome value
    (asserts! (and (>= actual-outcome RISK_VERY_LOW) (<= actual-outcome RISK_VERY_HIGH)) ERR_INVALID_ASSESSMENT)

    ;; Calculate accuracy score based on prediction vs actual
    (let (
      (predicted (get predicted-risk assessment-data))
      (accuracy (calculate-accuracy-score predicted actual-outcome))
    )
      ;; Update assessment with outcome and accuracy
      (map-set assessment-history assessment-key
        (merge assessment-data {
          actual-outcome: (some actual-outcome),
          accuracy-score: (some accuracy),
          is-validated: true
        })
      )

      ;; Update assessor's reputation based on accuracy
      (update-assessor-reputation assessor accuracy)

      (ok accuracy)
    )
  )
)

;; Update risk score for an address (admin only)
(define-public (update-risk-score (address principal) (new-risk-score uint))
  (let (
    (current-rep (unwrap! (map-get? address-reputation { address: address }) ERR_ADDRESS_NOT_FOUND))
  )
    (asserts! (is-eq tx-sender (var-get contract-admin)) ERR_UNAUTHORIZED)
    (asserts! (and (>= new-risk-score MIN_SCORE) (<= new-risk-score MAX_SCORE)) ERR_INVALID_SCORE)

    (map-set address-reputation
      { address: address }
      (merge current-rep {
        risk-score: new-risk-score,
        last-updated: block-height
      })
    )
    (ok true)
  )
)

;; Verify an address (admin only)
(define-public (verify-address (address principal))
  (let (
    (current-rep (unwrap! (map-get? address-reputation { address: address }) ERR_ADDRESS_NOT_FOUND))
  )
    (asserts! (is-eq tx-sender (var-get contract-admin)) ERR_UNAUTHORIZED)

    (map-set address-reputation
      { address: address }
      (merge current-rep {
        is-verified: true,
        last-updated: block-height
      })
    )
    (ok true)
  )
)

;; Add or remove verified assessor (admin only)
(define-public (set-verified-assessor (assessor principal) (verified bool))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-admin)) ERR_UNAUTHORIZED)
    (map-set verified-assessors { assessor: assessor } { verified: verified })
    (ok true)
  )
)

;; read only functions

;; Get address reputation data
(define-read-only (get-address-reputation (address principal))
  (map-get? address-reputation { address: address })
)

;; Get assessment data
(define-read-only (get-assessment
  (assessor principal)
  (target principal)
  (assessment-id uint))
  (map-get? assessment-history { assessor: assessor, target: target, assessment-id: assessment-id })
)

;; Get assessor's current counter
(define-read-only (get-assessor-counter (assessor principal))
  (default-to u0 (get counter (map-get? assessor-counters { assessor: assessor })))
)

;; Check if assessor is verified
(define-read-only (is-verified-assessor (assessor principal))
  (default-to false (get verified (map-get? verified-assessors { assessor: assessor })))
)

;; Get contract statistics
(define-read-only (get-contract-stats)
  {
    total-assessments: (var-get total-assessments),
    total-addresses: (var-get total-addresses),
    contract-admin: (var-get contract-admin)
  }
)

;; Calculate risk level based on score
(define-read-only (get-risk-level (risk-score uint))
  (if (<= risk-score u20)
    "Very Low"
    (if (<= risk-score u40)
      "Low"
      (if (<= risk-score u60)
        "Medium"
        (if (<= risk-score u80)
          "High"
          "Very High"
        )
      )
    )
  )
)

;; Get address risk assessment summary
(define-read-only (get-risk-assessment (address principal))
  (match (map-get? address-reputation { address: address })
    rep-data (some {
      address: address,
      risk-score: (get risk-score rep-data),
      risk-level: (get-risk-level (get risk-score rep-data)),
      reputation-score: (get reputation-score rep-data),
      is-verified: (get is-verified rep-data),
      last-updated: (get last-updated rep-data)
    })
    none
  )
)

;; private functions

;; Calculate accuracy score based on predicted vs actual outcome
(define-private (calculate-accuracy-score (predicted uint) (actual uint))
  (let (
    (difference (if (>= predicted actual) (- predicted actual) (- actual predicted)))
    (max-difference u4) ;; Maximum possible difference (5 - 1)
  )
    ;; Accuracy = 100 - (difference / max-difference * 100)
    ;; Using integer math: accuracy = 100 - (difference * 100 / max-difference)
    (- u100 (/ (* difference u100) max-difference))
  )
)

;; Update assessor reputation based on assessment accuracy
(define-private (update-assessor-reputation (assessor principal) (accuracy-score uint))
  (let (
    (current-rep (default-to
      {
        risk-score: u50,
        reputation-score: u50,
        total-assessments: u0,
        accurate-assessments: u0,
        last-updated: block-height,
        is-verified: false
      }
      (map-get? address-reputation { address: assessor })
    ))
    (updated-total-assessments (+ (get total-assessments current-rep) u1))
    (updated-accurate-assessments (+ (get accurate-assessments current-rep)
                           (if (>= accuracy-score u70) u1 u0))) ;; Consider 70+ as accurate
    (new-reputation-score (if (> updated-total-assessments u0)
                             (/ (* updated-accurate-assessments u100) updated-total-assessments)
                             u0))
  )
    (map-set address-reputation
      { address: assessor }
      (merge current-rep {
        total-assessments: updated-total-assessments,
        accurate-assessments: updated-accurate-assessments,
        reputation-score: new-reputation-score,
        last-updated: block-height
      })
    )
    true
  )
)
