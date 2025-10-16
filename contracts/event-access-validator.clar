
;; Event Access Validator Contract
;; Manages event access control and attendance tracking

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-event-not-found (err u101))
(define-constant err-ticket-not-found (err u102))
(define-constant err-invalid-ticket (err u103))
(define-constant err-ticket-used (err u104))
(define-constant err-event-ended (err u105))
(define-constant err-unauthorized (err u106))

;; Data Variables
(define-data-var last-event-id uint u0)

;; Data Maps
(define-map events {event-id: uint} {
    name: (string-ascii 50),
    start-time: uint,
    end-time: uint,
    venue: (string-ascii 50),
    active: bool
})

(define-map event-validators {event-id: uint, validator: principal} {
    active: bool
})

(define-map attendance-records {event-id: uint, token-id: uint} {
    check-in-time: uint,
    validator: principal
})

;; Private Functions
(define-private (is-valid-event (event-id uint))
    (match (map-get? events {event-id: event-id})
        event (get active event)
        false))

(define-private (is-event-validator (event-id uint))
    (match (map-get? event-validators {event-id: event-id, validator: tx-sender})
        validator (get active validator)
        false))

(define-private (can-check-in (event-id uint) (token-id uint))
    (match (map-get? events {event-id: event-id})
        event (and 
            (get active event)
(<= (get start-time event) burn-block-height)
(>= (get end-time event) burn-block-height)
            (is-none (map-get? attendance-records {event-id: event-id, token-id: token-id})))
        false))

;; Public Functions
(define-public (create-event (name (string-ascii 50)) (start-time uint) (end-time uint) (venue (string-ascii 50)))
    (let ((event-id (+ (var-get last-event-id) u1)))
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (> end-time start-time) err-invalid-ticket)
        (map-set events {event-id: event-id} {
            name: name,
            start-time: start-time,
            end-time: end-time,
            venue: venue,
            active: true
        })
        (var-set last-event-id event-id)
        (ok event-id)))

(define-public (update-event (event-id uint) (active bool))
    (let ((event (unwrap! (map-get? events {event-id: event-id}) err-event-not-found)))
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (map-set events {event-id: event-id}
            (merge event {active: active}))
        (ok true)))

(define-public (add-event-validator (event-id uint) (validator principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (is-valid-event event-id) err-event-not-found)
        (map-set event-validators {event-id: event-id, validator: validator} {active: true})
        (ok true)))

(define-public (remove-event-validator (event-id uint) (validator principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (is-valid-event event-id) err-event-not-found)
        (map-delete event-validators {event-id: event-id, validator: validator})
        (ok true)))

(define-public (check-in-attendee (event-id uint) (token-id uint))
    (let ((ticket-details (contract-call? .dynamic-ticket-nft get-ticket-details token-id)))
        (asserts! (is-event-validator event-id) err-unauthorized)
        (asserts! (is-some ticket-details) err-ticket-not-found)
        (asserts! (can-check-in event-id token-id) err-ticket-used)
        (try! (contract-call? .dynamic-ticket-nft mark-ticket-used token-id))
(map-set attendance-records {event-id: event-id, token-id: token-id} {
            check-in-time: burn-block-height,
            validator: tx-sender
        })
        (ok true)))

;; Read-only Functions
(define-read-only (get-event (event-id uint))
    (map-get? events {event-id: event-id}))

(define-read-only (get-attendance-record (event-id uint) (token-id uint))
    (map-get? attendance-records {event-id: event-id, token-id: token-id}))

(define-read-only (is-validator (event-id uint) (validator principal))
    (match (map-get? event-validators {event-id: event-id, validator: validator})
        status (get active status)
        false))
