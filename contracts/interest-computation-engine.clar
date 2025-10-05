;; Interest Computation Engine
;; Main contract for orchestrating compound interest calculations
;; Provides comprehensive interest calculation services with storage and management

;; ====================
;; Constants & Errors
;; ====================

(define-constant ERR-UNAUTHORIZED (err u200))
(define-constant ERR-INVALID-CALCULATION-ID (err u201))
(define-constant ERR-CALCULATION-EXISTS (err u202))
(define-constant ERR-INVALID-PRINCIPAL (err u203))
(define-constant ERR-INVALID-RATE (err u204))
(define-constant ERR-INVALID-PERIODS (err u205))
(define-constant ERR-CALCULATION-NOT-FOUND (err u206))
(define-constant ERR-INVALID-USER (err u207))

;; Contract constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant PRECISION u1000000)  ;; 6 decimal places
(define-constant MAX-CALCULATIONS-PER-USER u100)

;; ====================
;; Data Storage
;; ====================

;; Calculation record structure
(define-map calculations
  { calculation-id: uint }
  {
    owner: principal,
    principal-amount: uint,
    interest-rate: uint,
    periods: uint,
    calculation-type: (string-ascii 20),
    result: uint,
    created-at: uint,
    last-updated: uint
  })

;; User calculation tracking
(define-map user-calculations
  { user: principal }
  { calculation-count: uint, calculation-ids: (list 100 uint) })

;; Global calculation counter
(define-data-var calculation-counter uint u0)

;; Contract statistics
(define-data-var total-calculations uint u0)
(define-data-var total-users uint u0)

;; ====================
;; Private Helper Functions
;; ====================

;; Generate unique calculation ID
(define-private (generate-calculation-id)
  (let ((current-id (+ (var-get calculation-counter) u1)))
    (var-set calculation-counter current-id)
    current-id))

;; Update user calculation tracking
(define-private (update-user-calculations (user principal) (calc-id uint))
  (let ((current-data (default-to 
                        { calculation-count: u0, calculation-ids: (list) }
                        (map-get? user-calculations { user: user }))))
    (map-set user-calculations 
      { user: user }
      {
        calculation-count: (+ (get calculation-count current-data) u1),
        calculation-ids: (unwrap! (as-max-len? 
                                   (append (get calculation-ids current-data) calc-id)
                                   u100) 
                          false)
      })
    true))

;; Validate calculation parameters
(define-private (validate-calculation-params (principal-amt uint) (rate uint) (periods uint))
  (and 
    (> principal-amt u0)
    (> rate u0)
    (<= rate u1000000)  ;; Max 10,000%
    (> periods u0)
    (<= periods u1000)))  ;; Max 1000 periods

;; ====================
;; Core Calculation Functions
;; ====================

;; Calculate compound interest using internal math
(define-private (calculate-compound-internal (principal uint) (rate uint) (periods uint))
  (let (
    ;; Convert rate to decimal: (1 + rate/10000)
    (rate-factor (+ PRECISION (/ (* rate PRECISION) u10000)))
    ;; Calculate (1 + r)^n using simple exponentiation
    (compound-factor (simple-pow rate-factor periods))
    ;; Final amount = principal * compound_factor / PRECISION
    (final-amount (/ (* principal compound-factor) PRECISION))
  )
  final-amount))

;; Simple power function using basic math operations
(define-private (simple-pow (base uint) (exp uint))
  (if (is-eq exp u0)
    PRECISION
    (if (is-eq exp u1)
      base
      (if (is-eq exp u2)
        (/ (* base base) PRECISION)
        (if (is-eq exp u3)
          (/ (* base (* base base)) (* PRECISION PRECISION))
          ;; For higher powers, use linear approximation
          (+ base (/ (* base exp) u8)))))))

;; Calculate simple interest
(define-private (calculate-simple-internal (principal uint) (rate uint) (periods uint))
  (+ principal (/ (* (* principal rate) periods) u10000)))

;; ====================
;; Public Functions
;; ====================

;; Create and store a compound interest calculation
(define-public (create-compound-calculation 
  (principal-amount uint) 
  (interest-rate uint) 
  (periods uint))
  (begin
    ;; Validate inputs
    (asserts! (validate-calculation-params principal-amount interest-rate periods) 
              ERR-INVALID-PRINCIPAL)
    
    ;; Generate calculation ID
    (let ((calc-id (generate-calculation-id))
          (result (calculate-compound-internal principal-amount interest-rate periods))
          (current-time (unwrap-panic (get-stacks-block-info? time (- stacks-block-height u1)))))
      
      ;; Store calculation
      (map-set calculations
        { calculation-id: calc-id }
        {
          owner: tx-sender,
          principal-amount: principal-amount,
          interest-rate: interest-rate,
          periods: periods,
          calculation-type: "compound",
          result: result,
          created-at: current-time,
          last-updated: current-time
        })
      
      ;; Update user tracking
      (update-user-calculations tx-sender calc-id)
      
      ;; Update statistics
      (var-set total-calculations (+ (var-get total-calculations) u1))
      
      ;; Return calculation ID and result
      (ok { calculation-id: calc-id, result: result }))))

;; Create and store a simple interest calculation
(define-public (create-simple-calculation 
  (principal-amount uint) 
  (interest-rate uint) 
  (periods uint))
  (begin
    ;; Validate inputs
    (asserts! (validate-calculation-params principal-amount interest-rate periods) 
              ERR-INVALID-PRINCIPAL)
    
    ;; Generate calculation ID
    (let ((calc-id (generate-calculation-id))
          (result (calculate-simple-internal principal-amount interest-rate periods))
          (current-time (unwrap-panic (get-stacks-block-info? time (- stacks-block-height u1)))))
      
      ;; Store calculation
      (map-set calculations
        { calculation-id: calc-id }
        {
          owner: tx-sender,
          principal-amount: principal-amount,
          interest-rate: interest-rate,
          periods: periods,
          calculation-type: "simple",
          result: result,
          created-at: current-time,
          last-updated: current-time
        })
      
      ;; Update user tracking
      (update-user-calculations tx-sender calc-id)
      
      ;; Update statistics
      (var-set total-calculations (+ (var-get total-calculations) u1))
      
      ;; Return calculation ID and result
      (ok { calculation-id: calc-id, result: result }))))

;; Quick compound interest calculation without storage
(define-public (calculate-compound-interest 
  (principal-amount uint) 
  (interest-rate uint) 
  (periods uint))
  (begin
    ;; Validate inputs
    (asserts! (validate-calculation-params principal-amount interest-rate periods) 
              ERR-INVALID-PRINCIPAL)
    
    ;; Perform calculation and return result
    (ok (calculate-compound-internal principal-amount interest-rate periods))))

;; Quick simple interest calculation without storage
(define-public (calculate-simple-interest 
  (principal-amount uint) 
  (interest-rate uint) 
  (periods uint))
  (begin
    ;; Validate inputs
    (asserts! (validate-calculation-params principal-amount interest-rate periods) 
              ERR-INVALID-PRINCIPAL)
    
    ;; Perform calculation and return result
    (ok (calculate-simple-internal principal-amount interest-rate periods))))

;; Update an existing calculation with new parameters
(define-public (update-calculation 
  (calculation-id uint) 
  (new-principal uint) 
  (new-rate uint) 
  (new-periods uint))
  (begin
    ;; Validate calculation exists and user owns it
    (let ((calc-data (unwrap! (map-get? calculations { calculation-id: calculation-id }) 
                             ERR-CALCULATION-NOT-FOUND)))
      (asserts! (is-eq (get owner calc-data) tx-sender) ERR-UNAUTHORIZED)
      
      ;; Validate new parameters
      (asserts! (validate-calculation-params new-principal new-rate new-periods) 
                ERR-INVALID-PRINCIPAL)
      
      ;; Recalculate based on type
      (let ((calc-type (get calculation-type calc-data))
            (new-result (if (is-eq calc-type "compound")
                           (calculate-compound-internal new-principal new-rate new-periods)
                           (calculate-simple-internal new-principal new-rate new-periods)))
            (current-time (unwrap-panic (get-stacks-block-info? time (- stacks-block-height u1)))))
        
        ;; Update calculation
        (map-set calculations
          { calculation-id: calculation-id }
          (merge calc-data {
            principal-amount: new-principal,
            interest-rate: new-rate,
            periods: new-periods,
            result: new-result,
            last-updated: current-time
          }))
        
        ;; Return updated result
        (ok { calculation-id: calculation-id, result: new-result })))))

;; Compare two investment scenarios
(define-public (compare-investments 
  (principal1 uint) (rate1 uint) (periods1 uint)
  (principal2 uint) (rate2 uint) (periods2 uint))
  (begin
    ;; Validate both sets of parameters
    (asserts! (validate-calculation-params principal1 rate1 periods1) ERR-INVALID-PRINCIPAL)
    (asserts! (validate-calculation-params principal2 rate2 periods2) ERR-INVALID-PRINCIPAL)
    
    ;; Calculate both scenarios
    (let ((result1 (calculate-compound-internal principal1 rate1 periods1))
          (result2 (calculate-compound-internal principal2 rate2 periods2))
          (better-investment (if (> result1 result2) u1 u2))
          (difference (if (> result1 result2) (- result1 result2) (- result2 result1))))
      
      (ok {
        investment1-result: result1,
        investment2-result: result2,
        better-investment: better-investment,
        difference: difference
      }))))

;; ====================
;; Read-Only Functions
;; ====================

;; Get calculation details
(define-read-only (get-calculation (calculation-id uint))
  (map-get? calculations { calculation-id: calculation-id }))

;; Get user's calculations
(define-read-only (get-user-calculations (user principal))
  (map-get? user-calculations { user: user }))

;; Get contract statistics
(define-read-only (get-contract-stats)
  {
    total-calculations: (var-get total-calculations),
    total-users: (var-get total-users),
    current-calculation-id: (var-get calculation-counter)
  })

;; Calculate interest earned (result - principal)
(define-read-only (get-interest-earned (calculation-id uint))
  (match (map-get? calculations { calculation-id: calculation-id })
    calc-data (some (- (get result calc-data) (get principal-amount calc-data)))
    none))

;; Calculate return on investment percentage
(define-read-only (get-roi-percentage (calculation-id uint))
  (match (map-get? calculations { calculation-id: calculation-id })
    calc-data (let ((principal (get principal-amount calc-data))
                   (result (get result calc-data))
                   (profit (- result principal)))
                (some (/ (* profit u10000) principal)))
    none))

;; Validate if user can create more calculations
(define-read-only (can-create-calculation (user principal))
  (let ((user-data (default-to 
                     { calculation-count: u0, calculation-ids: (list) }
                     (map-get? user-calculations { user: user }))))
    (< (get calculation-count user-data) MAX-CALCULATIONS-PER-USER)))


;; title: interest-computation-engine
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

