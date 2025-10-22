;; title: MicroMove
;; version: 1.0.0
;; summary: Urban mobility synthetic tracking system for e-scooters, bike-shares, and last-mile transportation
;; description: A smart contract to track and analyze urban mobility metrics including vehicle deployments,
;;              usage statistics, and transportation patterns across different zones and operators.

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-invalid-params (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-unauthorized (err u104))

;; Vehicle types
(define-constant vehicle-type-escooter u1)
(define-constant vehicle-type-bike u2)
(define-constant vehicle-type-ebike u3)
(define-constant vehicle-type-other u4)

;; data vars
;;
(define-data-var total-operators uint u0)
(define-data-var total-zones uint u0)
(define-data-var total-vehicles uint u0)
(define-data-var total-trips uint u0)

;; data maps
;;

;; Operator registry - tracks mobility service operators
(define-map operators
    principal
    {
        name: (string-ascii 50),
        registered-at: uint,
        active: bool,
        total-vehicles: uint,
        total-trips: uint
    }
)

;; Zone registry - geographic zones for mobility tracking
(define-map zones
    uint ;; zone-id
    {
        name: (string-ascii 50),
        created-by: principal,
        active: bool,
        total-vehicles: uint,
        total-trips: uint
    }
)

;; Vehicle registry - individual vehicles tracked on-chain
(define-map vehicles
    uint ;; vehicle-id
    {
        operator: principal,
        vehicle-type: uint,
        zone-id: uint,
        status: (string-ascii 20), ;; "available", "in-use", "maintenance", "retired"
        total-trips: uint,
        total-distance: uint, ;; in meters
        last-updated: uint
    }
)

;; Trip records - synthetic tracking of transportation usage
(define-map trips
    uint ;; trip-id
    {
        vehicle-id: uint,
        operator: principal,
        zone-id: uint,
        distance: uint, ;; in meters
        duration: uint, ;; in seconds
        timestamp: uint,
        vehicle-type: uint
    }
)

;; Zone statistics - aggregated metrics per zone
(define-map zone-stats
    { zone-id: uint, vehicle-type: uint }
    {
        total-trips: uint,
        total-distance: uint,
        active-vehicles: uint
    }
)

;; Operator authorization - control who can submit data
(define-map authorized-operators
    principal
    bool
)

;; public functions
;;

;; Register a new mobility operator
(define-public (register-operator (name (string-ascii 50)))
    (let
        (
            (caller tx-sender)
        )
        (asserts! (is-none (map-get? operators caller)) err-already-exists)
        (map-set operators caller {
            name: name,
            registered-at: stacks-block-height,
            active: true,
            total-vehicles: u0,
            total-trips: u0
        })
        (var-set total-operators (+ (var-get total-operators) u1))
        (ok true)
    )
)

;; Create a new geographic zone
(define-public (create-zone (zone-id uint) (name (string-ascii 50)))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (is-none (map-get? zones zone-id)) err-already-exists)
        (map-set zones zone-id {
            name: name,
            created-by: tx-sender,
            active: true,
            total-vehicles: u0,
            total-trips: u0
        })
        (var-set total-zones (+ (var-get total-zones) u1))
        (ok true)
    )
)

;; Register a new vehicle
(define-public (register-vehicle (vehicle-id uint) (vehicle-type uint) (zone-id uint))
    (let
        (
            (operator tx-sender)
            (operator-data (unwrap! (map-get? operators operator) err-unauthorized))
        )
        (asserts! (get active operator-data) err-unauthorized)
        (asserts! (is-some (map-get? zones zone-id)) err-not-found)
        (asserts! (is-none (map-get? vehicles vehicle-id)) err-already-exists)
        (asserts! (or (is-eq vehicle-type vehicle-type-escooter)
                      (is-eq vehicle-type vehicle-type-bike)
                      (is-eq vehicle-type vehicle-type-ebike)
                      (is-eq vehicle-type vehicle-type-other)) err-invalid-params)

        ;; Register vehicle
        (map-set vehicles vehicle-id {
            operator: operator,
            vehicle-type: vehicle-type,
            zone-id: zone-id,
            status: "available",
            total-trips: u0,
            total-distance: u0,
            last-updated: stacks-block-height
        })

        ;; Update operator stats
        (map-set operators operator
            (merge operator-data { total-vehicles: (+ (get total-vehicles operator-data) u1) })
        )

        ;; Update zone stats
        (unwrap! (update-zone-vehicle-count zone-id u1) err-not-found)

        (var-set total-vehicles (+ (var-get total-vehicles) u1))
        (ok true)
    )
)

;; Record a completed trip
(define-public (record-trip (trip-id uint) (vehicle-id uint) (distance uint) (duration uint) (zone-id uint))
    (let
        (
            (vehicle-data (unwrap! (map-get? vehicles vehicle-id) err-not-found))
            (operator (get operator vehicle-data))
            (vehicle-type (get vehicle-type vehicle-data))
            (operator-data (unwrap! (map-get? operators operator) err-not-found))
        )
        (asserts! (is-eq tx-sender operator) err-unauthorized)
        (asserts! (is-none (map-get? trips trip-id)) err-already-exists)
        (asserts! (> distance u0) err-invalid-params)
        (asserts! (> duration u0) err-invalid-params)

        ;; Record trip
        (map-set trips trip-id {
            vehicle-id: vehicle-id,
            operator: operator,
            zone-id: zone-id,
            distance: distance,
            duration: duration,
            timestamp: stacks-block-height,
            vehicle-type: vehicle-type
        })

        ;; Update vehicle stats
        (map-set vehicles vehicle-id
            (merge vehicle-data {
                total-trips: (+ (get total-trips vehicle-data) u1),
                total-distance: (+ (get total-distance vehicle-data) distance),
                last-updated: stacks-block-height
            })
        )

        ;; Update operator stats
        (map-set operators operator
            (merge operator-data { total-trips: (+ (get total-trips operator-data) u1) })
        )

        ;; Update zone trip count
        (unwrap! (update-zone-trip-count zone-id u1) err-not-found)

        ;; Update zone statistics
        (unwrap! (update-zone-statistics zone-id vehicle-type distance u1) err-not-found)

        (var-set total-trips (+ (var-get total-trips) u1))
        (ok true)
    )
)

;; Update vehicle status
(define-public (update-vehicle-status (vehicle-id uint) (new-status (string-ascii 20)))
    (let
        (
            (vehicle-data (unwrap! (map-get? vehicles vehicle-id) err-not-found))
        )
        (asserts! (is-eq tx-sender (get operator vehicle-data)) err-unauthorized)
        (map-set vehicles vehicle-id
            (merge vehicle-data {
                status: new-status,
                last-updated: stacks-block-height
            })
        )
        (ok true)
    )
)

;; Deactivate operator (owner only)
(define-public (deactivate-operator (operator principal))
    (let
        (
            (operator-data (unwrap! (map-get? operators operator) err-not-found))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (map-set operators operator
            (merge operator-data { active: false })
        )
        (ok true)
    )
)

;; read only functions
;;

;; Get operator information
(define-read-only (get-operator (operator principal))
    (map-get? operators operator)
)

;; Get zone information
(define-read-only (get-zone (zone-id uint))
    (map-get? zones zone-id)
)

;; Get vehicle information
(define-read-only (get-vehicle (vehicle-id uint))
    (map-get? vehicles vehicle-id)
)

;; Get trip information
(define-read-only (get-trip (trip-id uint))
    (map-get? trips trip-id)
)

;; Get zone statistics for specific vehicle type
(define-read-only (get-zone-stats (zone-id uint) (vehicle-type uint))
    (map-get? zone-stats { zone-id: zone-id, vehicle-type: vehicle-type })
)

;; Get total operators
(define-read-only (get-total-operators)
    (ok (var-get total-operators))
)

;; Get total zones
(define-read-only (get-total-zones)
    (ok (var-get total-zones))
)

;; Get total vehicles
(define-read-only (get-total-vehicles)
    (ok (var-get total-vehicles))
)

;; Get total trips
(define-read-only (get-total-trips)
    (ok (var-get total-trips))
)

;; Check if caller is contract owner
(define-read-only (is-contract-owner (caller principal))
    (ok (is-eq caller contract-owner))
)

;; private functions
;;

;; Update zone vehicle count
(define-private (update-zone-vehicle-count (zone-id uint) (increment uint))
    (let
        (
            (zone-data (unwrap! (map-get? zones zone-id) err-not-found))
        )
        (map-set zones zone-id
            (merge zone-data { total-vehicles: (+ (get total-vehicles zone-data) increment) })
        )
        (ok true)
    )
)

;; Update zone trip count
(define-private (update-zone-trip-count (zone-id uint) (increment uint))
    (let
        (
            (zone-data (unwrap! (map-get? zones zone-id) err-not-found))
        )
        (map-set zones zone-id
            (merge zone-data { total-trips: (+ (get total-trips zone-data) increment) })
        )
        (ok true)
    )
)

;; Update zone statistics for vehicle type
(define-private (update-zone-statistics (zone-id uint) (vehicle-type uint) (distance uint) (trip-count uint))
    (let
        (
            (current-stats (default-to
                { total-trips: u0, total-distance: u0, active-vehicles: u0 }
                (map-get? zone-stats { zone-id: zone-id, vehicle-type: vehicle-type })
            ))
        )
        (map-set zone-stats { zone-id: zone-id, vehicle-type: vehicle-type }
            {
                total-trips: (+ (get total-trips current-stats) trip-count),
                total-distance: (+ (get total-distance current-stats) distance),
                active-vehicles: (get active-vehicles current-stats)
            }
        )
        (ok true)
    )
)
