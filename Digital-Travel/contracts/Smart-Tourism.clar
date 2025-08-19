;; Tourism Experience Management Platform Smart Contract
;; A decentralized platform for managing tourist destinations, tracking visitor experiences,
;; analyzing tourism patterns, and providing comprehensive analytics for tourism operators.
;; Features include visitor registration, destination management, real-time analytics,
;; loyalty programs, and revenue tracking with detailed reporting capabilities.

;; ERROR CONSTANTS
(define-constant ERR-UNAUTHORIZED-ACCESS (err u100))
(define-constant ERR-INVALID-DESTINATION-DATA (err u101))
(define-constant ERR-INVALID-VISITOR-DATA (err u102))
(define-constant ERR-INVALID-RATING-VALUE (err u103))
(define-constant ERR-RECORD-ALREADY-EXISTS (err u104))
(define-constant ERR-RECORD-NOT-FOUND (err u105))
(define-constant ERR-INVALID-AMOUNT-VALUE (err u106))
(define-constant ERR-INSUFFICIENT-CAPACITY (err u107))

;; CONTRACT CONFIGURATION
(define-constant contract-administrator tx-sender)
(define-constant max-destinations-tracked u100)
(define-constant max-entry-fee-limit u1000000)
(define-constant max-visit-duration-seconds u86400)
(define-constant loyalty-points-high-rating u10)
(define-constant loyalty-points-standard u5)
(define-constant blocks-per-day-estimate u144)
(define-constant minimum-rating-threshold u3)

;; GLOBAL STATE VARIABLES
(define-data-var global-visitor-count uint u0)
(define-data-var global-destination-count uint u0)
(define-data-var global-revenue-total uint u0)
(define-data-var destination-tracking-list (list 100 uint) (list))
(define-data-var next-available-destination-id uint u1)
(define-data-var next-available-visit-id uint u1)

;; DATA STRUCTURE DEFINITIONS

;; Tourism destination with comprehensive tracking
(define-map tourism-destinations
  { destination-identifier: uint }
  {
    destination-name: (string-ascii 100),
    destination-category: (string-ascii 50),
    geographic-location: (string-ascii 100),
    admission-fee: uint,
    maximum-capacity: uint,
    current-occupancy: uint,
    historical-visit-count: uint,
    accumulated-revenue: uint,
    visitor-rating-average: uint,
    total-rating-submissions: uint,
    operational-status: bool,
    establishment-timestamp: uint
  }
)

;; Visitor profile with behavioral analytics
(define-map visitor-profiles
  { visitor-wallet-address: principal }
  {
    lifetime-visit-count: uint,
    lifetime-spending-total: uint,
    favorite-destination-categories: (list 5 (string-ascii 50)),
    most-recent-visit-timestamp: uint,
    accumulated-loyalty-points: uint,
    verified-status: bool
  }
)

;; Individual visit transaction records
(define-map visit-transaction-records
  { visit-transaction-id: uint }
  {
    visiting-user: principal,
    visited-destination-id: uint,
    visit-timestamp: uint,
    stay-duration-seconds: uint,
    transaction-amount: uint,
    experience-rating: uint,
    written-review: (optional (string-ascii 500))
  }
)

;; Daily performance metrics per destination
(define-map daily-destination-metrics
  { metric-date: uint, tracked-destination-id: uint }
  {
    daily-visitor-total: uint,
    daily-revenue-amount: uint,
    average-stay-duration: uint,
    average-experience-rating: uint
  }
)

;; Monthly aggregated analytics
(define-map monthly-destination-analytics
  { analytics-year: uint, analytics-month: uint, analyzed-destination-id: uint }
  {
    monthly-visitor-total: uint,
    monthly-revenue-amount: uint,
    monthly-rating-average: uint,
    peak-activity-day: uint
  }
)

;; INPUT VALIDATION UTILITIES

;; Validates text input within specified length constraints
(define-private (validate-text-input (text-content (string-ascii 100)))
  (and (> (len text-content) u0) (<= (len text-content) u100))
)

;; Validates category text input
(define-private (validate-category-input (category-content (string-ascii 50)))
  (and (> (len category-content) u0) (<= (len category-content) u50))
)

;; Validates review text input
(define-private (validate-review-input (review-content (string-ascii 500)))
  (and (> (len review-content) u0) (<= (len review-content) u500))
)

;; MATHEMATICAL AND TIME UTILITIES

;; Retrieves current blockchain timestamp
(define-private (get-blockchain-timestamp)
  burn-block-height
)

;; Calculates mathematical average safely
(define-private (compute-safe-average (sum-total uint) (item-count uint))
  (if (is-eq item-count u0)
    u0
    (/ sum-total item-count)
  )
)

;; Converts block height to simplified date representation
(define-private (convert-block-to-date (block-height-value uint))
  (/ block-height-value blocks-per-day-estimate)
)

;; DESTINATION MANAGEMENT UTILITIES

;; Adds destination to tracking registry
(define-private (register-destination-for-tracking (destination-identifier uint))
  (let ((current-tracking-list (var-get destination-tracking-list)))
    (match (as-max-len? (append current-tracking-list destination-identifier) u100)
      updated-list (begin (var-set destination-tracking-list updated-list) true)
      false
    )
  )
)

;; Deactivates destination using fold operation
(define-private (deactivate-single-destination (destination-identifier uint) (operation-status bool))
  (begin
    (match (map-get? tourism-destinations { destination-identifier: destination-identifier })
      destination-record
      (map-set tourism-destinations
        { destination-identifier: destination-identifier }
        (merge destination-record { operational-status: false })
      )
      false
    )
    operation-status
  )
)

;; Activates destination using fold operation
(define-private (activate-single-destination (destination-identifier uint) (operation-status bool))
  (begin
    (match (map-get? tourism-destinations { destination-identifier: destination-identifier })
      destination-record
      (map-set tourism-destinations
        { destination-identifier: destination-identifier }
        (merge destination-record { operational-status: true })
      )
      false
    )
    operation-status
  )
)

;; CORE BUSINESS FUNCTIONS

;; Creates new tourism destination (administrator only)
(define-public (create-tourism-destination 
  (destination-name (string-ascii 100))
  (destination-category (string-ascii 50))
  (geographic-location (string-ascii 100))
  (admission-fee uint)
  (maximum-capacity uint))
  (let ((new-destination-id (var-get next-available-destination-id)))
    ;; Authorization and input validation
    (asserts! (is-eq tx-sender contract-administrator) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (validate-text-input destination-name) ERR-INVALID-DESTINATION-DATA)
    (asserts! (validate-category-input destination-category) ERR-INVALID-DESTINATION-DATA)
    (asserts! (validate-text-input geographic-location) ERR-INVALID-DESTINATION-DATA)
    (asserts! (> maximum-capacity u0) ERR-INVALID-AMOUNT-VALUE)
    (asserts! (<= admission-fee max-entry-fee-limit) ERR-INVALID-AMOUNT-VALUE)
    
    ;; Create destination record
    (map-set tourism-destinations
      { destination-identifier: new-destination-id }
      {
        destination-name: destination-name,
        destination-category: destination-category,
        geographic-location: geographic-location,
        admission-fee: admission-fee,
        maximum-capacity: maximum-capacity,
        current-occupancy: u0,
        historical-visit-count: u0,
        accumulated-revenue: u0,
        visitor-rating-average: u0,
        total-rating-submissions: u0,
        operational-status: true,
        establishment-timestamp: (get-blockchain-timestamp)
      }
    )
    
    ;; Update tracking variables
    (var-set next-available-destination-id (+ new-destination-id u1))
    (var-set global-destination-count (+ (var-get global-destination-count) u1))
    (register-destination-for-tracking new-destination-id)
    
    (ok new-destination-id)
  )
)

;; Processes visitor experience and records analytics
(define-public (record-visitor-experience 
  (destination-identifier uint)
  (stay-duration-seconds uint)
  (experience-rating uint)
  (written-review (optional (string-ascii 500))))
  (let (
    (new-visit-id (var-get next-available-visit-id))
    (current-timestamp (get-blockchain-timestamp))
    (visit-date (convert-block-to-date current-timestamp))
    (destination-record (unwrap! (map-get? tourism-destinations { destination-identifier: destination-identifier }) ERR-INVALID-DESTINATION-DATA))
    (existing-visitor-profile (default-to 
      { lifetime-visit-count: u0, lifetime-spending-total: u0, favorite-destination-categories: (list), most-recent-visit-timestamp: u0, accumulated-loyalty-points: u0, verified-status: false }
      (map-get? visitor-profiles { visitor-wallet-address: tx-sender })
    ))
    (required-admission-fee (get admission-fee destination-record))
  )
    
    ;; Comprehensive input validation
    (asserts! (get operational-status destination-record) ERR-INVALID-DESTINATION-DATA)
    (asserts! (<= experience-rating u5) ERR-INVALID-RATING-VALUE)
    (asserts! (> experience-rating u0) ERR-INVALID-RATING-VALUE)
    (asserts! (> destination-identifier u0) ERR-INVALID-DESTINATION-DATA)
    (asserts! (<= stay-duration-seconds max-visit-duration-seconds) ERR-INVALID-AMOUNT-VALUE)
    (asserts! (< (get current-occupancy destination-record) (get maximum-capacity destination-record)) ERR-INSUFFICIENT-CAPACITY)
    
    ;; Validate optional review content
    (asserts! (match written-review
      review-content (validate-review-input review-content)
      true
    ) ERR-INVALID-DESTINATION-DATA)
    
    ;; Record individual visit transaction
    (map-set visit-transaction-records
      { visit-transaction-id: new-visit-id }
      {
        visiting-user: tx-sender,
        visited-destination-id: destination-identifier,
        visit-timestamp: current-timestamp,
        stay-duration-seconds: stay-duration-seconds,
        transaction-amount: required-admission-fee,
        experience-rating: experience-rating,
        written-review: written-review
      }
    )
    
    ;; Update destination analytics and capacity
    (map-set tourism-destinations
      { destination-identifier: destination-identifier }
      (merge destination-record {
        current-occupancy: (+ (get current-occupancy destination-record) u1),
        historical-visit-count: (+ (get historical-visit-count destination-record) u1),
        accumulated-revenue: (+ (get accumulated-revenue destination-record) required-admission-fee),
        visitor-rating-average: (compute-safe-average 
          (+ (* (get visitor-rating-average destination-record) (get total-rating-submissions destination-record)) experience-rating)
          (+ (get total-rating-submissions destination-record) u1)
        ),
        total-rating-submissions: (+ (get total-rating-submissions destination-record) u1)
      })
    )
    
    ;; Update visitor profile with loyalty points
    (map-set visitor-profiles
      { visitor-wallet-address: tx-sender }
      (merge existing-visitor-profile {
        lifetime-visit-count: (+ (get lifetime-visit-count existing-visitor-profile) u1),
        lifetime-spending-total: (+ (get lifetime-spending-total existing-visitor-profile) required-admission-fee),
        most-recent-visit-timestamp: current-timestamp,
        accumulated-loyalty-points: (+ (get accumulated-loyalty-points existing-visitor-profile) 
          (if (> experience-rating minimum-rating-threshold) loyalty-points-high-rating loyalty-points-standard))
      })
    )
    
    ;; Update daily destination metrics
    (let ((existing-daily-metrics (default-to 
      { daily-visitor-total: u0, daily-revenue-amount: u0, average-stay-duration: u0, average-experience-rating: u0 }
      (map-get? daily-destination-metrics { metric-date: visit-date, tracked-destination-id: destination-identifier })
    )))
      (map-set daily-destination-metrics
        { metric-date: visit-date, tracked-destination-id: destination-identifier }
        {
          daily-visitor-total: (+ (get daily-visitor-total existing-daily-metrics) u1),
          daily-revenue-amount: (+ (get daily-revenue-amount existing-daily-metrics) required-admission-fee),
          average-stay-duration: (compute-safe-average 
            (+ (* (get average-stay-duration existing-daily-metrics) (get daily-visitor-total existing-daily-metrics)) stay-duration-seconds)
            (+ (get daily-visitor-total existing-daily-metrics) u1)
          ),
          average-experience-rating: (compute-safe-average 
            (+ (* (get average-experience-rating existing-daily-metrics) (get daily-visitor-total existing-daily-metrics)) experience-rating)
            (+ (get daily-visitor-total existing-daily-metrics) u1)
          )
        }
      )
    )
    
    ;; Update global analytics counters
    (var-set next-available-visit-id (+ new-visit-id u1))
    (var-set global-visitor-count (+ (var-get global-visitor-count) u1))
    (var-set global-revenue-total (+ (var-get global-revenue-total) required-admission-fee))
    
    (ok new-visit-id)
  )
)

;; Processes visitor departure from destination
(define-public (process-visitor-departure (destination-identifier uint))
  (let ((destination-record (unwrap! (map-get? tourism-destinations { destination-identifier: destination-identifier }) ERR-INVALID-DESTINATION-DATA)))
    ;; Input validation
    (asserts! (> destination-identifier u0) ERR-INVALID-DESTINATION-DATA)
    (asserts! (> (get current-occupancy destination-record) u0) ERR-RECORD-NOT-FOUND)
    
    ;; Update occupancy count
    (map-set tourism-destinations
      { destination-identifier: destination-identifier }
      (merge destination-record {
        current-occupancy: (- (get current-occupancy destination-record) u1)
      })
    )
    
    (ok true)
  )
)

;; Modifies destination operational status (administrator only)
(define-public (modify-destination-status (destination-identifier uint) (new-operational-status bool))
  (let ((destination-record (unwrap! (map-get? tourism-destinations { destination-identifier: destination-identifier }) ERR-INVALID-DESTINATION-DATA)))
    ;; Authorization and validation
    (asserts! (is-eq tx-sender contract-administrator) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (> destination-identifier u0) ERR-INVALID-DESTINATION-DATA)
    
    ;; Update operational status
    (map-set tourism-destinations
      { destination-identifier: destination-identifier }
      (merge destination-record { operational-status: new-operational-status })
    )
    
    (ok true)
  )
)

;; Grants verified status to visitor (administrator function)
(define-public (grant-visitor-verification (visitor-wallet-address principal))
  (let ((visitor-record (unwrap! (map-get? visitor-profiles { visitor-wallet-address: visitor-wallet-address }) ERR-INVALID-VISITOR-DATA)))
    ;; Authorization and validation
    (asserts! (is-eq tx-sender contract-administrator) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (not (is-eq visitor-wallet-address contract-administrator)) ERR-INVALID-VISITOR-DATA)
    
    ;; Grant verification status
    (map-set visitor-profiles
      { visitor-wallet-address: visitor-wallet-address }
      (merge visitor-record { verified-status: true })
    )
    
    (ok true)
  )
)

;; Emergency operation: deactivate all destinations
(define-public (emergency-deactivate-all-destinations)
  (begin
    (asserts! (is-eq tx-sender contract-administrator) ERR-UNAUTHORIZED-ACCESS)
    (fold deactivate-single-destination (var-get destination-tracking-list) true)
    (ok true)
  )
)

;; Emergency operation: reactivate all destinations
(define-public (emergency-reactivate-all-destinations)
  (begin
    (asserts! (is-eq tx-sender contract-administrator) ERR-UNAUTHORIZED-ACCESS)
    (fold activate-single-destination (var-get destination-tracking-list) true)
    (ok true)
  )
)

;; INFORMATION RETRIEVAL FUNCTIONS

;; Retrieves complete destination information
(define-read-only (get-destination-details (destination-identifier uint))
  (begin
    (asserts! (> destination-identifier u0) ERR-INVALID-DESTINATION-DATA)
    (ok (map-get? tourism-destinations { destination-identifier: destination-identifier }))
  )
)

;; Retrieves visitor profile information
(define-read-only (get-visitor-profile-details (visitor-wallet-address principal))
  (map-get? visitor-profiles { visitor-wallet-address: visitor-wallet-address })
)

;; Retrieves specific visit transaction record
(define-read-only (get-visit-transaction-details (visit-transaction-id uint))
  (begin
    (asserts! (> visit-transaction-id u0) ERR-RECORD-NOT-FOUND)
    (ok (map-get? visit-transaction-records { visit-transaction-id: visit-transaction-id }))
  )
)

;; Retrieves daily performance metrics
(define-read-only (get-daily-performance-metrics (metric-date uint) (destination-identifier uint))
  (begin
    (asserts! (> destination-identifier u0) ERR-INVALID-DESTINATION-DATA)
    (asserts! (> metric-date u0) ERR-INVALID-AMOUNT-VALUE)
    (ok (map-get? daily-destination-metrics { metric-date: metric-date, tracked-destination-id: destination-identifier }))
  )
)

;; Retrieves monthly analytics summary
(define-read-only (get-monthly-analytics-summary (analytics-year uint) (analytics-month uint) (destination-identifier uint))
  (begin
    (asserts! (> destination-identifier u0) ERR-INVALID-DESTINATION-DATA)
    (asserts! (> analytics-year u2020) ERR-INVALID-AMOUNT-VALUE)
    (asserts! (and (> analytics-month u0) (<= analytics-month u12)) ERR-INVALID-AMOUNT-VALUE)
    (ok (map-get? monthly-destination-analytics { analytics-year: analytics-year, analytics-month: analytics-month, analyzed-destination-id: destination-identifier }))
  )
)

;; ANALYTICS AND REPORTING FUNCTIONS

;; Provides comprehensive platform statistics
(define-read-only (get-platform-statistics)
  {
    global-visitor-count: (var-get global-visitor-count),
    global-destination-count: (var-get global-destination-count),
    global-revenue-total: (var-get global-revenue-total),
    next-available-visit-id: (var-get next-available-visit-id),
    next-available-destination-id: (var-get next-available-destination-id)
  }
)

;; Calculates current occupancy percentage
(define-read-only (calculate-occupancy-percentage (destination-identifier uint))
  (begin
    (asserts! (> destination-identifier u0) ERR-INVALID-DESTINATION-DATA)
    (match (map-get? tourism-destinations { destination-identifier: destination-identifier })
      destination-record (ok (/ (* (get current-occupancy destination-record) u100) (get maximum-capacity destination-record)))
      ERR-INVALID-DESTINATION-DATA
    )
  )
)

;; Determines visitor loyalty tier based on points
(define-read-only (determine-visitor-loyalty-tier (visitor-wallet-address principal))
  (match (map-get? visitor-profiles { visitor-wallet-address: visitor-wallet-address })
    visitor-record 
    (let ((loyalty-points (get accumulated-loyalty-points visitor-record)))
      (ok (if (>= loyalty-points u100)
        "platinum-member"
        (if (>= loyalty-points u50)
          "gold-member"
          (if (>= loyalty-points u20)
            "silver-member"
            "bronze-member"
          )
        )
      ))
    )
    ERR-INVALID-VISITOR-DATA
  )
)

;; Computes destination popularity index
(define-read-only (compute-destination-popularity-index (destination-identifier uint))
  (begin
    (asserts! (> destination-identifier u0) ERR-INVALID-DESTINATION-DATA)
    (match (map-get? tourism-destinations { destination-identifier: destination-identifier })
      destination-record 
      (let (
        (visit-count-weight (* (get historical-visit-count destination-record) u3))
        (rating-quality-weight (* (get visitor-rating-average destination-record) u2))
        (revenue-performance-weight (/ (get accumulated-revenue destination-record) u1000))
      )
        (ok (+ visit-count-weight rating-quality-weight revenue-performance-weight))
      )
      ERR-INVALID-DESTINATION-DATA
    )
  )
)

;; Gets destination visit ranking metric
(define-read-only (get-destination-visit-ranking (destination-identifier uint))
  (begin
    (asserts! (> destination-identifier u0) ERR-INVALID-DESTINATION-DATA)
    (match (map-get? tourism-destinations { destination-identifier: destination-identifier })
      destination-record (ok (get historical-visit-count destination-record))
      ERR-INVALID-DESTINATION-DATA
    )
  )
)

;; Generates comprehensive destination performance report
(define-read-only (generate-destination-performance-report (destination-identifier uint))
  (begin
    (asserts! (> destination-identifier u0) ERR-INVALID-DESTINATION-DATA)
    (match (map-get? tourism-destinations { destination-identifier: destination-identifier })
      destination-record
      (ok {
        destination-details: destination-record,
        current-occupancy-rate: (unwrap-panic (calculate-occupancy-percentage destination-identifier)),
        popularity-index-score: (unwrap-panic (compute-destination-popularity-index destination-identifier)),
        average-revenue-per-visit: (if (> (get historical-visit-count destination-record) u0)
          (/ (get accumulated-revenue destination-record) (get historical-visit-count destination-record))
          u0
        )
      })
      ERR-INVALID-DESTINATION-DATA
    )
  )
)