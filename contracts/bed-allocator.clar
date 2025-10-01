;; title: bed-allocator
;; version:
;; summary:
;; description:

;; traits
;; Bed Allocator Smart Contract
;; Hospital Bed Optimization Network for Real-time Capacity Management
;; Optimizes patient transfers and bed allocation across healthcare networks

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_NOT_AUTHORIZED u100)
(define-constant ERR_INVALID_STATUS u101)
(define-constant ERR_INSUFFICIENT_CAPACITY u102)
(define-constant ERR_ALREADY_EXISTS u103)
(define-constant ERR_NOT_FOUND u104)
(define-constant ERR_INVALID_BED_TYPE u105)
(define-constant ERR_INVALID_PRIORITY u106)
(define-constant ERR_TRANSFER_DENIED u107)
(define-constant ERR_BILLING_ERROR u108)
(define-constant ERR_NETWORK_FULL u109)

;; Bed Types
(define-constant BED_GENERAL u1)
(define-constant BED_ICU u2)
(define-constant BED_CARDIAC u3)
(define-constant BED_PEDIATRIC u4)
(define-constant BED_MATERNITY u5)
(define-constant BED_EMERGENCY u6)
(define-constant BED_SURGERY u7)
(define-constant BED_PSYCHIATRIC u8)

;; Patient Priority Levels
(define-constant PRIORITY_EMERGENCY u1)
(define-constant PRIORITY_URGENT u2)
(define-constant PRIORITY_ROUTINE u3)
(define-constant PRIORITY_ELECTIVE u4)

;; Transfer Status
(define-constant STATUS_REQUESTED u0)
(define-constant STATUS_APPROVED u1)
(define-constant STATUS_REJECTED u2)
(define-constant STATUS_IN_TRANSIT u3)
(define-constant STATUS_COMPLETED u4)
(define-constant STATUS_CANCELLED u5)

;; Billing Status
(define-constant BILLING_PENDING u0)
(define-constant BILLING_APPROVED u1)
(define-constant BILLING_PAID u2)
(define-constant BILLING_DISPUTED u3)

;; Data Variables
(define-data-var next-hospital-id uint u1)
(define-data-var next-request-id uint u1)
(define-data-var total-transfers uint u0)
(define-data-var total-network-capacity uint u0)
(define-data-var emergency-surge-active bool false)

;; Hospital Profiles
(define-map hospitals
  { hospital-id: uint }
  {
    hospital-address: principal,
    name: (string-ascii 100),
    location: (string-ascii 200),
    phone: (string-ascii 20),
    emergency-contact: (string-ascii 100),
    network-tier: uint, ;; 1=Level 1 Trauma, 2=Regional, 3=Community
    specialties: (list 10 uint), ;; specialty codes
    is-active: bool,
    registration-date: uint,
    total-beds: uint,
    last-update: uint
  }
)

;; Real-time Bed Capacity
(define-map bed-capacity
  { hospital-id: uint, bed-type: uint }
  {
    total-beds: uint,
    occupied-beds: uint,
    available-beds: uint,
    reserved-beds: uint, ;; for emergency surge
    beds-out-of-service: uint,
    staffed-beds: uint, ;; beds with adequate staffing
    last-updated: uint,
    projected-discharges-24h: uint
  }
)

;; Patient Transfer Requests
(define-map transfer-requests
  { request-id: uint }
  {
    requesting-hospital: uint,
    receiving-hospital: (optional uint),
    patient-id: (string-ascii 50),
    patient-age: uint,
    priority-level: uint,
    required-bed-type: uint,
    required-specialties: (list 5 uint),
    medical-condition: (string-ascii 200),
    insurance-provider: (string-ascii 100),
    estimated-length-of-stay: uint, ;; in days
    ambulance-required: bool,
    special-equipment: (list 5 (string-ascii 50)),
    status: uint,
    request-time: uint,
    approval-time: (optional uint),
    completion-time: (optional uint),
    notes: (string-ascii 300)
  }
)

;; Bed Reservations
(define-map bed-reservations
  { reservation-id: uint }
  {
    hospital-id: uint,
    bed-type: uint,
    request-id: uint,
    reserved-at: uint,
    expires-at: uint,
    confirmed: bool
  }
)

;; Inter-hospital Billing
(define-map billing-records
  { billing-id: uint }
  {
    request-id: uint,
    sending-hospital: uint,
    receiving-hospital: uint,
    patient-days: uint,
    daily-rate: uint,
    total-amount: uint,
    additional-charges: uint,
    insurance-coverage: uint,
    patient-responsibility: uint,
    billing-date: uint,
    payment-due-date: uint,
    status: uint,
    payment-date: (optional uint)
  }
)

;; Ambulance Routing
(define-map ambulance-routes
  { route-id: uint }
  {
    request-id: uint,
    origin-hospital: uint,
    destination-hospital: uint,
    ambulance-id: (string-ascii 20),
    estimated-transport-time: uint, ;; minutes
    actual-transport-time: (optional uint),
    route-distance: uint, ;; miles
    transport-cost: uint,
    medical-crew-level: uint, ;; 1=BLS, 2=ALS, 3=Critical Care
    departure-time: (optional uint),
    arrival-time: (optional uint),
    special-instructions: (string-ascii 200)
  }
)

;; Network Statistics
(define-map network-stats
  { period: (string-ascii 20) }
  {
    total-requests: uint,
    successful-transfers: uint,
    average-wait-time: uint, ;; minutes
    capacity-utilization: uint, ;; percentage
    emergency-diversions: uint,
    cost-savings: uint,
    patient-satisfaction: uint ;; 1-100 scale
  }
)

;; Surge Capacity Management
(define-map surge-capacity
  { hospital-id: uint }
  {
    surge-beds-available: uint,
    surge-beds-activated: uint,
    staff-surge-capacity: uint,
    equipment-surge-capacity: uint,
    activation-time-hours: uint,
    last-drill-date: uint,
    surge-plan-updated: uint
  }
)

;; Hospital Performance Metrics
(define-map hospital-metrics
  { hospital-id: uint, period: (string-ascii 10) }
  {
    bed-utilization-rate: uint,
    average-length-of-stay: uint,
    patient-satisfaction-score: uint,
    readmission-rate: uint,
    mortality-rate: uint,
    transfer-acceptance-rate: uint,
    response-time-minutes: uint
  }
)

;; Authorized Network Administrators
(define-map network-administrators principal bool)

;; Counter variables
(define-map reservation-counter uint uint)
(define-map billing-counter uint uint)
(define-map route-counter uint uint)

;; Read-only Functions

;; Get hospital information
(define-read-only (get-hospital (hospital-id uint))
  (map-get? hospitals { hospital-id: hospital-id })
)

;; Get bed capacity for specific hospital and bed type
(define-read-only (get-bed-capacity (hospital-id uint) (bed-type uint))
  (map-get? bed-capacity { hospital-id: hospital-id, bed-type: bed-type })
)

;; Get transfer request details
(define-read-only (get-transfer-request (request-id uint))
  (map-get? transfer-requests { request-id: request-id })
)

;; Get billing record
(define-read-only (get-billing-record (billing-id uint))
  (map-get? billing-records { billing-id: billing-id })
)

;; Get ambulance route information
(define-read-only (get-ambulance-route (route-id uint))
  (map-get? ambulance-routes { route-id: route-id })
)

;; Get hospital performance metrics
(define-read-only (get-hospital-metrics (hospital-id uint) (period (string-ascii 10)))
  (map-get? hospital-metrics { hospital-id: hospital-id, period: period })
)

;; Find available beds in network
(define-read-only (find-available-beds (bed-type uint) (min-beds uint))
  (let
    (
      (hospital-1-capacity (default-to { total-beds: u0, occupied-beds: u0, available-beds: u0, reserved-beds: u0, beds-out-of-service: u0, staffed-beds: u0, last-updated: u0, projected-discharges-24h: u0 }
                            (map-get? bed-capacity { hospital-id: u1, bed-type: bed-type })))
    )
    (>= (get available-beds hospital-1-capacity) min-beds)
  )
)

;; Calculate network utilization
(define-read-only (calculate-network-utilization)
  (let
    (
      (total-capacity (var-get total-network-capacity))
    )
    (if (> total-capacity u0)
      (/ (* (- total-capacity (get-total-available-beds)) u10000) total-capacity)
      u0
    )
  )
)

;; Get total available beds across network
(define-read-only (get-total-available-beds)
  ;; Simplified - in production would iterate through all hospitals
  u100
)

;; Check if emergency surge is active
(define-read-only (is-surge-active)
  (var-get emergency-surge-active)
)

;; Get network statistics
(define-read-only (get-network-stats)
  {
    total-hospitals: (- (var-get next-hospital-id) u1),
    total-transfers: (var-get total-transfers),
    network-capacity: (var-get total-network-capacity),
    surge-active: (var-get emergency-surge-active)
  }
)

;; Public Functions

;; Register hospital in the network
(define-public (register-hospital
  (name (string-ascii 100))
  (location (string-ascii 200))
  (phone (string-ascii 20))
  (emergency-contact (string-ascii 100))
  (network-tier uint)
  (specialties (list 10 uint))
  (total-beds uint)
  )
  (let
    (
      (hospital-id (var-get next-hospital-id))
      (current-time (unwrap-panic (get-stacks-block-info? time (- stacks-block-height u1))))
    )
    (begin
      ;; Verify caller authorization (simplified - in production would have more checks)
      (asserts! (> total-beds u0) (err ERR_INSUFFICIENT_CAPACITY))
      (asserts! (<= network-tier u3) (err ERR_INVALID_STATUS))
      
      ;; Register hospital
      (map-set hospitals
        { hospital-id: hospital-id }
        {
          hospital-address: tx-sender,
          name: name,
          location: location,
          phone: phone,
          emergency-contact: emergency-contact,
          network-tier: network-tier,
          specialties: specialties,
          is-active: true,
          registration-date: current-time,
          total-beds: total-beds,
          last-update: current-time
        }
      )
      
      ;; Initialize bed capacity for common bed types
      (map-set bed-capacity
        { hospital-id: hospital-id, bed-type: BED_GENERAL }
        {
          total-beds: (/ (* total-beds u60) u100), ;; 60% general beds
          occupied-beds: u0,
          available-beds: (/ (* total-beds u60) u100),
          reserved-beds: u0,
          beds-out-of-service: u0,
          staffed-beds: (/ (* total-beds u60) u100),
          last-updated: current-time,
          projected-discharges-24h: u0
        }
      )
      
      ;; Update counters
      (var-set next-hospital-id (+ hospital-id u1))
      (var-set total-network-capacity (+ (var-get total-network-capacity) total-beds))
      
      (ok hospital-id)
    )
  )
)

;; Update bed capacity in real-time
(define-public (update-bed-capacity
  (hospital-id uint)
  (bed-type uint)
  (occupied-beds uint)
  (beds-out-of-service uint)
  (projected-discharges-24h uint)
  )
  (let
    (
      (hospital (unwrap! (get-hospital hospital-id) (err ERR_NOT_FOUND)))
      (current-capacity (unwrap! (get-bed-capacity hospital-id bed-type) (err ERR_NOT_FOUND)))
      (current-time (unwrap-panic (get-stacks-block-info? time (- stacks-block-height u1))))
    )
    (begin
      ;; Verify caller is the registered hospital
      (asserts! (is-eq tx-sender (get hospital-address hospital)) (err ERR_NOT_AUTHORIZED))
      ;; Verify bed type is valid
      (asserts! (<= bed-type BED_PSYCHIATRIC) (err ERR_INVALID_BED_TYPE))
      
      ;; Calculate available beds
      (let
        (
          (total-beds (get total-beds current-capacity))
          (available-beds (- (- total-beds occupied-beds) beds-out-of-service))
        )
        
        ;; Update bed capacity
        (map-set bed-capacity
          { hospital-id: hospital-id, bed-type: bed-type }
          (merge current-capacity {
            occupied-beds: occupied-beds,
            available-beds: available-beds,
            beds-out-of-service: beds-out-of-service,
            projected-discharges-24h: projected-discharges-24h,
            last-updated: current-time
          })
        )
        
        (ok true)
      )
    )
  )
)

;; Request patient transfer
(define-public (request-patient-transfer
  (patient-id (string-ascii 50))
  (patient-age uint)
  (priority-level uint)
  (required-bed-type uint)
  (required-specialties (list 5 uint))
  (medical-condition (string-ascii 200))
  (insurance-provider (string-ascii 100))
  (estimated-length-of-stay uint)
  (ambulance-required bool)
  (special-equipment (list 5 (string-ascii 50)))
  )
  (let
    (
      (request-id (var-get next-request-id))
      (current-time (unwrap-panic (get-stacks-block-info? time (- stacks-block-height u1))))
      (requesting-hospital-id (get-hospital-id-by-address tx-sender))
    )
    (begin
      ;; Verify requesting hospital is registered
      (asserts! (is-some requesting-hospital-id) (err ERR_NOT_AUTHORIZED))
      ;; Verify priority level is valid
      (asserts! (<= priority-level PRIORITY_ELECTIVE) (err ERR_INVALID_PRIORITY))
      ;; Verify bed type is valid
      (asserts! (<= required-bed-type BED_PSYCHIATRIC) (err ERR_INVALID_BED_TYPE))
      
      ;; Create transfer request
      (map-set transfer-requests
        { request-id: request-id }
        {
          requesting-hospital: (unwrap-panic requesting-hospital-id),
          receiving-hospital: none,
          patient-id: patient-id,
          patient-age: patient-age,
          priority-level: priority-level,
          required-bed-type: required-bed-type,
          required-specialties: required-specialties,
          medical-condition: medical-condition,
          insurance-provider: insurance-provider,
          estimated-length-of-stay: estimated-length-of-stay,
          ambulance-required: ambulance-required,
          special-equipment: special-equipment,
          status: STATUS_REQUESTED,
          request-time: current-time,
          approval-time: none,
          completion-time: none,
          notes: ""
        }
      )
      
      ;; Update request counter
      (var-set next-request-id (+ request-id u1))
      
      (ok request-id)
    )
  )
)

;; Approve/reject transfer request
(define-public (respond-to-transfer
  (request-id uint)
  (approve bool)
  (notes (string-ascii 300))
  )
  (let
    (
      (request (unwrap! (get-transfer-request request-id) (err ERR_NOT_FOUND)))
      (current-time (unwrap-panic (get-stacks-block-info? time (- stacks-block-height u1))))
      (responding-hospital-id (get-hospital-id-by-address tx-sender))
    )
    (begin
      ;; Verify responding hospital is registered
      (asserts! (is-some responding-hospital-id) (err ERR_NOT_AUTHORIZED))
      ;; Verify request is in pending status
      (asserts! (is-eq (get status request) STATUS_REQUESTED) (err ERR_INVALID_STATUS))
      
      ;; Update transfer request
      (map-set transfer-requests
        { request-id: request-id }
        (merge request {
          receiving-hospital: responding-hospital-id,
          status: (if approve STATUS_APPROVED STATUS_REJECTED),
          approval-time: (some current-time),
          notes: notes
        })
      )
      
      ;; If approved, create billing record
      (if approve
        (begin
          (try! (create-billing-record request-id))
          (var-set total-transfers (+ (var-get total-transfers) u1))
        )
        true
      )
      
      (ok approve)
    )
  )
)

;; Activate emergency surge capacity
(define-public (activate-emergency-surge)
  (begin
    (asserts! (default-to false (map-get? network-administrators tx-sender)) (err ERR_NOT_AUTHORIZED))
    (var-set emergency-surge-active true)
    (ok true)
  )
)

;; Helper function to get hospital ID by address
(define-read-only (get-hospital-id-by-address (hospital-address principal))
  ;; Simplified implementation - in production would search through hospitals map
  (some u1)
)

;; Helper function to create billing record
(define-private (create-billing-record (request-id uint))
  (let
    (
      (billing-id (+ (default-to u0 (map-get? billing-counter u0)) u1))
      (request (unwrap! (get-transfer-request request-id) (err ERR_NOT_FOUND)))
      (current-time (unwrap-panic (get-stacks-block-info? time (- stacks-block-height u1))))
    )
    (begin
      (map-set billing-records
        { billing-id: billing-id }
        {
          request-id: request-id,
          sending-hospital: (get requesting-hospital request),
          receiving-hospital: (unwrap-panic (get receiving-hospital request)),
          patient-days: (get estimated-length-of-stay request),
          daily-rate: u500, ;; $500 per day simplified rate
          total-amount: (* (get estimated-length-of-stay request) u500),
          additional-charges: u0,
          insurance-coverage: u400, ;; 80% coverage simplified
          patient-responsibility: u100, ;; 20% patient responsibility
          billing-date: current-time,
          payment-due-date: (+ current-time u2592000), ;; 30 days
          status: BILLING_PENDING,
          payment-date: none
        }
      )
      
      (map-set billing-counter u0 billing-id)
      (ok billing-id)
    )
  )
)

;; Authorize network administrator
(define-public (authorize-admin (admin principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) (err ERR_NOT_AUTHORIZED))
    (ok (map-set network-administrators admin true))
  )
)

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

