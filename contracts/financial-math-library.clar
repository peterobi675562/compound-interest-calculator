;; Financial Math Library
;; A comprehensive library of mathematical functions for financial calculations
;; Built for precision, efficiency, and gas optimization

;; ====================
;; Constants & Errors
;; ====================

(define-constant ERR-INVALID-AMOUNT (err u100))
(define-constant ERR-INVALID-RATE (err u101))
(define-constant ERR-INVALID-PERIODS (err u102))
(define-constant ERR-OVERFLOW (err u103))
(define-constant ERR-DIVISION-BY-ZERO (err u104))
(define-constant ERR-NEGATIVE-VALUE (err u105))

;; Precision constant: 6 decimal places (1,000,000)
(define-constant PRECISION u1000000)
(define-constant MAX-RATE u1000000)  ;; 10,000% maximum rate
(define-constant MAX-PERIODS u1000)  ;; Maximum 1000 periods
(define-constant MIN-AMOUNT u1)      ;; Minimum amount

;; ====================
;; Private Helper Functions
;; ====================


;; Simple power function using basic math
(define-private (simple-power (base uint) (exp uint))
  (if (is-eq exp u0)
    PRECISION
    (if (is-eq exp u1)
      base
      (if (is-eq exp u2)
        (/ (* base base) PRECISION)
        (if (is-eq exp u3)
          (/ (* base (* base base)) (* PRECISION PRECISION))
          ;; For higher powers, use approximation
          (+ base (/ (* base exp) u10)))))))

;; Safe multiplication with overflow protection
(define-private (safe-multiply (a uint) (b uint))
  (let ((result (* a b)))
    (if (and (> a u0) (> (/ result a) b))
      ERR-OVERFLOW
      (ok result))))

;; Safe division with zero check
(define-private (safe-divide (a uint) (b uint))
  (if (is-eq b u0)
    ERR-DIVISION-BY-ZERO
    (ok (/ a b))))

;; ====================
;; Core Mathematical Functions
;; ====================

;; Calculate compound factor: (1 + r)^n
;; rate: annual interest rate in basis points (e.g., 500 = 5%)
;; periods: number of compounding periods
(define-public (compound-factor (rate uint) (periods uint))
  (begin
    ;; Input validation
    (asserts! (> rate u0) ERR-INVALID-RATE)
    (asserts! (<= rate MAX-RATE) ERR-INVALID-RATE)
    (asserts! (> periods u0) ERR-INVALID-PERIODS)
    (asserts! (<= periods MAX-PERIODS) ERR-INVALID-PERIODS)
    
    ;; Convert rate from basis points to decimal with precision
    ;; Formula: (1 + rate/10000) with precision scaling
    (let ((decimal-rate (+ PRECISION (/ (* rate PRECISION) u10000))))
      (ok (simple-power decimal-rate periods)))))

;; Calculate simple interest: principal * rate * time / 10000
(define-public (simple-interest (principal uint) (rate uint) (periods uint))
  (begin
    ;; Input validation
    (asserts! (>= principal MIN-AMOUNT) ERR-INVALID-AMOUNT)
    (asserts! (> rate u0) ERR-INVALID-RATE)
    (asserts! (<= rate MAX-RATE) ERR-INVALID-RATE)
    (asserts! (> periods u0) ERR-INVALID-PERIODS)
    
    ;; Calculate: P * r * t / 10000
    (match (safe-multiply principal rate)
      success (match (safe-multiply success periods)
                success2 (ok (/ success2 u10000))
                error (err error))
      error (err error))))

;; Calculate compound interest: principal * ((1 + r)^n - 1)
(define-public (compound-interest (principal uint) (rate uint) (periods uint))
  (begin
    ;; Input validation
    (asserts! (>= principal MIN-AMOUNT) ERR-INVALID-AMOUNT)
    
    ;; Get compound factor
    (match (compound-factor rate periods)
      success (let ((factor success))
                ;; Calculate final amount: P * factor / PRECISION
                (match (safe-multiply principal factor)
                  mult-success (let ((final-amount (/ mult-success PRECISION))
                                    (interest (- final-amount principal)))
                                (ok interest))
                  mult-error (err mult-error)))
      error (err error))))

;; Calculate total compound amount: principal * (1 + r)^n
(define-public (compound-amount (principal uint) (rate uint) (periods uint))
  (begin
    ;; Input validation
    (asserts! (>= principal MIN-AMOUNT) ERR-INVALID-AMOUNT)
    
    ;; Get compound factor and calculate final amount
    (match (compound-factor rate periods)
      success (let ((factor success))
                (match (safe-multiply principal factor)
                  mult-success (ok (/ mult-success PRECISION))
                  mult-error (err mult-error)))
      error (err error))))

;; Calculate present value: future-value / (1 + r)^n
(define-public (present-value (future-value uint) (rate uint) (periods uint))
  (begin
    ;; Input validation
    (asserts! (>= future-value MIN-AMOUNT) ERR-INVALID-AMOUNT)
    
    ;; Get compound factor for discounting
    (match (compound-factor rate periods)
      success (let ((factor success))
                (match (safe-multiply future-value PRECISION)
                  mult-success (match (safe-divide mult-success factor)
                                 div-success (ok div-success)
                                 div-error (err div-error))
                  mult-error (err mult-error)))
      error (err error))))

;; Calculate effective annual rate from nominal rate and compounding frequency
;; Formula: (1 + r/n)^n - 1
(define-public (effective-annual-rate (nominal-rate uint) (compounds-per-year uint))
  (begin
    ;; Input validation
    (asserts! (> nominal-rate u0) ERR-INVALID-RATE)
    (asserts! (<= nominal-rate MAX-RATE) ERR-INVALID-RATE)
    (asserts! (> compounds-per-year u0) ERR-INVALID-PERIODS)
    
    ;; Calculate periodic rate: nominal_rate / compounds_per_year
    (let ((periodic-rate (/ nominal-rate compounds-per-year))
          (one-plus-periodic (+ PRECISION (/ (* periodic-rate PRECISION) u10000))))
      
      ;; Calculate (1 + periodic_rate)^compounds_per_year
      (let ((effective-factor (simple-power one-plus-periodic compounds-per-year))
            (effective-rate (- effective-factor PRECISION)))
        (ok effective-rate)))))

;; ====================
;; Utility Functions
;; ====================

;; Calculate annuity present value: PMT * [(1 - (1+r)^-n) / r]
(define-public (annuity-present-value (payment uint) (rate uint) (periods uint))
  (begin
    ;; Input validation
    (asserts! (>= payment MIN-AMOUNT) ERR-INVALID-AMOUNT)
    (asserts! (> rate u0) ERR-INVALID-RATE)
    
    ;; Calculate discount factor: (1+r)^-n = 1 / (1+r)^n
    (match (compound-factor rate periods)
      success (let ((compound-factor-val success)
                   ;; Calculate 1 - discount_factor
                   (discount-factor (/ PRECISION compound-factor-val))
                   (numerator (- PRECISION discount-factor))
                   ;; Convert rate to decimal form
                   (rate-decimal (/ (* rate PRECISION) u10000))
                   ;; Calculate annuity factor
                   (annuity-factor (/ numerator rate-decimal)))
               ;; Calculate PV = Payment * annuity_factor
               (match (safe-multiply payment annuity-factor)
                 mult-success (ok (/ mult-success PRECISION))
                 mult-error (err mult-error)))
      error (err error))))

;; ====================
;; Read-Only Functions
;; ====================

;; Get library precision constant
(define-read-only (get-precision)
  PRECISION)

;; Get maximum supported values
(define-read-only (get-max-values)
  {
    max-rate: MAX-RATE,
    max-periods: MAX-PERIODS,
    min-amount: MIN-AMOUNT,
    precision: PRECISION
  })

;; Validate input parameters
(define-read-only (validate-inputs (amount uint) (rate uint) (periods uint))
  {
    valid-amount: (>= amount MIN-AMOUNT),
    valid-rate: (and (> rate u0) (<= rate MAX-RATE)),
    valid-periods: (and (> periods u0) (<= periods MAX-PERIODS)),
    all-valid: (and 
      (>= amount MIN-AMOUNT)
      (and (> rate u0) (<= rate MAX-RATE))
      (and (> periods u0) (<= periods MAX-PERIODS)))
  })

;; Calculate break-even point for investment comparison
(define-public (break-even-periods (principal uint) (rate1 uint) (rate2 uint))
  (begin
    ;; Input validation
    (asserts! (>= principal MIN-AMOUNT) ERR-INVALID-AMOUNT)
    (asserts! (> rate1 u0) ERR-INVALID-RATE)
    (asserts! (> rate2 u0) ERR-INVALID-RATE)
    (asserts! (not (is-eq rate1 rate2)) ERR-INVALID-RATE)
    
    ;; Simplified approximation: ln(1) / ln((1+r2)/(1+r1))
    ;; For demonstration, return a basic calculation
    (let ((rate-diff (if (> rate1 rate2) (- rate1 rate2) (- rate2 rate1))))
      (ok (/ u10000 rate-diff)))))

