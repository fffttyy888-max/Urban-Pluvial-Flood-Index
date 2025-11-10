;; QPE Oracle Contract
;; MRMS/NEXRAD QPE and nowcasts at sub-hourly cadence
;; Manages quantitative precipitation estimation data from weather radar systems

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-invalid-data-provider (err u101))
(define-constant err-invalid-precipitation (err u102))
(define-constant err-invalid-timestamp (err u103))
(define-constant err-data-already-exists (err u104))
(define-constant err-no-data-found (err u105))
(define-constant err-invalid-location (err u106))

;; Data Variables
(define-data-var next-reading-id uint u0)
(define-data-var total-readings uint u0)
(define-data-var last-update-block uint u0)

;; Data Maps

;; Authorized data providers (weather stations/services)
(define-map authorized-providers principal bool)

;; Precipitation readings: reading-id -> reading data
(define-map precipitation-readings
  uint
  {
    provider: principal,
    location-lat: int,
    location-lon: int,
    precipitation-mm: uint,
    duration-minutes: uint,
    timestamp: uint,
    block-height: uint,
    data-source: (string-ascii 20)
  }
)

;; Location-based latest reading: location-key -> reading-id
(define-map location-latest-reading
  { lat: int, lon: int }
  uint
)

;; Temporal index: timestamp -> list of reading-ids
(define-map temporal-index
  uint
  (list 100 uint)
)

;; Provider statistics
(define-map provider-stats
  principal
  {
    total-submissions: uint,
    first-submission-block: uint,
    last-submission-block: uint
  }
)

;; Read-only functions

;; Get precipitation reading by ID
(define-read-only (get-reading (reading-id uint))
  (map-get? precipitation-readings reading-id)
)

;; Get latest reading for a location
(define-read-only (get-latest-reading-for-location (lat int) (lon int))
  (match (map-get? location-latest-reading { lat: lat, lon: lon })
    reading-id (map-get? precipitation-readings reading-id)
    none
  )
)

;; Get readings by timestamp
(define-read-only (get-readings-by-timestamp (timestamp uint))
  (map-get? temporal-index timestamp)
)

;; Check if provider is authorized
(define-read-only (is-authorized-provider (provider principal))
  (default-to false (map-get? authorized-providers provider))
)

;; Get provider statistics
(define-read-only (get-provider-stats (provider principal))
  (map-get? provider-stats provider)
)

;; Get contract statistics
(define-read-only (get-contract-stats)
  {
    total-readings: (var-get total-readings),
    next-reading-id: (var-get next-reading-id),
    last-update-block: (var-get last-update-block)
  }
)

;; Get next reading ID
(define-read-only (get-next-reading-id)
  (var-get next-reading-id)
)

;; Calculate rainfall intensity (mm/hour)
(define-read-only (calculate-intensity (precipitation-mm uint) (duration-minutes uint))
  (if (is-eq duration-minutes u0)
    u0
    (/ (* precipitation-mm u60) duration-minutes)
  )
)

;; Public functions

;; Submit precipitation reading
(define-public (submit-reading
  (location-lat int)
  (location-lon int)
  (precipitation-mm uint)
  (duration-minutes uint)
  (timestamp uint)
  (data-source (string-ascii 20))
)
  (let
    (
      (reading-id (var-get next-reading-id))
      (caller tx-sender)
    )
    ;; Validate provider authorization
    (asserts! (is-authorized-provider caller) err-invalid-data-provider)
    
    ;; Validate data
    (asserts! (and (>= location-lat -90000000) (<= location-lat 90000000)) err-invalid-location)
    (asserts! (and (>= location-lon -180000000) (<= location-lon 180000000)) err-invalid-location)
    (asserts! (<= precipitation-mm u1000) err-invalid-precipitation)
    (asserts! (and (>= duration-minutes u5) (<= duration-minutes u60)) err-invalid-precipitation)
    (asserts! (> timestamp u0) err-invalid-timestamp)
    
    ;; Store reading
    (map-set precipitation-readings reading-id
      {
        provider: caller,
        location-lat: location-lat,
        location-lon: location-lon,
        precipitation-mm: precipitation-mm,
        duration-minutes: duration-minutes,
        timestamp: timestamp,
        block-height: stacks-block-height,
        data-source: data-source
      }
    )
    
    ;; Update location index
    (map-set location-latest-reading
      { lat: location-lat, lon: location-lon }
      reading-id
    )
    
    ;; Update temporal index
    (match (map-get? temporal-index timestamp)
      existing-list (map-set temporal-index timestamp (unwrap-panic (as-max-len? (append existing-list reading-id) u100)))
      (map-set temporal-index timestamp (list reading-id))
    )
    
    ;; Update provider stats
    (match (map-get? provider-stats caller)
      existing-stats (map-set provider-stats caller
        {
          total-submissions: (+ (get total-submissions existing-stats) u1),
          first-submission-block: (get first-submission-block existing-stats),
          last-submission-block: stacks-block-height
        }
      )
      (map-set provider-stats caller
        {
          total-submissions: u1,
          first-submission-block: stacks-block-height,
          last-submission-block: stacks-block-height
        }
      )
    )
    
    ;; Update contract state
    (var-set next-reading-id (+ reading-id u1))
    (var-set total-readings (+ (var-get total-readings) u1))
    (var-set last-update-block stacks-block-height)
    
    (ok reading-id)
  )
)

;; Add authorized provider
(define-public (add-provider (provider principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set authorized-providers provider true))
  )
)

;; Remove authorized provider
(define-public (remove-provider (provider principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-delete authorized-providers provider))
  )
)

;; Initialize contract owner as first provider
(map-set authorized-providers contract-owner true)

;; title: qpe-oracle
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

