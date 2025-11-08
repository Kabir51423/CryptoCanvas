;; PixelForge - Digital Art Collection Management
;; A decentralized art portfolio and collection system built on Stacks blockchain

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_ARTWORK_NOT_FOUND (err u101))
(define-constant ERR_ARTWORK_ALREADY_EXISTS (err u102))
(define-constant ERR_INVALID_PARAMS (err u103))
(define-constant ERR_GALLERY_NOT_FOUND (err u104))
(define-constant ERR_INSUFFICIENT_PERMISSIONS (err u105))
(define-constant ERR_GALLERY_ARCHIVED (err u106))
(define-constant ERR_INVALID_SIGNATURE (err u107))

;; Data structures
(define-map galleries 
    { gallery-id: uint } 
    { 
        curator: principal,
        title: (string-ascii 64),
        created-at: uint,
        is-archived: bool,
        view-count: uint
    }
)

(define-map artworks
    { gallery-id: uint, artwork-id: (string-ascii 32) }
    {
        artwork-hash: (buff 32),
        description: (string-ascii 256),
        created-at: uint,
        last-viewed: uint,
        privacy-level: uint
    }
)

(define-map curator-rights
    { gallery-id: uint, collaborator: principal }
    { 
        permission-tier: uint,
        granted-at: uint,
        granted-by: principal
    }
)

(define-map user-galleries
    { user: principal }
    { gallery-ids: (list 100 uint) }
)

;; Data variables
(define-data-var next-gallery-id uint u1)
(define-data-var platform-frozen bool false)

;; Permission tiers
(define-constant TIER_VIEWER u1)
(define-constant TIER_CONTRIBUTOR u2)
(define-constant TIER_CURATOR u3)

;; Private functions
(define-private (is-contract-owner)
    (is-eq tx-sender CONTRACT_OWNER)
)

(define-private (is-gallery-curator (gallery-id uint))
    (match (map-get? galleries { gallery-id: gallery-id })
        gallery-data (is-eq tx-sender (get curator gallery-data))
        false
    )
)

(define-private (has-curator-rights (gallery-id uint) (collaborator principal) (required-tier uint))
    (or 
        (is-gallery-curator gallery-id)
        (match (map-get? curator-rights { gallery-id: gallery-id, collaborator: collaborator })
            rights-data (>= (get permission-tier rights-data) required-tier)
            false
        )
    )
)

(define-private (is-gallery-archived (gallery-id uint))
    (match (map-get? galleries { gallery-id: gallery-id })
        gallery-data (get is-archived gallery-data)
        true
    )
)

(define-private (increment-view-count (gallery-id uint))
    (match (map-get? galleries { gallery-id: gallery-id })
        gallery-data 
        (map-set galleries 
            { gallery-id: gallery-id }
            (merge gallery-data { view-count: (+ (get view-count gallery-data) u1) })
        )
        false
    )
)

(define-private (add-gallery-to-user-list (user principal) (gallery-id uint))
    (let ((current-galleries (default-to { gallery-ids: (list) } (map-get? user-galleries { user: user }))))
        (map-set user-galleries
            { user: user }
            { gallery-ids: (unwrap-panic (as-max-len? (append (get gallery-ids current-galleries) gallery-id) u100)) }
        )
    )
)

;; Validation functions
(define-private (validate-artwork-hash (artwork-hash (buff 32)))
    (> (len artwork-hash) u0)
)

(define-private (validate-description (description (string-ascii 256)))
    true ;; Description can be empty, just needs to be valid string-ascii
)

(define-private (validate-artwork-id (artwork-id (string-ascii 32)))
    (> (len artwork-id) u0)
)

(define-private (validate-collaborator (collaborator principal))
    (not (is-eq collaborator tx-sender))
)

;; Public functions

;; Create a new gallery
(define-public (create-gallery (title (string-ascii 64)))
    (let ((gallery-id (var-get next-gallery-id)))
        (asserts! (not (var-get platform-frozen)) ERR_UNAUTHORIZED)
        (asserts! (> (len title) u0) ERR_INVALID_PARAMS)
        
        (map-set galleries
            { gallery-id: gallery-id }
            {
                curator: tx-sender,
                title: title,
                created-at: block-height,
                is-archived: false,
                view-count: u0
            }
        )
        
        (add-gallery-to-user-list tx-sender gallery-id)
        (var-set next-gallery-id (+ gallery-id u1))
        
        (ok gallery-id)
    )
)

;; Add artwork to gallery
(define-public (add-artwork 
    (gallery-id uint) 
    (artwork-id (string-ascii 32)) 
    (artwork-hash (buff 32))
    (description (string-ascii 256))
    (privacy-level uint)
)
    (begin
        (asserts! (not (var-get platform-frozen)) ERR_UNAUTHORIZED)
        (asserts! (has-curator-rights gallery-id tx-sender TIER_CONTRIBUTOR) ERR_INSUFFICIENT_PERMISSIONS)
        (asserts! (not (is-gallery-archived gallery-id)) ERR_GALLERY_ARCHIVED)
        
        ;; Validate input parameters
        (asserts! (validate-artwork-id artwork-id) ERR_INVALID_PARAMS)
        (asserts! (validate-artwork-hash artwork-hash) ERR_INVALID_PARAMS)
        (asserts! (validate-description description) ERR_INVALID_PARAMS)
        (asserts! (<= privacy-level u3) ERR_INVALID_PARAMS)
        
        ;; Check if artwork already exists
        (asserts! (is-none (map-get? artworks { gallery-id: gallery-id, artwork-id: artwork-id })) ERR_ARTWORK_ALREADY_EXISTS)
        
        (map-set artworks
            { gallery-id: gallery-id, artwork-id: artwork-id }
            {
                artwork-hash: artwork-hash,
                description: description,
                created-at: block-height,
                last-viewed: block-height,
                privacy-level: privacy-level
            }
        )
        
        (increment-view-count gallery-id)
        (ok true)
    )
)

;; View artwork details
(define-public (view-artwork (gallery-id uint) (artwork-id (string-ascii 32)))
    (begin
        (asserts! (not (var-get platform-frozen)) ERR_UNAUTHORIZED)
        (asserts! (has-curator-rights gallery-id tx-sender TIER_VIEWER) ERR_INSUFFICIENT_PERMISSIONS)
        (asserts! (not (is-gallery-archived gallery-id)) ERR_GALLERY_ARCHIVED)
        
        ;; Validate artwork-id
        (asserts! (validate-artwork-id artwork-id) ERR_INVALID_PARAMS)
        
        (match (map-get? artworks { gallery-id: gallery-id, artwork-id: artwork-id })
            artwork-data
            (begin
                (map-set artworks
                    { gallery-id: gallery-id, artwork-id: artwork-id }
                    (merge artwork-data { last-viewed: block-height })
                )
                (increment-view-count gallery-id)
                (ok artwork-data)
            )
            ERR_ARTWORK_NOT_FOUND
        )
    )
)

;; Update artwork description
(define-public (update-artwork-description 
    (gallery-id uint) 
    (artwork-id (string-ascii 32))
    (new-description (string-ascii 256))
)
    (begin
        (asserts! (not (var-get platform-frozen)) ERR_UNAUTHORIZED)
        (asserts! (has-curator-rights gallery-id tx-sender TIER_CONTRIBUTOR) ERR_INSUFFICIENT_PERMISSIONS)
        (asserts! (not (is-gallery-archived gallery-id)) ERR_GALLERY_ARCHIVED)
        
        ;; Validate inputs
        (asserts! (validate-artwork-id artwork-id) ERR_INVALID_PARAMS)
        (asserts! (validate-description new-description) ERR_INVALID_PARAMS)
        
        (match (map-get? artworks { gallery-id: gallery-id, artwork-id: artwork-id })
            artwork-data
            (begin
                (map-set artworks
                    { gallery-id: gallery-id, artwork-id: artwork-id }
                    (merge artwork-data { 
                        description: new-description,
                        last-viewed: block-height 
                    })
                )
                (ok true)
            )
            ERR_ARTWORK_NOT_FOUND
        )
    )
)

;; Remove artwork from gallery
(define-public (remove-artwork (gallery-id uint) (artwork-id (string-ascii 32)))
    (begin
        (asserts! (not (var-get platform-frozen)) ERR_UNAUTHORIZED)
        (asserts! (has-curator-rights gallery-id tx-sender TIER_CURATOR) ERR_INSUFFICIENT_PERMISSIONS)
        (asserts! (not (is-gallery-archived gallery-id)) ERR_GALLERY_ARCHIVED)
        
        ;; Validate artwork-id
        (asserts! (validate-artwork-id artwork-id) ERR_INVALID_PARAMS)
        
        (asserts! (is-some (map-get? artworks { gallery-id: gallery-id, artwork-id: artwork-id })) ERR_ARTWORK_NOT_FOUND)
        
        (map-delete artworks { gallery-id: gallery-id, artwork-id: artwork-id })
        (ok true)
    )
)

;; Grant curator rights to collaborator
(define-public (grant-curator-rights 
    (gallery-id uint) 
    (collaborator principal) 
    (permission-tier uint)
)
    (begin
        (asserts! (not (var-get platform-frozen)) ERR_UNAUTHORIZED)
        (asserts! (is-gallery-curator gallery-id) ERR_INSUFFICIENT_PERMISSIONS)
        (asserts! (<= permission-tier TIER_CURATOR) ERR_INVALID_PARAMS)
        (asserts! (not (is-eq collaborator tx-sender)) ERR_INVALID_PARAMS)
        
        (map-set curator-rights
            { gallery-id: gallery-id, collaborator: collaborator }
            {
                permission-tier: permission-tier,
                granted-at: block-height,
                granted-by: tx-sender
            }
        )
        
        (add-gallery-to-user-list collaborator gallery-id)
        (ok true)
    )
)

;; Revoke curator rights from collaborator
(define-public (revoke-curator-rights (gallery-id uint) (collaborator principal))
    (begin
        (asserts! (not (var-get platform-frozen)) ERR_UNAUTHORIZED)
        (asserts! (is-gallery-curator gallery-id) ERR_INSUFFICIENT_PERMISSIONS)
        
        ;; Validate collaborator input
        (asserts! (not (is-eq collaborator tx-sender)) ERR_INVALID_PARAMS)
        
        (map-delete curator-rights { gallery-id: gallery-id, collaborator: collaborator })
        (ok true)
    )
)

;; Archive/unarchive a gallery
(define-public (set-gallery-archive (gallery-id uint) (archived bool))
    (begin
        (asserts! (not (var-get platform-frozen)) ERR_UNAUTHORIZED)
        (asserts! (has-curator-rights gallery-id tx-sender TIER_CURATOR) ERR_INSUFFICIENT_PERMISSIONS)
        
        (match (map-get? galleries { gallery-id: gallery-id })
            gallery-data
            (begin
                (map-set galleries
                    { gallery-id: gallery-id }
                    (merge gallery-data { is-archived: archived })
                )
                (ok true)
            )
            ERR_GALLERY_NOT_FOUND
        )
    )
)

;; Transfer gallery curatorship
(define-public (transfer-curatorship (gallery-id uint) (new-curator principal))
    (begin
        (asserts! (not (var-get platform-frozen)) ERR_UNAUTHORIZED)
        (asserts! (is-gallery-curator gallery-id) ERR_INSUFFICIENT_PERMISSIONS)
        (asserts! (not (is-eq new-curator tx-sender)) ERR_INVALID_PARAMS)
        
        (match (map-get? galleries { gallery-id: gallery-id })
            gallery-data
            (begin
                (map-set galleries
                    { gallery-id: gallery-id }
                    (merge gallery-data { curator: new-curator })
                )
                (add-gallery-to-user-list new-curator gallery-id)
                (ok true)
            )
            ERR_GALLERY_NOT_FOUND
        )
    )
)

;; Freeze platform (contract owner only)
(define-public (freeze-platform (frozen bool))
    (begin
        (asserts! (is-contract-owner) ERR_UNAUTHORIZED)
        (var-set platform-frozen frozen)
        (ok true)
    )
)

;; Read-only functions

;; Get gallery information
(define-read-only (get-gallery-info (gallery-id uint))
    (map-get? galleries { gallery-id: gallery-id })
)

;; Get curator rights for collaborator
(define-read-only (get-curator-rights (gallery-id uint) (collaborator principal))
    (map-get? curator-rights { gallery-id: gallery-id, collaborator: collaborator })
)

;; Get user's galleries
(define-read-only (get-user-galleries (user principal))
    (map-get? user-galleries { user: user })
)

;; Check if artwork exists
(define-read-only (artwork-exists (gallery-id uint) (artwork-id (string-ascii 32)))
    (is-some (map-get? artworks { gallery-id: gallery-id, artwork-id: artwork-id }))
)

;; Get next gallery ID
(define-read-only (get-next-gallery-id)
    (var-get next-gallery-id)
)

;; Check if platform is frozen
(define-read-only (is-platform-frozen)
    (var-get platform-frozen)
)