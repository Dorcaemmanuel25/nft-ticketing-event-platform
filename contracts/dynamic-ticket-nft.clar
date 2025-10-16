
;; Dynamic Ticket NFT Contract
;; Implements NFT-based event tickets with transfer restrictions and royalty mechanisms

;; Import NFT trait
(impl-trait 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM.sip-009.nft-trait)

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-token-owner (err u101))
(define-constant err-invalid-price (err u102))
(define-constant err-listing-exists (err u103))
(define-constant err-ticket-used (err u104))
(define-constant err-transfer-blocked (err u105))

;; Data Variables
(define-data-var last-token-id uint u0)
(define-data-var royalty-percentage uint u5) ;; 5% royalty

;; Data Maps
(define-map token-uris {token-id: uint} {uri: (string-ascii 256)})
(define-map token-metadata {token-id: uint} {
    event-id: uint,
    ticket-type: (string-ascii 10),
    used: bool,
    transferable: bool
})
(define-map market-listings {token-id: uint} {price: uint, seller: principal})
(define-map token-owners {token-id: uint} {owner: principal})

;; Private Functions
(define-private (is-owner (token-id uint))
    (let ((owner (unwrap! (get owner (map-get? token-owners {token-id: token-id})) false)))
        (is-eq tx-sender owner)))

(define-private (can-transfer (token-id uint))
    (let ((metadata (unwrap! (map-get? token-metadata {token-id: token-id}) false)))
        (and (get transferable metadata) (not (get used metadata)))))

;; Public Functions
(define-public (mint (recipient principal) (event-id uint) (ticket-type (string-ascii 10)) (uri (string-ascii 256)))
    (let ((token-id (+ (var-get last-token-id) u1)))
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (map-set token-uris {token-id: token-id} {uri: uri})
        (map-set token-metadata {token-id: token-id} {
            event-id: event-id,
            ticket-type: ticket-type,
            used: false,
            transferable: true
        })
        (map-set token-owners {token-id: token-id} {owner: recipient})
        (var-set last-token-id token-id)
        (ok token-id)))

(define-public (transfer (token-id uint) (sender principal) (recipient principal))
    (let ((current-owner (unwrap! (get owner (map-get? token-owners {token-id: token-id})) err-not-token-owner)))
        (asserts! (is-eq tx-sender current-owner) err-not-token-owner)
        (asserts! (can-transfer token-id) err-transfer-blocked)
        (map-set token-owners {token-id: token-id} {owner: recipient})
        (ok true)))

(define-public (list-ticket (token-id uint) (price uint))
    (let ((current-owner (unwrap! (get owner (map-get? token-owners {token-id: token-id})) err-not-token-owner)))
        (asserts! (> price u0) err-invalid-price)
        (asserts! (is-eq tx-sender current-owner) err-not-token-owner)
        (asserts! (is-none (map-get? market-listings {token-id: token-id})) err-listing-exists)
        (map-set market-listings {token-id: token-id} {price: price, seller: tx-sender})
        (ok true)))

(define-public (unlist-ticket (token-id uint))
    (let ((listing (unwrap! (map-get? market-listings {token-id: token-id}) err-not-token-owner)))
        (asserts! (is-eq tx-sender (get seller listing)) err-not-token-owner)
        (map-delete market-listings {token-id: token-id})
        (ok true)))

(define-public (buy-ticket (token-id uint))
    (let (
        (listing (unwrap! (map-get? market-listings {token-id: token-id}) err-not-token-owner))
        (price (get price listing))
        (seller (get seller listing))
        (royalty (/ (* price (var-get royalty-percentage)) u100))
    )
        (try! (stx-transfer? price tx-sender seller))
        (try! (stx-transfer? royalty tx-sender contract-owner))
        (try! (transfer token-id seller tx-sender))
        (map-delete market-listings {token-id: token-id})
        (ok true)))

(define-public (mark-ticket-used (token-id uint))
    (let ((metadata (unwrap! (map-get? token-metadata {token-id: token-id}) err-not-token-owner)))
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (not (get used metadata)) err-ticket-used)
        (map-set token-metadata {token-id: token-id} 
            (merge metadata {used: true, transferable: false}))
        (ok true)))

;; Read-only Functions
;; NFT-trait required functions
(define-read-only (get-last-token-id)
    (ok (var-get last-token-id)))

(define-read-only (get-token-uri (token-id uint))
    (let ((uri-data (map-get? token-uris {token-id: token-id})))
        (match uri-data
            token (ok (some (get uri token)))
            (ok none))))

(define-read-only (get-owner (token-id uint))
    (let ((owner-data (map-get? token-owners {token-id: token-id})))
        (match owner-data
            token (ok (some (get owner token)))
            (ok none))))

(define-read-only (get-listing (token-id uint))
    (map-get? market-listings {token-id: token-id}))

(define-read-only (get-ticket-details (token-id uint))
    (map-get? token-metadata {token-id: token-id}))
