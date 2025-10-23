;; Maintenance Contract Smart Contract
;; Records maintenance schedules and service history for fleet vehicles

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-unauthorized (err u202))
(define-constant err-invalid-input (err u203))
(define-constant err-already-scheduled (err u204))
(define-constant err-not-scheduled (err u205))
(define-constant err-invalid-status (err u206))

;; Data Variables
(define-data-var total-maintenance-records uint u0)
(define-data-var total-scheduled-maintenance uint u0)
(define-data-var maintenance-fee uint u50)

;; Data Maps
(define-map maintenance-records
    { record-id: uint }
    {
        vehicle-id: uint,
        service-type: (string-ascii 100),
        service-date: uint,
        service-provider: (string-ascii 100),
        cost: uint,
        description: (string-ascii 500),
        performed-by: principal,
        odometer-reading: uint,
        next-service-due: uint,
        status: (string-ascii 20)
    }
)

(define-map vehicle-maintenance-history
    { vehicle-id: uint, sequence: uint }
    { record-id: uint }
)

(define-map vehicle-maintenance-count
    { vehicle-id: uint }
    { count: uint, total-cost: uint, last-service: uint }
)

(define-map scheduled-maintenance
    { schedule-id: uint }
    {
        vehicle-id: uint,
        service-type: (string-ascii 100),
        scheduled-date: uint,
        estimated-cost: uint,
        notes: (string-ascii 500),
        scheduled-by: principal,
        is-completed: bool,
        created-at: uint
    }
)

(define-map vehicle-scheduled-maintenance
    { vehicle-id: uint }
    { active-schedules: uint }
)

(define-map authorized-service-providers
    { provider: principal }
    {
        name: (string-ascii 100),
        is-active: bool,
        total-services: uint,
        registration-date: uint
    }
)

(define-map service-provider-ratings
    { provider: principal, vehicle-id: uint, record-id: uint }
    { rating: uint, review: (string-ascii 500) }
)

;; Read-only functions

(define-read-only (get-maintenance-record (record-id uint))
    (ok (map-get? maintenance-records { record-id: record-id }))
)

(define-read-only (get-vehicle-maintenance-count (vehicle-id uint))
    (ok (default-to 
        { count: u0, total-cost: u0, last-service: u0 }
        (map-get? vehicle-maintenance-count { vehicle-id: vehicle-id })
    ))
)

(define-read-only (get-vehicle-maintenance-history (vehicle-id uint) (sequence uint))
    (ok (map-get? vehicle-maintenance-history { vehicle-id: vehicle-id, sequence: sequence }))
)

(define-read-only (get-scheduled-maintenance (schedule-id uint))
    (ok (map-get? scheduled-maintenance { schedule-id: schedule-id }))
)

(define-read-only (get-vehicle-active-schedules (vehicle-id uint))
    (ok (default-to 
        { active-schedules: u0 }
        (map-get? vehicle-scheduled-maintenance { vehicle-id: vehicle-id })
    ))
)

(define-read-only (get-service-provider (provider principal))
    (ok (map-get? authorized-service-providers { provider: provider }))
)

(define-read-only (get-service-provider-rating (provider principal) (vehicle-id uint) (record-id uint))
    (ok (map-get? service-provider-ratings { provider: provider, vehicle-id: vehicle-id, record-id: record-id }))
)

(define-read-only (get-total-maintenance-records)
    (ok (var-get total-maintenance-records))
)

(define-read-only (get-total-scheduled-maintenance)
    (ok (var-get total-scheduled-maintenance))
)

(define-read-only (get-maintenance-fee)
    (ok (var-get maintenance-fee))
)

;; Public functions

(define-public (log-maintenance
    (vehicle-id uint)
    (service-type (string-ascii 100))
    (service-provider (string-ascii 100))
    (cost uint)
    (description (string-ascii 500))
    (odometer-reading uint)
    (next-service-due uint)
)
    (let
        (
            (record-id (+ (var-get total-maintenance-records) u1))
            (vehicle-count-data (default-to 
                { count: u0, total-cost: u0, last-service: u0 }
                (map-get? vehicle-maintenance-count { vehicle-id: vehicle-id })
            ))
            (sequence (get count vehicle-count-data))
        )
        (asserts! (> cost u0) err-invalid-input)
        
        (map-set maintenance-records
            { record-id: record-id }
            {
                vehicle-id: vehicle-id,
                service-type: service-type,
                service-date: stacks-block-height,
                service-provider: service-provider,
                cost: cost,
                description: description,
                performed-by: tx-sender,
                odometer-reading: odometer-reading,
                next-service-due: next-service-due,
                status: "completed"
            }
        )
        
        (map-set vehicle-maintenance-history
            { vehicle-id: vehicle-id, sequence: sequence }
            { record-id: record-id }
        )
        
        (map-set vehicle-maintenance-count
            { vehicle-id: vehicle-id }
            {
                count: (+ sequence u1),
                total-cost: (+ (get total-cost vehicle-count-data) cost),
                last-service: stacks-block-height
            }
        )
        
        (var-set total-maintenance-records record-id)
        
        (ok record-id)
    )
)

(define-public (schedule-maintenance
    (vehicle-id uint)
    (service-type (string-ascii 100))
    (scheduled-date uint)
    (estimated-cost uint)
    (notes (string-ascii 500))
)
    (let
        (
            (schedule-id (+ (var-get total-scheduled-maintenance) u1))
            (vehicle-schedules (default-to 
                { active-schedules: u0 }
                (map-get? vehicle-scheduled-maintenance { vehicle-id: vehicle-id })
            ))
        )
        (asserts! (> scheduled-date stacks-block-height) err-invalid-input)
        
        (map-set scheduled-maintenance
            { schedule-id: schedule-id }
            {
                vehicle-id: vehicle-id,
                service-type: service-type,
                scheduled-date: scheduled-date,
                estimated-cost: estimated-cost,
                notes: notes,
                scheduled-by: tx-sender,
                is-completed: false,
                created-at: stacks-block-height
            }
        )
        
        (map-set vehicle-scheduled-maintenance
            { vehicle-id: vehicle-id }
            { active-schedules: (+ (get active-schedules vehicle-schedules) u1) }
        )
        
        (var-set total-scheduled-maintenance schedule-id)
        
        (ok schedule-id)
    )
)

(define-public (complete-scheduled-maintenance (schedule-id uint) (actual-cost uint))
    (let
        (
            (schedule-data (unwrap! (map-get? scheduled-maintenance { schedule-id: schedule-id }) err-not-found))
            (vehicle-id (get vehicle-id schedule-data))
            (vehicle-schedules (default-to 
                { active-schedules: u0 }
                (map-get? vehicle-scheduled-maintenance { vehicle-id: vehicle-id })
            ))
        )
        (asserts! (is-eq tx-sender (get scheduled-by schedule-data)) err-unauthorized)
        (asserts! (not (get is-completed schedule-data)) err-invalid-status)
        
        (map-set scheduled-maintenance
            { schedule-id: schedule-id }
            (merge schedule-data { is-completed: true })
        )
        
        (map-set vehicle-scheduled-maintenance
            { vehicle-id: vehicle-id }
            { active-schedules: (- (get active-schedules vehicle-schedules) u1) }
        )
        
        (ok true)
    )
)

(define-public (cancel-scheduled-maintenance (schedule-id uint))
    (let
        (
            (schedule-data (unwrap! (map-get? scheduled-maintenance { schedule-id: schedule-id }) err-not-found))
            (vehicle-id (get vehicle-id schedule-data))
            (vehicle-schedules (default-to 
                { active-schedules: u0 }
                (map-get? vehicle-scheduled-maintenance { vehicle-id: vehicle-id })
            ))
        )
        (asserts! (is-eq tx-sender (get scheduled-by schedule-data)) err-unauthorized)
        (asserts! (not (get is-completed schedule-data)) err-invalid-status)
        
        (map-delete scheduled-maintenance { schedule-id: schedule-id })
        
        (map-set vehicle-scheduled-maintenance
            { vehicle-id: vehicle-id }
            { active-schedules: (- (get active-schedules vehicle-schedules) u1) }
        )
        
        (ok true)
    )
)

(define-public (register-service-provider
    (provider principal)
    (name (string-ascii 100))
)
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        
        (map-set authorized-service-providers
            { provider: provider }
            {
                name: name,
                is-active: true,
                total-services: u0,
                registration-date: stacks-block-height
            }
        )
        
        (ok true)
    )
)

(define-public (update-service-provider-status (provider principal) (is-active bool))
    (let
        (
            (provider-data (unwrap! (map-get? authorized-service-providers { provider: provider }) err-not-found))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        
        (map-set authorized-service-providers
            { provider: provider }
            (merge provider-data { is-active: is-active })
        )
        
        (ok true)
    )
)

(define-public (rate-service-provider
    (provider principal)
    (vehicle-id uint)
    (record-id uint)
    (rating uint)
    (review (string-ascii 500))
)
    (begin
        (asserts! (<= rating u5) err-invalid-input)
        (asserts! (>= rating u1) err-invalid-input)
        
        (map-set service-provider-ratings
            { provider: provider, vehicle-id: vehicle-id, record-id: record-id }
            { rating: rating, review: review }
        )
        
        (ok true)
    )
)

(define-public (update-maintenance-status (record-id uint) (new-status (string-ascii 20)))
    (let
        (
            (record-data (unwrap! (map-get? maintenance-records { record-id: record-id }) err-not-found))
        )
        (asserts! (is-eq tx-sender (get performed-by record-data)) err-unauthorized)
        
        (map-set maintenance-records
            { record-id: record-id }
            (merge record-data { status: new-status })
        )
        
        (ok true)
    )
)

