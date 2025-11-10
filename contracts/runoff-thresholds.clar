;; Runoff Thresholds Contract
;; Return-period mapping for 5-60 min durations
;; Defines critical rainfall thresholds that trigger insurance payouts

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-invalid-duration (err u201))
(define-constant err-invalid-return-period (err u202))
(define-constant err-invalid-threshold (err u203))
(define-constant err-threshold-not-found (err u204))
(define-constant err-invalid-location-id (err u205))
(define-constant err-location-exists (err u206))

;; Return period constants (in years)
(define-constant return-period-2-year u2)
(define-constant return-period-5-year u5)
(define-constant return-period-10-year u10)
(define-constant return-period-25-year u25)
(define-constant return-period-50-year u50)
(define-constant return-period-100-year u100)

;; Duration constants (in minutes)
(define-constant duration-5-min u5)
(define-constant duration-10-min u10)
(define-constant duration-15-min u15)
(define-constant duration-30-min u30)
(define-constant duration-60-min u60)

;; Data Variables
(define-data-var next-location-id uint u0)
(define-data-var total-locations uint u0)
(define-data-var last-threshold-update uint u0)

;; Data Maps

;; Location registry
(define-map location-registry
  uint
  {
    name: (string-ascii 50),
    lat: int,
    lon: int,
    urban-type: (string-ascii 20),
    drainage-capacity: uint,
    active: bool
  }
)

;; Thresholds: location-id + duration + return-period -> precipitation threshold (mm)
(define-map rainfall-thresholds
  {
    location-id: uint,
    duration-minutes: uint,
    return-period-years: uint
  }
  uint
)

;; Design standards: location-id -> design standard return period
(define-map design-standards
  uint
  uint
)

;; Read-only functions

;; Get location info
(define-read-only (get-location (location-id uint))
  (map-get? location-registry location-id)
)

;; Get threshold for specific parameters
(define-read-only (get-threshold (location-id uint) (duration-minutes uint) (return-period-years uint))
  (map-get? rainfall-thresholds
    {
      location-id: location-id,
      duration-minutes: duration-minutes,
      return-period-years: return-period-years
    }
  )
)

;; Get design standard for location
(define-read-only (get-design-standard (location-id uint))
  (map-get? design-standards location-id)
)

;; Check if rainfall exceeds threshold
(define-read-only (exceeds-threshold
  (location-id uint)
  (duration-minutes uint)
  (return-period-years uint)
  (observed-precipitation-mm uint)
)
  (match (get-threshold location-id duration-minutes return-period-years)
    threshold-value (>= observed-precipitation-mm threshold-value)
    false
  )
)

;; Check if rainfall exceeds design standard
(define-read-only (exceeds-design-standard
  (location-id uint)
  (duration-minutes uint)
  (observed-precipitation-mm uint)
)
  (match (get-design-standard location-id)
    design-return-period
      (match (get-threshold location-id duration-minutes design-return-period)
        threshold-value (>= observed-precipitation-mm threshold-value)
        false
      )
    false
  )
)

;; Calculate exceedance factor (how many times threshold was exceeded)
(define-read-only (calculate-exceedance-factor
  (location-id uint)
  (duration-minutes uint)
  (return-period-years uint)
  (observed-precipitation-mm uint)
)
  (match (get-threshold location-id duration-minutes return-period-years)
    threshold-value
      (if (> threshold-value u0)
        (/ (* observed-precipitation-mm u100) threshold-value)
        u0
      )
    u0
  )
)

;; Get all standard durations
(define-read-only (get-standard-durations)
  (list duration-5-min duration-10-min duration-15-min duration-30-min duration-60-min)
)

;; Get all return periods
(define-read-only (get-return-periods)
  (list return-period-2-year return-period-5-year return-period-10-year
        return-period-25-year return-period-50-year return-period-100-year)
)

;; Get contract statistics
(define-read-only (get-contract-stats)
  {
    total-locations: (var-get total-locations),
    next-location-id: (var-get next-location-id),
    last-threshold-update: (var-get last-threshold-update)
  }
)

;; Validate duration
(define-read-only (is-valid-duration (duration uint))
  (or
    (is-eq duration duration-5-min)
    (is-eq duration duration-10-min)
    (is-eq duration duration-15-min)
    (is-eq duration duration-30-min)
    (is-eq duration duration-60-min)
  )
)

;; Validate return period
(define-read-only (is-valid-return-period (return-period uint))
  (or
    (is-eq return-period return-period-2-year)
    (is-eq return-period return-period-5-year)
    (is-eq return-period return-period-10-year)
    (is-eq return-period return-period-25-year)
    (is-eq return-period return-period-50-year)
    (is-eq return-period return-period-100-year)
  )
)

;; Public functions

;; Register new location
(define-public (register-location
  (name (string-ascii 50))
  (lat int)
  (lon int)
  (urban-type (string-ascii 20))
  (drainage-capacity uint)
)
  (let
    (
      (location-id (var-get next-location-id))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set location-registry location-id
      {
        name: name,
        lat: lat,
        lon: lon,
        urban-type: urban-type,
        drainage-capacity: drainage-capacity,
        active: true
      }
    )
    
    (var-set next-location-id (+ location-id u1))
    (var-set total-locations (+ (var-get total-locations) u1))
    
    (ok location-id)
  )
)

;; Set threshold for location
(define-public (set-threshold
  (location-id uint)
  (duration-minutes uint)
  (return-period-years uint)
  (threshold-mm uint)
)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-valid-duration duration-minutes) err-invalid-duration)
    (asserts! (is-valid-return-period return-period-years) err-invalid-return-period)
    (asserts! (> threshold-mm u0) err-invalid-threshold)
    (asserts! (is-some (map-get? location-registry location-id)) err-invalid-location-id)
    
    (map-set rainfall-thresholds
      {
        location-id: location-id,
        duration-minutes: duration-minutes,
        return-period-years: return-period-years
      }
      threshold-mm
    )
    
    (var-set last-threshold-update stacks-block-height)
    (ok true)
  )
)

;; Set design standard for location
(define-public (set-design-standard (location-id uint) (return-period-years uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-valid-return-period return-period-years) err-invalid-return-period)
    (asserts! (is-some (map-get? location-registry location-id)) err-invalid-location-id)
    
    (ok (map-set design-standards location-id return-period-years))
  )
)

;; Update location status
(define-public (update-location-status (location-id uint) (active bool))
  (let
    (
      (location (unwrap! (map-get? location-registry location-id) err-invalid-location-id))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (ok (map-set location-registry location-id
      (merge location { active: active })
    ))
  )
)

;; title: runoff-thresholds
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

