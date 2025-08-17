;; Event-Driven Lending Observatory - Version 5
;; Observer pattern with comprehensive event notifications and hooks

;; === OBSERVATORY CONFIGURATION ===
(define-constant OBSERVATORY_ADMIN tx-sender)
(define-constant BASE_UNIT u1000000)
(define-constant YEAR_IN_SECONDS u31536000)
(define-constant COMPLETE_UTILIZATION u1000000)

;; === EVENT NOTIFICATION ERRORS ===
(define-constant EVENT_ACCESS_DENIED (err u501))
(define-constant EVENT_INVALID_DATA (err u502))
(define-constant EVENT_INSUFFICIENT_CAPITAL (err u503))
(define-constant EVENT_SECURITY_VIOLATION (err u504))
(define-constant EVENT_SYSTEM_OFFLINE (err u505))
(define-constant EVENT_LIQUIDATION_BLOCKED (err u506))
(define-constant EVENT_PARTICIPANT_UNKNOWN (err u507))
(define-constant EVENT_PROCESS_FAILED (err u508))

;; === OBSERVABLE MARKET STATE ===
(define-data-var observable-liquidity uint u0)
(define-data-var observable-debt uint u0)
(define-data-var liquidity-growth-factor uint BASE_UNIT)
(define-data-var debt-growth-factor uint BASE_UNIT)
(define-data-var last-observation-time uint u0)
(define-data-var system-observation-active bool true)

;; === RATE OBSERVATION PARAMETERS ===
(define-data-var observed-base-rate uint u20000)        ;; 2% base observation
(define-data-var observed-linear-rate uint u100000)     ;; 10% linear observation
(define-data-var observed-exponential-rate uint u600000) ;; 60% exponential observation
(define-data-var observed-efficiency-point uint u800000) ;; 80% efficiency observation

;; === RISK OBSERVATION PARAMETERS ===
(define-data-var observed-health-threshold uint u750000)  ;; 75% health observation
(define-data-var observed-liquidation-bonus uint u100000) ;; 10% bonus observation
(define-data-var observed-treasury-allocation uint u100000) ;; 10% treasury observation

;; === PARTICIPANT OBSERVATION RECORDS ===
(define-map liquidity-provider-observations principal {
  observed-balance: uint,
  growth-factor-snapshot: uint,
  observation-timestamp: uint,
  activity-status: (string-ascii 25),
  notification-events: (list 5 (string-ascii 50))
})

(define-map debt-holder-observations principal {
  observed-debt: uint,
  growth-factor-snapshot: uint,
  observation-timestamp: uint,
  activity-status: (string-ascii 25),
  notification-events: (list 5 (string-ascii 50))
})

(define-map collateral-holder-observations principal {
  observed-collateral: uint,
  last-health-check: uint,
  security-status: (string-ascii 25),
  risk-events: (list 5 (string-ascii 50))
})

;; === MARKET OBSERVATION INTERFACE ===

(define-read-only (observe-market-efficiency)
  (let ((available-liquidity (var-get observable-liquidity))
        (deployed-debt (var-get observable-debt)))
    (if (is-eq available-liquidity u0)
        u0
        (let ((efficiency (/ (* deployed-debt BASE_UNIT) available-liquidity)))
          (if (<= efficiency COMPLETE_UTILIZATION)
              efficiency
              COMPLETE_UTILIZATION)))))

(define-read-only (observe-debt-cost-rate)
  (let ((efficiency-level (observe-market-efficiency))
        (efficiency-benchmark (var-get observed-efficiency-point))
        (base-observation (var-get observed-base-rate))
        (linear-observation (var-get observed-linear-rate))
        (exponential-observation (var-get observed-exponential-rate)))
    (if (<= efficiency-level efficiency-benchmark)
        ;; Efficient range observation
        (+ base-observation 
           (/ (* efficiency-level linear-observation) BASE_UNIT))
        ;; Stress range observation
        (+ (+ base-observation linear-observation)
           (/ (* (- efficiency-level efficiency-benchmark) exponential-observation)
              (- BASE_UNIT efficiency-benchmark))))))

(define-read-only (observe-liquidity-yield-rate)
  (let ((debt-cost (observe-debt-cost-rate))
        (efficiency-level (observe-market-efficiency))
        (treasury-share (var-get observed-treasury-allocation)))
    (/ (* (* debt-cost efficiency-level) (- BASE_UNIT treasury-share))
       (* BASE_UNIT BASE_UNIT))))

(define-read-only (observe-participant-liquidity (participant principal))
  (match (map-get? liquidity-provider-observations participant)
    observation-record
    (let ((observed-units (get observed-balance observation-record))
          (participant-factor (get growth-factor-snapshot observation-record))
          (current-factor (var-get liquidity-growth-factor)))
      (if (> participant-factor u0)
          (/ (* observed-units current-factor) participant-factor)
          observed-units))
    u0))

(define-read-only (observe-participant-debt (participant principal))
  (match (map-get? debt-holder-observations participant)
    observation-record
    (let ((observed-units (get observed-debt observation-record))
          (participant-factor (get growth-factor-snapshot observation-record))
          (current-factor (var-get debt-growth-factor)))
      (if (> participant-factor u0)
          (/ (* observed-units current-factor) participant-factor)
          observed-units))
    u0))

(define-read-only (observe-participant-collateral (participant principal))
  (match (map-get? collateral-holder-observations participant)
    observation-record (get observed-collateral observation-record)
    u0))

(define-read-only (observe-participant-health (participant principal))
  (let ((collateral-observation (observe-participant-collateral participant))
        (debt-observation (observe-participant-debt participant))
        (health-benchmark (var-get observed-health-threshold)))
    (if (is-eq debt-observation u0)
        true
        (>= (/ (* collateral-observation health-benchmark) BASE_UNIT) debt-observation))))

;; === EVENT NOTIFICATION SYSTEM ===

(define-private (emit-liquidity-event (participant principal) (event-type (string-ascii 50)))
  (match (map-get? liquidity-provider-observations participant)
    existing-record
    (let ((current-events (get notification-events existing-record))
          (updated-events (unwrap-panic (as-max-len? (append current-events event-type) u5))))
      (map-set liquidity-provider-observations participant
        (merge existing-record { notification-events: updated-events }))
      (ok true))
    (ok false)))

(define-private (emit-debt-event (participant principal) (event-type (string-ascii 50)))
  (match (map-get? debt-holder-observations participant)
    existing-record
    (let ((current-events (get notification-events existing-record))
          (updated-events (unwrap-panic (as-max-len? (append current-events event-type) u5))))
      (map-set debt-holder-observations participant
        (merge existing-record { notification-events: updated-events }))
      (ok true))
    (ok false)))

(define-private (emit-risk-event (participant principal) (event-type (string-ascii 50)))
  (match (map-get? collateral-holder-observations participant)
    existing-record
    (let ((current-events (get risk-events existing-record))
          (updated-events (unwrap-panic (as-max-len? (append current-events event-type) u5))))
      (map-set collateral-holder-observations participant
        (merge existing-record { risk-events: updated-events }))
      (ok true))
    (ok false)))

;; === OBSERVATORY PROCESSORS ===

(define-private (process-growth-observations)
  (match (get-block-info? time (- block-height u1))
    current-time
    (let ((last-observation (var-get last-observation-time)))
      (if (> current-time last-observation)
          (let ((time-delta (- current-time last-observation))
                (debt-rate (observe-debt-cost-rate))
                (liquidity-rate (observe-liquidity-yield-rate))
                (debt-growth (/ (* debt-rate time-delta) YEAR_IN_SECONDS))
                (liquidity-growth (/ (* liquidity-rate time-delta) YEAR_IN_SECONDS)))
            (var-set debt-growth-factor (+ (var-get debt-growth-factor) debt-growth))
            (var-set liquidity-growth-factor (+ (var-get liquidity-growth-factor) liquidity-growth))
            (var-set last-observation-time current-time)
            (ok true))
          (ok true)))
    (ok true)))

(define-private (validate-system-observations)
  (ok (var-get system-observation-active)))

(define-private (execute-observed-transfer (sender principal) (receiver principal) (amount uint))
  (if (is-eq sender tx-sender)
      (stx-transfer? amount sender receiver)
      (as-contract (stx-transfer? amount sender receiver))))

;; === LIQUIDITY PROVISION OBSERVATIONS ===

(define-public (observe-liquidity-provision (provision-amount uint))
  (begin
    (asserts! (> provision-amount u0) EVENT_INVALID_DATA)
    (asserts! (is-ok (validate-system-observations)) EVENT_SYSTEM_OFFLINE)
    (let ((growth-result (process-growth-observations))) true)
    
    (try! (execute-observed-transfer tx-sender (as-contract tx-sender) provision-amount))
    (let ((emit-result (emit-liquidity-event tx-sender "LIQUIDITY_PROVIDED"))) true)
    
    (let ((current-factor (var-get liquidity-growth-factor))
          (observed-units (/ (* provision-amount BASE_UNIT) current-factor))
          (observation-time (default-to u0 (get-block-info? time (- block-height u1))))
          (existing-observation (default-to 
                                { observed-balance: u0,
                                  growth-factor-snapshot: current-factor,
                                  observation-timestamp: observation-time,
                                  activity-status: "ACTIVE",
                                  notification-events: (list) }
                                (map-get? liquidity-provider-observations tx-sender))))
      
      (map-set liquidity-provider-observations tx-sender {
        observed-balance: (+ (get observed-balance existing-observation) observed-units),
        growth-factor-snapshot: current-factor,
        observation-timestamp: observation-time,
        activity-status: "ACTIVE",
        notification-events: (get notification-events existing-observation)
      })
      
      (var-set observable-liquidity (+ (var-get observable-liquidity) provision-amount))
      (ok provision-amount))))

(define-public (observe-liquidity-withdrawal (withdrawal-amount uint))
  (begin
    (asserts! (> withdrawal-amount u0) EVENT_INVALID_DATA)
    (asserts! (is-ok (validate-system-observations)) EVENT_SYSTEM_OFFLINE)
    (let ((growth-result (process-growth-observations))) true)
    
    (let ((available-balance (observe-participant-liquidity tx-sender))
          (current-factor (var-get liquidity-growth-factor))
          (observed-units-to-burn (/ (* withdrawal-amount BASE_UNIT) current-factor))
          (existing-observation (unwrap! (map-get? liquidity-provider-observations tx-sender) EVENT_INSUFFICIENT_CAPITAL)))
      
      (asserts! (>= available-balance withdrawal-amount) EVENT_INSUFFICIENT_CAPITAL)
      (let ((emit-result (emit-liquidity-event tx-sender "LIQUIDITY_WITHDRAWN"))) true)
      
      (map-set liquidity-provider-observations tx-sender {
        observed-balance: (- (get observed-balance existing-observation) observed-units-to-burn),
        growth-factor-snapshot: current-factor,
        observation-timestamp: (get observation-timestamp existing-observation),
        activity-status: (get activity-status existing-observation),
        notification-events: (get notification-events existing-observation)
      })
      
      (var-set observable-liquidity (- (var-get observable-liquidity) withdrawal-amount))
      (try! (execute-observed-transfer (as-contract tx-sender) tx-sender withdrawal-amount))
      (ok withdrawal-amount))))

;; === COLLATERAL OBSERVATIONS ===

(define-public (observe-collateral-deposit (collateral-amount uint))
  (begin
    (asserts! (> collateral-amount u0) EVENT_INVALID_DATA)
    (try! (execute-observed-transfer tx-sender (as-contract tx-sender) collateral-amount))
    (let ((emit-result (emit-risk-event tx-sender "COLLATERAL_DEPOSITED"))) true)
    
    (let ((health-check-time (default-to u0 (get-block-info? time (- block-height u1))))
          (existing-collateral (observe-participant-collateral tx-sender)))
      
      (map-set collateral-holder-observations tx-sender {
        observed-collateral: (+ existing-collateral collateral-amount),
        last-health-check: health-check-time,
        security-status: "SECURED",
        risk-events: (default-to (list) 
                     (get risk-events (map-get? collateral-holder-observations tx-sender)))
      })
      (ok collateral-amount))))

(define-public (observe-collateral-withdrawal (release-amount uint))
  (begin
    (asserts! (> release-amount u0) EVENT_INVALID_DATA)
    (let ((growth-result (process-growth-observations))) true)
    
    (let ((current-collateral (observe-participant-collateral tx-sender))
          (current-debt (observe-participant-debt tx-sender))
          (remaining-collateral (- current-collateral release-amount))
          (health-benchmark (var-get observed-health-threshold))
          (health-check-time (default-to u0 (get-block-info? time (- block-height u1)))))
      
      (asserts! (>= current-collateral release-amount) EVENT_INSUFFICIENT_CAPITAL)
      
      ;; Validate post-withdrawal health
      (if (> current-debt u0)
          (begin
            (asserts! (>= (/ (* remaining-collateral health-benchmark) BASE_UNIT) 
                         current-debt) EVENT_SECURITY_VIOLATION)
            (let ((emit-result (emit-risk-event tx-sender "HEALTH_CHECK_PASSED"))) true))
          (let ((emit-result (emit-risk-event tx-sender "NO_DEBT_POSITION"))) true))
      
      (let ((emit-result (emit-risk-event tx-sender "COLLATERAL_WITHDRAWN"))) true)
      
      (map-set collateral-holder-observations tx-sender {
        observed-collateral: remaining-collateral,
        last-health-check: health-check-time,
        security-status: "SECURED",
        risk-events: (default-to (list) 
                     (get risk-events (map-get? collateral-holder-observations tx-sender)))
      })
      
      (try! (execute-observed-transfer (as-contract tx-sender) tx-sender release-amount))
      (ok release-amount))))

;; === DEBT OBSERVATIONS ===

(define-public (observe-debt-creation (loan-amount uint))
  (begin
    (asserts! (> loan-amount u0) EVENT_INVALID_DATA)
    (asserts! (is-ok (validate-system-observations)) EVENT_SYSTEM_OFFLINE)
    (let ((growth-result (process-growth-observations))) true)
    
    (let ((collateral-value (observe-participant-collateral tx-sender))
          (existing-debt (observe-participant-debt tx-sender))
          (health-benchmark (var-get observed-health-threshold))
          (max-borrowing-capacity (/ (* collateral-value health-benchmark) BASE_UNIT))
          (projected-total-debt (+ existing-debt loan-amount))
          (current-factor (var-get debt-growth-factor))
          (observed-debt-units (/ (* loan-amount BASE_UNIT) current-factor))
          (observation-time (default-to u0 (get-block-info? time (- block-height u1))))
          (existing-observation (default-to 
                                { observed-debt: u0,
                                  growth-factor-snapshot: current-factor,
                                  observation-timestamp: observation-time,
                                  activity-status: "ACTIVE",
                                  notification-events: (list) }
                                (map-get? debt-holder-observations tx-sender))))
      
      (asserts! (>= max-borrowing-capacity projected-total-debt) EVENT_SECURITY_VIOLATION)
      (asserts! (>= (var-get observable-liquidity) loan-amount) EVENT_INSUFFICIENT_CAPITAL)
      (let ((emit-result (emit-debt-event tx-sender "DEBT_CREATED"))) true)
      
      (map-set debt-holder-observations tx-sender {
        observed-debt: (+ (get observed-debt existing-observation) observed-debt-units),
        growth-factor-snapshot: current-factor,
        observation-timestamp: observation-time,
        activity-status: "ACTIVE",
        notification-events: (get notification-events existing-observation)
      })
      
      (var-set observable-debt (+ (var-get observable-debt) loan-amount))
      (var-set observable-liquidity (- (var-get observable-liquidity) loan-amount))
      
      (try! (execute-observed-transfer (as-contract tx-sender) tx-sender loan-amount))
      (ok loan-amount))))

(define-public (observe-debt-repayment (repayment-amount uint))
  (begin
    (asserts! (> repayment-amount u0) EVENT_INVALID_DATA)
    (let ((growth-result (process-growth-observations))) true)
    
    (let ((current-debt (observe-participant-debt tx-sender))
          (effective-repayment (if (> repayment-amount current-debt) current-debt repayment-amount))
          (current-factor (var-get debt-growth-factor))
          (observed-units-to-burn (/ (* effective-repayment BASE_UNIT) current-factor))
          (existing-observation (unwrap! (map-get? debt-holder-observations tx-sender) EVENT_PARTICIPANT_UNKNOWN)))
      
      (asserts! (> current-debt u0) EVENT_PARTICIPANT_UNKNOWN)
      (try! (execute-observed-transfer tx-sender (as-contract tx-sender) effective-repayment))
      (let ((emit-result (emit-debt-event tx-sender "DEBT_REPAID"))) true)
      
      (map-set debt-holder-observations tx-sender {
        observed-debt: (- (get observed-debt existing-observation) observed-units-to-burn),
        growth-factor-snapshot: current-factor,
        observation-timestamp: (get observation-timestamp existing-observation),
        activity-status: (get activity-status existing-observation),
        notification-events: (get notification-events existing-observation)
      })
      
      (var-set observable-debt (- (var-get observable-debt) effective-repayment))
      (var-set observable-liquidity (+ (var-get observable-liquidity) effective-repayment))
      (ok effective-repayment))))

;; === LIQUIDATION OBSERVATIONS ===

(define-public (observe-liquidation-event (target-participant principal) (coverage-amount uint))
  (begin
    (asserts! (> coverage-amount u0) EVENT_INVALID_DATA)
    (asserts! (not (observe-participant-health target-participant)) EVENT_LIQUIDATION_BLOCKED)
    (let ((growth-result (process-growth-observations))) true)
    
    (let ((target-debt (observe-participant-debt target-participant))
          (target-collateral (observe-participant-collateral target-participant))
          (bonus-rate (var-get observed-liquidation-bonus))
          (effective-coverage (if (> coverage-amount target-debt) target-debt coverage-amount))
          (collateral-seizure (+ effective-coverage 
                               (/ (* effective-coverage bonus-rate) BASE_UNIT))))
      
      (asserts! (<= collateral-seizure target-collateral) EVENT_INSUFFICIENT_CAPITAL)
      (try! (execute-observed-transfer tx-sender (as-contract tx-sender) effective-coverage))
      (let ((emit-debt-result (emit-debt-event target-participant "POSITION_LIQUIDATED"))) true)
      (let ((emit-risk-result (emit-risk-event target-participant "COLLATERAL_SEIZED"))) true)
      
      ;; Update target's debt observation
      (let ((current-factor (var-get debt-growth-factor))
            (debt-units-to-burn (/ (* effective-coverage BASE_UNIT) current-factor))
            (existing-debt-observation (unwrap! (map-get? debt-holder-observations target-participant) EVENT_PARTICIPANT_UNKNOWN)))
        (map-set debt-holder-observations target-participant {
          observed-debt: (- (get observed-debt existing-debt-observation) debt-units-to-burn),
          growth-factor-snapshot: current-factor,
          observation-timestamp: (get observation-timestamp existing-debt-observation),
          activity-status: "LIQUIDATED",
          notification-events: (get notification-events existing-debt-observation)
        }))
      
      ;; Update target's collateral observation
      (let ((health-check-time (default-to u0 (get-block-info? time (- block-height u1)))))
        (map-set collateral-holder-observations target-participant {
          observed-collateral: (- target-collateral collateral-seizure),
          last-health-check: health-check-time,
          security-status: "LIQUIDATED",
          risk-events: (default-to (list) 
                       (get risk-events (map-get? collateral-holder-observations target-participant)))
        }))
      
      ;; Transfer seized collateral to liquidator
      (try! (execute-observed-transfer (as-contract tx-sender) tx-sender collateral-seizure))
      
      ;; Update observable market state
      (var-set observable-debt (- (var-get observable-debt) effective-coverage))
      (var-set observable-liquidity (+ (var-get observable-liquidity) effective-coverage))
      (ok collateral-seizure))))

;; === OBSERVATORY ADMINISTRATION ===

(define-public (reconfigure-rate-observations (new-base uint) (new-linear uint) (new-exponential uint) (new-efficiency uint))
  (begin
    (asserts! (is-eq tx-sender OBSERVATORY_ADMIN) EVENT_ACCESS_DENIED)
    (var-set observed-base-rate new-base)
    (var-set observed-linear-rate new-linear)
    (var-set observed-exponential-rate new-exponential)
    (var-set observed-efficiency-point new-efficiency)
    (ok true)))

(define-public (reconfigure-risk-observations (new-threshold uint) (new-bonus uint) (new-allocation uint))
  (begin
    (asserts! (is-eq tx-sender OBSERVATORY_ADMIN) EVENT_ACCESS_DENIED)
    (var-set observed-health-threshold new-threshold)
    (var-set observed-liquidation-bonus new-bonus)
    (var-set observed-treasury-allocation new-allocation)
    (ok true)))

(define-public (toggle-system-observations (active bool))
  (begin
    (asserts! (is-eq tx-sender OBSERVATORY_ADMIN) EVENT_ACCESS_DENIED)
    (var-set system-observation-active active)
    (ok true)))

(define-public (initialize-observatory-state)
  (begin
    (asserts! (is-eq tx-sender OBSERVATORY_ADMIN) EVENT_ACCESS_DENIED)
    (match (get-block-info? time (- block-height u1))
      timestamp (var-set last-observation-time timestamp)
      false)
    (ok true)))

;; === EVENT QUERY INTERFACE ===

(define-read-only (get-participant-liquidity-events (participant principal))
  (match (map-get? liquidity-provider-observations participant)
    observation-record (get notification-events observation-record)
    (list)))

(define-read-only (get-participant-debt-events (participant principal))
  (match (map-get? debt-holder-observations participant)
    observation-record (get notification-events observation-record)
    (list)))

(define-read-only (get-participant-risk-events (participant principal))
  (match (map-get? collateral-holder-observations participant)
    observation-record (get risk-events observation-record)
    (list)))

(define-read-only (get-participant-activity-status (participant principal))
  (let ((liquidity-status (match (map-get? liquidity-provider-observations participant)
                          record (get activity-status record)
                          "INACTIVE"))
        (debt-status (match (map-get? debt-holder-observations participant)
                     record (get activity-status record)
                     "INACTIVE"))
        (collateral-status (match (map-get? collateral-holder-observations participant)
                           record (get security-status record)
                           "UNSECURED")))
    { liquidity-status: liquidity-status,
      debt-status: debt-status,
      collateral-status: collateral-status }))

(define-read-only (get-market-observation-summary)
  { observable-liquidity: (var-get observable-liquidity),
    observable-debt: (var-get observable-debt),
    market-efficiency: (observe-market-efficiency),
    debt-cost-rate: (observe-debt-cost-rate),
    liquidity-yield-rate: (observe-liquidity-yield-rate),
    last-observation: (var-get last-observation-time),
    system-active: (var-get system-observation-active) })