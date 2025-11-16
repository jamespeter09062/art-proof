;; ArtProof - On-Chain Artist Portfolio System
;; Immutable creative ownership registry for artists

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_NOT_FOUND (err u101))
(define-constant ERR_ALREADY_EXISTS (err u102))
(define-constant ERR_INVALID_INPUT (err u103))
(define-constant ERR_NOT_OWNER (err u104))
(define-constant ERR_ARTWORK_LOCKED (err u105))
(define-constant ERR_PROFILE_NOT_FOUND (err u106))
(define-constant ERR_TRANSFER_FAILED (err u107))
(define-constant ERR_INVALID_EDITION (err u108))

;; Data Variables
(define-data-var artwork-counter uint u0)
(define-data-var profile-counter uint u0)
(define-data-var transfer-counter uint u0)
(define-data-var contract-paused bool false)

;; Data Maps

;; Core artwork registry
(define-map artworks
  { artwork-id: uint }
  {
    creator: principal,
    title: (string-utf8 256),
    description: (string-utf8 1024),
    medium: (string-utf8 64),
    creation-date: uint,
    ipfs-hash: (optional (string-ascii 128)),
    dimensions: (optional (string-utf8 64)),
    edition-number: uint,
    edition-total: uint,
    is-physical: bool,
    category: (string-utf8 32),
    locked: bool,
    registered-at: uint
  }
)

;; Artist profiles
(define-map artist-profiles
  { artist: principal }
  {
    profile-id: uint,
    name: (string-utf8 128),
    bio: (string-utf8 512),
    website: (optional (string-utf8 256)),
    artwork-count: uint,
    verified: bool,
    created-at: uint
  }
)

;; Current ownership tracking
(define-map artwork-owners
  { artwork-id: uint }
  { owner: principal, acquired-at: uint }
)

;; Transfer history for provenance
(define-map transfer-history
  { transfer-id: uint }
  {
    artwork-id: uint,
    from: principal,
    to: principal,
    transferred-at: uint,
    note: (optional (string-utf8 256))
  }
)

;; Mapping artworks to transfer history
(define-map artwork-transfers
  { artwork-id: uint, index: uint }
  { transfer-id: uint }
)

;; Track transfer count per artwork
(define-map artwork-transfer-counts
  { artwork-id: uint }
  { count: uint }
)

;; Artist statistics
(define-map artist-stats
  { artist: principal }
  {
    total-artworks: uint,
    total-transfers: uint,
    active-ownership: uint
  }
)

;; Read-only functions

(define-read-only (get-artwork (artwork-id uint))
  (map-get? artworks { artwork-id: artwork-id })
)

(define-read-only (get-artwork-owner (artwork-id uint))
  (map-get? artwork-owners { artwork-id: artwork-id })
)

(define-read-only (get-artist-profile (artist principal))
  (map-get? artist-profiles { artist: artist })
)

(define-read-only (get-transfer-record (transfer-id uint))
  (map-get? transfer-history { transfer-id: transfer-id })
)

(define-read-only (get-artwork-transfer-at-index (artwork-id uint) (index uint))
  (match (map-get? artwork-transfers { artwork-id: artwork-id, index: index })
    transfer-entry (map-get? transfer-history { transfer-id: (get transfer-id transfer-entry) })
    none
  )
)

(define-read-only (get-artwork-transfer-count (artwork-id uint))
  (default-to 
    { count: u0 }
    (map-get? artwork-transfer-counts { artwork-id: artwork-id })
  )
)

(define-read-only (get-artist-stats (artist principal))
  (map-get? artist-stats { artist: artist })
)

(define-read-only (get-current-artwork-counter)
  (var-get artwork-counter)
)

(define-read-only (get-current-profile-counter)
  (var-get profile-counter)
)

(define-read-only (verify-ownership (artwork-id uint) (claimed-owner principal))
  (match (map-get? artwork-owners { artwork-id: artwork-id })
    owner-record (ok (is-eq (get owner owner-record) claimed-owner))
    ERR_NOT_FOUND
  )
)

(define-read-only (verify-creator (artwork-id uint) (claimed-creator principal))
  (match (map-get? artworks { artwork-id: artwork-id })
    artwork (ok (is-eq (get creator artwork) claimed-creator))
    ERR_NOT_FOUND
  )
)

(define-read-only (is-contract-paused)
  (var-get contract-paused)
)

(define-read-only (get-artwork-provenance (artwork-id uint))
  (let
    (
      (transfer-count (get count (get-artwork-transfer-count artwork-id)))
    )
    (ok {
      artwork-id: artwork-id,
      total-transfers: transfer-count
    })
  )
)

;; Private helper functions

(define-private (increment-artwork-counter)
  (let ((current (var-get artwork-counter)))
    (var-set artwork-counter (+ current u1))
    current
  )
)

(define-private (increment-profile-counter)
  (let ((current (var-get profile-counter)))
    (var-set profile-counter (+ current u1))
    current
  )
)

(define-private (increment-transfer-counter)
  (let ((current (var-get transfer-counter)))
    (var-set transfer-counter (+ current u1))
    current
  )
)

(define-private (update-artist-artwork-count (artist principal) (increment bool))
  (match (map-get? artist-profiles { artist: artist })
    profile 
      (let 
        (
          (current-count (get artwork-count profile))
          (new-count (if increment (+ current-count u1) (- current-count u1)))
        )
        (map-set artist-profiles
          { artist: artist }
          (merge profile { artwork-count: new-count })
        )
        (ok true)
      )
    ERR_PROFILE_NOT_FOUND
  )
)

(define-private (record-transfer-history (artwork-id uint) (from principal) (to principal) (note (optional (string-utf8 256))))
  (let
    (
      (transfer-id (increment-transfer-counter))
      (current-count (get count (get-artwork-transfer-count artwork-id)))
    )
    (map-set transfer-history
      { transfer-id: transfer-id }
      {
        artwork-id: artwork-id,
        from: from,
        to: to,
        transferred-at: stacks-block-height,
        note: note
      }
    )
    (map-set artwork-transfers
      { artwork-id: artwork-id, index: current-count }
      { transfer-id: transfer-id }
    )
    (map-set artwork-transfer-counts
      { artwork-id: artwork-id }
      { count: (+ current-count u1) }
    )
    (ok transfer-id)
  )
)

;; Public functions

(define-public (create-artist-profile 
    (name (string-utf8 128)) 
    (bio (string-utf8 512)) 
    (website (optional (string-utf8 256))))
  (let
    (
      (profile-id (increment-profile-counter))
    )
    (asserts! (not (is-contract-paused)) ERR_UNAUTHORIZED)
    (asserts! (is-none (map-get? artist-profiles { artist: tx-sender })) ERR_ALREADY_EXISTS)
    (asserts! (> (len name) u0) ERR_INVALID_INPUT)
    
    (map-set artist-profiles
      { artist: tx-sender }
      {
        profile-id: profile-id,
        name: name,
        bio: bio,
        website: website,
        artwork-count: u0,
        verified: false,
        created-at: stacks-block-height
      }
    )
    (map-set artist-stats
      { artist: tx-sender }
      {
        total-artworks: u0,
        total-transfers: u0,
        active-ownership: u0
      }
    )
    (ok profile-id)
  )
)

(define-public (update-artist-profile
    (name (string-utf8 128))
    (bio (string-utf8 512))
    (website (optional (string-utf8 256))))
  (match (map-get? artist-profiles { artist: tx-sender })
    profile
      (begin
        (asserts! (not (is-contract-paused)) ERR_UNAUTHORIZED)
        (asserts! (> (len name) u0) ERR_INVALID_INPUT)
        (map-set artist-profiles
          { artist: tx-sender }
          (merge profile {
            name: name,
            bio: bio,
            website: website
          })
        )
        (ok true)
      )
    ERR_PROFILE_NOT_FOUND
  )
)

(define-public (register-artwork
    (title (string-utf8 256))
    (description (string-utf8 1024))
    (medium (string-utf8 64))
    (creation-date uint)
    (ipfs-hash (optional (string-ascii 128)))
    (dimensions (optional (string-utf8 64)))
    (edition-number uint)
    (edition-total uint)
    (is-physical bool)
    (category (string-utf8 32)))
  (let
    (
      (artwork-id (increment-artwork-counter))
    )
    (asserts! (not (is-contract-paused)) ERR_UNAUTHORIZED)
    (asserts! (> (len title) u0) ERR_INVALID_INPUT)
    (asserts! (> (len medium) u0) ERR_INVALID_INPUT)
    (asserts! (or (is-eq edition-total u0) (and (> edition-total u0) (<= edition-number edition-total))) ERR_INVALID_EDITION)
    (asserts! (is-some (map-get? artist-profiles { artist: tx-sender })) ERR_PROFILE_NOT_FOUND)
    
    (map-set artworks
      { artwork-id: artwork-id }
      {
        creator: tx-sender,
        title: title,
        description: description,
        medium: medium,
        creation-date: creation-date,
        ipfs-hash: ipfs-hash,
        dimensions: dimensions,
        edition-number: edition-number,
        edition-total: edition-total,
        is-physical: is-physical,
        category: category,
        locked: false,
        registered-at: stacks-block-height
      }
    )
    (map-set artwork-owners
      { artwork-id: artwork-id }
      { owner: tx-sender, acquired-at: stacks-block-height }
    )
    (map-set artwork-transfer-counts
      { artwork-id: artwork-id }
      { count: u0 }
    )
    (try! (update-artist-artwork-count tx-sender true))
    (ok artwork-id)
  )
)

(define-public (update-artwork-metadata
    (artwork-id uint)
    (title (string-utf8 256))
    (description (string-utf8 1024))
    (dimensions (optional (string-utf8 64))))
  (match (map-get? artworks { artwork-id: artwork-id })
    artwork
      (begin
        (asserts! (not (is-contract-paused)) ERR_UNAUTHORIZED)
        (asserts! (is-eq (get creator artwork) tx-sender) ERR_NOT_OWNER)
        (asserts! (not (get locked artwork)) ERR_ARTWORK_LOCKED)
        (asserts! (> (len title) u0) ERR_INVALID_INPUT)
        (map-set artworks
          { artwork-id: artwork-id }
          (merge artwork {
            title: title,
            description: description,
            dimensions: dimensions
          })
        )
        (ok true)
      )
    ERR_NOT_FOUND
  )
)

(define-public (transfer-artwork-ownership
    (artwork-id uint)
    (new-owner principal)
    (note (optional (string-utf8 256))))
  (match (map-get? artwork-owners { artwork-id: artwork-id })
    owner-record
      (begin
        (asserts! (not (is-contract-paused)) ERR_UNAUTHORIZED)
        (asserts! (is-eq (get owner owner-record) tx-sender) ERR_NOT_OWNER)
        (asserts! (not (is-eq tx-sender new-owner)) ERR_INVALID_INPUT)
        (map-set artwork-owners
          { artwork-id: artwork-id }
          { owner: new-owner, acquired-at: stacks-block-height }
        )
        (unwrap-panic (record-transfer-history artwork-id tx-sender new-owner note))
        (ok true)
      )
    ERR_NOT_FOUND
  )
)

(define-public (lock-artwork (artwork-id uint))
  (match (map-get? artworks { artwork-id: artwork-id })
    artwork
      (begin
        (asserts! (is-eq (get creator artwork) tx-sender) ERR_NOT_OWNER)
        (asserts! (not (get locked artwork)) ERR_ARTWORK_LOCKED)
        (map-set artworks
          { artwork-id: artwork-id }
          (merge artwork { locked: true })
        )
        (ok true)
      )
    ERR_NOT_FOUND
  )
)

(define-public (unlock-artwork (artwork-id uint))
  (match (map-get? artworks { artwork-id: artwork-id })
    artwork
      (begin
        (asserts! (is-eq (get creator artwork) tx-sender) ERR_NOT_OWNER)
        (asserts! (get locked artwork) ERR_INVALID_INPUT)
        (map-set artworks
          { artwork-id: artwork-id }
          (merge artwork { locked: false })
        )
        (ok true)
      )
    ERR_NOT_FOUND
  )
)

;; Admin functions

(define-public (pause-contract)
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (var-set contract-paused true)
    (ok true)
  )
)

(define-public (unpause-contract)
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (var-set contract-paused false)
    (ok true)
  )
)

(define-public (verify-artist (artist principal))
  (match (map-get? artist-profiles { artist: artist })
    profile
      (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (map-set artist-profiles
          { artist: artist }
          (merge profile { verified: true })
        )
        (ok true)
      )
    ERR_PROFILE_NOT_FOUND
  )
)

;; title: artist-portfolio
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

