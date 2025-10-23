;; Fleet Registry Smart Contract
;; Manages vehicle registration, ownership, and fleet monitoring

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-status (err u104))
(define-constant err-invalid-vehicle (err u105))

;; Data Variables
(define-data-var total-vehicles uint u0)
(define-data-var platform-fee uint u100)

;; Data Maps
(define-map vehicles
    { vehicle-id: uint }
    {
        owner: principal,
        make: (string-ascii 50),
        model: (string-ascii 50),
        year: uint,
        vin: (string-ascii 17),
        status: (string-ascii 20),
        registration-block: uint,
        last-updated: uint,
        mileage: uint,
        is-active: bool
    }
)

(define-map vehicle-ownership-history
    { vehicle-id: uint, sequence: uint }
    {
        previous-owner: principal,
        new-owner: principal,
        transfer-block: uint,
        transfer-price: uint
    }
)

(define-map owner-vehicles
    { owner: principal }
    { vehicle-count: uint, active-count: uint }
)

(define-map fleet-operators
    { operator: principal }
    { is-authorized: bool, registration-date: uint, total-vehicles: uint }
)

(define-map vehicle-transfer-count
    { vehicle-id: uint }
    { count: uint }
)

;; Read-only functions

(define-read-only (get-vehicle (vehicle-id uint))
    (ok (map-get? vehicles { vehicle-id: vehicle-id }))
)

(define-read-only (get-vehicle-owner (vehicle-id uint))
    (ok (get owner (default-to 
        { owner: contract-owner, make: "", model: "", year: u0, vin: "", 
          status: "", registration-block: u0, last-updated: u0, mileage: u0, is-active: false }
        (map-get? vehicles { vehicle-id: vehicle-id })
    )))
)

(define-read-only (get-total-vehicles)
    (ok (var-get total-vehicles))
)

(define-read-only (get-owner-vehicle-count (owner principal))
    (ok (default-to 
        { vehicle-count: u0, active-count: u0 }
        (map-get? owner-vehicles { owner: owner })
    ))
)

(define-read-only (get-ownership-history (vehicle-id uint) (sequence uint))
    (ok (map-get? vehicle-ownership-history { vehicle-id: vehicle-id, sequence: sequence }))
)

(define-read-only (is-vehicle-active (vehicle-id uint))
    (ok (get is-active (default-to 
        { owner: contract-owner, make: "", model: "", year: u0, vin: "", 
          status: "", registration-block: u0, last-updated: u0, mileage: u0, is-active: false }
        (map-get? vehicles { vehicle-id: vehicle-id })
    )))
)

(define-read-only (get-fleet-operator (operator principal))
    (ok (map-get? fleet-operators { operator: operator }))
)

(define-read-only (get-vehicle-transfer-count (vehicle-id uint))
    (ok (get count (default-to 
        { count: u0 }
        (map-get? vehicle-transfer-count { vehicle-id: vehicle-id })
    )))
)

(define-read-only (get-platform-fee)
    (ok (var-get platform-fee))
)

;; Public functions

(define-public (register-vehicle 
    (vehicle-id uint)
    (make (string-ascii 50))
    (model (string-ascii 50))
    (year uint)
    (vin (string-ascii 17))
)
    (let
        (
            (caller tx-sender)
            (current-block stacks-block-height)
        )
        (asserts! (is-none (map-get? vehicles { vehicle-id: vehicle-id })) err-already-exists)
        
        (map-set vehicles
            { vehicle-id: vehicle-id }
            {
                owner: caller,
                make: make,
                model: model,
                year: year,
                vin: vin,
                status: "registered",
                registration-block: current-block,
                last-updated: current-block,
                mileage: u0,
                is-active: true
            }
        )
        
        (map-set vehicle-transfer-count
            { vehicle-id: vehicle-id }
            { count: u0 }
        )
        
        (update-owner-count caller true)
        (var-set total-vehicles (+ (var-get total-vehicles) u1))
        
        (ok vehicle-id)
    )
)

(define-public (transfer-vehicle (vehicle-id uint) (new-owner principal) (price uint))
    (let
        (
            (vehicle-data (unwrap! (map-get? vehicles { vehicle-id: vehicle-id }) err-not-found))
            (current-owner (get owner vehicle-data))
            (transfer-sequence (unwrap! (get-vehicle-transfer-count vehicle-id) err-not-found))
        )
        (asserts! (is-eq tx-sender current-owner) err-unauthorized)
        (asserts! (get is-active vehicle-data) err-invalid-status)
        
        (map-set vehicle-ownership-history
            { vehicle-id: vehicle-id, sequence: transfer-sequence }
            {
                previous-owner: current-owner,
                new-owner: new-owner,
                transfer-block: stacks-block-height,
                transfer-price: price
            }
        )
        
        (map-set vehicles
            { vehicle-id: vehicle-id }
            (merge vehicle-data { 
                owner: new-owner, 
                last-updated: stacks-block-height 
            })
        )
        
        (map-set vehicle-transfer-count
            { vehicle-id: vehicle-id }
            { count: (+ transfer-sequence u1) }
        )
        
        (update-owner-count current-owner false)
        (update-owner-count new-owner true)
        
        (ok true)
    )
)

(define-public (update-vehicle-status (vehicle-id uint) (new-status (string-ascii 20)))
    (let
        (
            (vehicle-data (unwrap! (map-get? vehicles { vehicle-id: vehicle-id }) err-not-found))
        )
        (asserts! (is-eq tx-sender (get owner vehicle-data)) err-unauthorized)
        
        (map-set vehicles
            { vehicle-id: vehicle-id }
            (merge vehicle-data { 
                status: new-status, 
                last-updated: stacks-block-height 
            })
        )
        
        (ok true)
    )
)

(define-public (update-vehicle-mileage (vehicle-id uint) (new-mileage uint))
    (let
        (
            (vehicle-data (unwrap! (map-get? vehicles { vehicle-id: vehicle-id }) err-not-found))
        )
        (asserts! (is-eq tx-sender (get owner vehicle-data)) err-unauthorized)
        (asserts! (>= new-mileage (get mileage vehicle-data)) err-invalid-vehicle)
        
        (map-set vehicles
            { vehicle-id: vehicle-id }
            (merge vehicle-data { 
                mileage: new-mileage, 
                last-updated: stacks-block-height 
            })
        )
        
        (ok true)
    )
)

(define-public (deactivate-vehicle (vehicle-id uint))
    (let
        (
            (vehicle-data (unwrap! (map-get? vehicles { vehicle-id: vehicle-id }) err-not-found))
            (owner (get owner vehicle-data))
        )
        (asserts! (is-eq tx-sender owner) err-unauthorized)
        (asserts! (get is-active vehicle-data) err-invalid-status)
        
        (map-set vehicles
            { vehicle-id: vehicle-id }
            (merge vehicle-data { 
                is-active: false, 
                last-updated: stacks-block-height,
                status: "deactivated"
            })
        )
        
        (let
            (
                (owner-data (default-to { vehicle-count: u0, active-count: u0 } 
                    (map-get? owner-vehicles { owner: owner })))
            )
            (map-set owner-vehicles
                { owner: owner }
                { 
                    vehicle-count: (get vehicle-count owner-data),
                    active-count: (- (get active-count owner-data) u1)
                }
            )
        )
        
        (ok true)
    )
)

(define-public (reactivate-vehicle (vehicle-id uint))
    (let
        (
            (vehicle-data (unwrap! (map-get? vehicles { vehicle-id: vehicle-id }) err-not-found))
            (owner (get owner vehicle-data))
        )
        (asserts! (is-eq tx-sender owner) err-unauthorized)
        (asserts! (not (get is-active vehicle-data)) err-invalid-status)
        
        (map-set vehicles
            { vehicle-id: vehicle-id }
            (merge vehicle-data { 
                is-active: true, 
                last-updated: stacks-block-height,
                status: "active"
            })
        )
        
        (let
            (
                (owner-data (default-to { vehicle-count: u0, active-count: u0 } 
                    (map-get? owner-vehicles { owner: owner })))
            )
            (map-set owner-vehicles
                { owner: owner }
                { 
                    vehicle-count: (get vehicle-count owner-data),
                    active-count: (+ (get active-count owner-data) u1)
                }
            )
        )
        
        (ok true)
    )
)

(define-public (register-fleet-operator (operator principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        
        (map-set fleet-operators
            { operator: operator }
            {
                is-authorized: true,
                registration-date: stacks-block-height,
                total-vehicles: u0
            }
        )
        
        (ok true)
    )
)

;; Private functions

(define-private (update-owner-count (owner principal) (is-adding bool))
    (let
        (
            (current-data (default-to 
                { vehicle-count: u0, active-count: u0 }
                (map-get? owner-vehicles { owner: owner })
            ))
        )
        (map-set owner-vehicles
            { owner: owner }
            {
                vehicle-count: (if is-adding 
                    (+ (get vehicle-count current-data) u1)
                    (- (get vehicle-count current-data) u1)
                ),
                active-count: (if is-adding 
                    (+ (get active-count current-data) u1)
                    (- (get active-count current-data) u1)
                )
            }
        )
    )
)

