;; title: planToken
;; version: 1.0.0
;; summary: Tokenizes architectural blueprints as non-fungible IP assets
;; description: NFT contract for architectural blueprints with automated licensing fee collection and distribution

;; traits
;; This contract is compatible with SIP-009 NFT standard

;; token definitions
(define-non-fungible-token blueprint uint)

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-token-owner (err u101))
(define-constant err-token-exists (err u102))
(define-constant err-token-not-found (err u103))
(define-constant err-invalid-license (err u104))
(define-constant err-insufficient-payment (err u105))
(define-constant err-transfer-failed (err u106))
(define-constant err-not-licensed (err u107))

;; data vars
(define-data-var last-token-id uint u0)
(define-data-var platform-fee-percentage uint u5) ;; 5% platform fee

;; data maps
;; Store blueprint metadata
(define-map blueprint-metadata
    uint
    {
        title: (string-ascii 100),
        uri: (string-ascii 256),
        creator: principal,
        creation-date: uint
    }
)

;; Track licensing terms for each blueprint
(define-map licensing-terms
    uint
    {
        license-fee: uint,
        royalty-percentage: uint,
        active: bool
    }
)

;; Track issued licenses (blueprint-id + licensee)
(define-map licenses
    { blueprint-id: uint, licensee: principal }
    {
        license-type: (string-ascii 50),
        issue-date: uint,
        expiry-date: (optional uint),
        active: bool
    }
)

;; Track derivatives created from blueprints
(define-map derivatives
    uint
    {
        original-blueprint: uint,
        creator: principal,
        creation-date: uint
    }
)

;; Track total royalties earned per blueprint
(define-map royalty-earnings
    uint
    uint
)

;; public functions

;; Mint a new blueprint NFT
(define-public (mint-blueprint (title (string-ascii 100)) (uri (string-ascii 256)) (license-fee uint) (royalty-percentage uint))
    (let
        (
            (token-id (+ (var-get last-token-id) u1))
        )
        (asserts! (<= royalty-percentage u50) err-invalid-license) ;; Max 50% royalty
        (try! (nft-mint? blueprint token-id tx-sender))
        (map-set blueprint-metadata token-id {
            title: title,
            uri: uri,
            creator: tx-sender,
            creation-date: stacks-block-height
        })
        (map-set licensing-terms token-id {
            license-fee: license-fee,
            royalty-percentage: royalty-percentage,
            active: true
        })
        (map-set royalty-earnings token-id u0)
        (var-set last-token-id token-id)
        (ok token-id)
    )
)

;; Purchase a license to use a blueprint
(define-public (purchase-license (blueprint-id uint) (license-type (string-ascii 50)) (expiry-date (optional uint)))
    (let
        (
            (terms (unwrap! (map-get? licensing-terms blueprint-id) err-token-not-found))
            (metadata (unwrap! (map-get? blueprint-metadata blueprint-id) err-token-not-found))
            (license-fee (get license-fee terms))
            (platform-fee (/ (* license-fee (var-get platform-fee-percentage)) u100))
            (creator-payment (- license-fee platform-fee))
        )
        (asserts! (get active terms) err-invalid-license)
        (asserts! (>= (stx-get-balance tx-sender) license-fee) err-insufficient-payment)

        ;; Transfer license fee to creator
        (try! (stx-transfer? creator-payment tx-sender (get creator metadata)))

        ;; Transfer platform fee to contract owner
        (try! (stx-transfer? platform-fee tx-sender contract-owner))

        ;; Issue the license
        (map-set licenses { blueprint-id: blueprint-id, licensee: tx-sender } {
            license-type: license-type,
            issue-date: stacks-block-height,
            expiry-date: expiry-date,
            active: true
        })

        (ok true)
    )
)

;; Register a derivative work and pay royalties
(define-public (register-derivative (original-blueprint uint) (royalty-amount uint))
    (let
        (
            (terms (unwrap! (map-get? licensing-terms original-blueprint) err-token-not-found))
            (metadata (unwrap! (map-get? blueprint-metadata original-blueprint) err-token-not-found))
            (license (unwrap! (map-get? licenses { blueprint-id: original-blueprint, licensee: tx-sender }) err-not-licensed))
            (royalty-percentage (get royalty-percentage terms))
            (calculated-royalty (/ (* royalty-amount royalty-percentage) u100))
            (platform-fee (/ (* calculated-royalty (var-get platform-fee-percentage)) u100))
            (creator-royalty (- calculated-royalty platform-fee))
            (current-earnings (default-to u0 (map-get? royalty-earnings original-blueprint)))
            (derivative-id (+ (var-get last-token-id) u1))
        )
        (asserts! (get active license) err-not-licensed)
        (asserts! (>= (stx-get-balance tx-sender) calculated-royalty) err-insufficient-payment)

        ;; Transfer royalty to original creator
        (try! (stx-transfer? creator-royalty tx-sender (get creator metadata)))

        ;; Transfer platform fee
        (try! (stx-transfer? platform-fee tx-sender contract-owner))

        ;; Record derivative
        (map-set derivatives derivative-id {
            original-blueprint: original-blueprint,
            creator: tx-sender,
            creation-date: stacks-block-height
        })

        ;; Update royalty earnings
        (map-set royalty-earnings original-blueprint (+ current-earnings creator-royalty))

        (ok derivative-id)
    )
)

;; Transfer blueprint NFT
(define-public (transfer (token-id uint) (sender principal) (recipient principal))
    (begin
        (asserts! (is-eq tx-sender sender) err-not-token-owner)
        (try! (nft-transfer? blueprint token-id sender recipient))
        (ok true)
    )
)

;; Update licensing terms (only token owner)
(define-public (update-licensing-terms (token-id uint) (new-license-fee uint) (new-royalty-percentage uint))
    (let
        (
            (token-owner (unwrap! (nft-get-owner? blueprint token-id) err-token-not-found))
        )
        (asserts! (is-eq tx-sender token-owner) err-not-token-owner)
        (asserts! (<= new-royalty-percentage u50) err-invalid-license)
        (map-set licensing-terms token-id {
            license-fee: new-license-fee,
            royalty-percentage: new-royalty-percentage,
            active: true
        })
        (ok true)
    )
)

;; Toggle license availability
(define-public (toggle-licensing (token-id uint))
    (let
        (
            (token-owner (unwrap! (nft-get-owner? blueprint token-id) err-token-not-found))
            (current-terms (unwrap! (map-get? licensing-terms token-id) err-token-not-found))
        )
        (asserts! (is-eq tx-sender token-owner) err-not-token-owner)
        (map-set licensing-terms token-id (merge current-terms { active: (not (get active current-terms)) }))
        (ok true)
    )
)

;; Revoke a license (only token owner)
(define-public (revoke-license (blueprint-id uint) (licensee principal))
    (let
        (
            (token-owner (unwrap! (nft-get-owner? blueprint blueprint-id) err-token-not-found))
            (license (unwrap! (map-get? licenses { blueprint-id: blueprint-id, licensee: licensee }) err-invalid-license))
        )
        (asserts! (is-eq tx-sender token-owner) err-not-token-owner)
        (map-set licenses { blueprint-id: blueprint-id, licensee: licensee } (merge license { active: false }))
        (ok true)
    )
)

;; Update platform fee (only contract owner)
(define-public (set-platform-fee (new-fee-percentage uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (<= new-fee-percentage u20) err-invalid-license) ;; Max 20% platform fee
        (var-set platform-fee-percentage new-fee-percentage)
        (ok true)
    )
)

;; read only functions

;; Get the last minted token ID
(define-read-only (get-last-token-id)
    (ok (var-get last-token-id))
)

;; Get blueprint metadata
(define-read-only (get-blueprint-metadata (token-id uint))
    (ok (map-get? blueprint-metadata token-id))
)

;; Get licensing terms
(define-read-only (get-licensing-terms (token-id uint))
    (ok (map-get? licensing-terms token-id))
)

;; Check if address has a valid license
(define-read-only (has-valid-license (blueprint-id uint) (licensee principal))
    (match (map-get? licenses { blueprint-id: blueprint-id, licensee: licensee })
        license (ok (and
            (get active license)
            (match (get expiry-date license)
                expiry (< stacks-block-height expiry)
                true
            )
        ))
        (ok false)
    )
)

;; Get license details
(define-read-only (get-license (blueprint-id uint) (licensee principal))
    (ok (map-get? licenses { blueprint-id: blueprint-id, licensee: licensee }))
)

;; Get derivative information
(define-read-only (get-derivative (derivative-id uint))
    (ok (map-get? derivatives derivative-id))
)

;; Get total royalties earned for a blueprint
(define-read-only (get-royalty-earnings (blueprint-id uint))
    (ok (default-to u0 (map-get? royalty-earnings blueprint-id)))
)

;; Get platform fee percentage
(define-read-only (get-platform-fee)
    (ok (var-get platform-fee-percentage))
)

;; Get token owner
(define-read-only (get-owner (token-id uint))
    (ok (nft-get-owner? blueprint token-id))
)

;; Get token URI
(define-read-only (get-token-uri (token-id uint))
    (ok (some (get uri (default-to
        { title: "", uri: "", creator: contract-owner, creation-date: u0 }
        (map-get? blueprint-metadata token-id)
    ))))
)

;; SIP-009 NFT trait functions
(define-read-only (get-last-token-id-sip009)
    (ok (var-get last-token-id))
)

(define-read-only (get-token-uri-sip009 (token-id uint))
    (ok (some (get uri (default-to
        { title: "", uri: "", creator: contract-owner, creation-date: u0 }
        (map-get? blueprint-metadata token-id)
    ))))
)

(define-read-only (get-owner-sip009 (token-id uint))
    (ok (nft-get-owner? blueprint token-id))
)
