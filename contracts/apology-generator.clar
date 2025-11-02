;; title: apology-generator
;; version: 1.0.0
;; summary: Drafts heartfelt postmortems with tasteful ASCII art
;; description: A smart contract for creating, managing, and archiving incident postmortem reports
;; with automated formatting, version control, and comprehensive incident tracking capabilities.

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-already-exists (err u202))
(define-constant err-unauthorized (err u203))
(define-constant err-invalid-status (err u204))
(define-constant err-empty-field (err u205))
(define-constant err-invalid-category (err u206))

;; Postmortem statuses
(define-constant status-draft u1)
(define-constant status-published u2)
(define-constant status-archived u3)

;; Incident categories
(define-constant category-database u1)
(define-constant category-network u2)
(define-constant category-application u3)
(define-constant category-infrastructure u4)
(define-constant category-security u5)
(define-constant category-other u6)

;; Data Variables
(define-data-var postmortem-counter uint u0)
(define-data-var total-postmortems uint u0)
(define-data-var published-count uint u0)
(define-data-var archived-count uint u0)

;; Data Maps
(define-map postmortems
  { postmortem-id: uint }
  {
    title: (string-ascii 128),
    incident-date: uint,
    category: uint,
    root-cause: (string-ascii 512),
    resolution: (string-ascii 512),
    created-by: principal,
    created-at: uint,
    status: uint,
    published-at: (optional uint),
    archived-at: (optional uint),
    version: uint
  }
)

(define-map postmortem-metadata
  { postmortem-id: uint }
  {
    affected-users: uint,
    downtime-minutes: uint,
    detected-by: (string-ascii 64),
    ascii-art: (string-ascii 256)
  }
)

(define-map user-postmortems
  { user: principal }
  { count: uint, published: uint }
)

(define-map category-counts
  { category: uint }
  { count: uint }
)

;; Private Functions
(define-private (is-valid-category (cat uint))
  (or
    (is-eq cat category-database)
    (or
      (is-eq cat category-network)
      (or
        (is-eq cat category-application)
        (or
          (is-eq cat category-infrastructure)
          (or
            (is-eq cat category-security)
            (is-eq cat category-other)
          )
        )
      )
    )
  )
)

(define-private (increment-category-count (category uint))
  (let
    (
      (current-count (default-to { count: u0 } (map-get? category-counts { category: category })))
    )
    (map-set category-counts
      { category: category }
      { count: (+ (get count current-count) u1) }
    )
  )
)

(define-private (update-user-postmortem-stats (user principal) (is-published bool))
  (let
    (
      (current-stats (default-to 
        { count: u0, published: u0 }
        (map-get? user-postmortems { user: user })
      ))
    )
    (map-set user-postmortems
      { user: user }
      {
        count: (+ (get count current-stats) u1),
        published: (if is-published (+ (get published current-stats) u1) (get published current-stats))
      }
    )
  )
)

;; Public Functions
(define-public (create-postmortem 
  (title (string-ascii 128))
  (incident-date uint)
  (category uint)
  (root-cause (string-ascii 512))
  (resolution (string-ascii 512))
)
  (let
    (
      (postmortem-id (+ (var-get postmortem-counter) u1))
    )
    (asserts! (> (len title) u0) err-empty-field)
    (asserts! (> (len root-cause) u0) err-empty-field)
    (asserts! (> (len resolution) u0) err-empty-field)
    (asserts! (is-valid-category category) err-invalid-category)
    
    (map-set postmortems
      { postmortem-id: postmortem-id }
      {
        title: title,
        incident-date: incident-date,
        category: category,
        root-cause: root-cause,
        resolution: resolution,
        created-by: tx-sender,
        created-at: stacks-block-height,
        status: status-draft,
        published-at: none,
        archived-at: none,
        version: u1
      }
    )
    
    ;; Initialize metadata with default values
    (map-set postmortem-metadata
      { postmortem-id: postmortem-id }
      {
        affected-users: u0,
        downtime-minutes: u0,
        detected-by: "",
        ascii-art: "[===] System Incident Report [===]"
      }
    )
    
    ;; Update counters
    (var-set postmortem-counter postmortem-id)
    (var-set total-postmortems (+ (var-get total-postmortems) u1))
    
    ;; Update category and user stats
    (increment-category-count category)
    (update-user-postmortem-stats tx-sender false)
    
    (ok postmortem-id)
  )
)

(define-public (publish-postmortem (postmortem-id uint))
  (let
    (
      (postmortem (unwrap! (map-get? postmortems { postmortem-id: postmortem-id }) err-not-found))
    )
    (asserts! (is-eq (get created-by postmortem) tx-sender) err-unauthorized)
    (asserts! (is-eq (get status postmortem) status-draft) err-invalid-status)
    
    (map-set postmortems
      { postmortem-id: postmortem-id }
      (merge postmortem {
        status: status-published,
        published-at: (some stacks-block-height)
      })
    )
    
    (var-set published-count (+ (var-get published-count) u1))
    (update-user-postmortem-stats tx-sender true)
    
    (ok true)
  )
)

(define-public (archive-postmortem (postmortem-id uint))
  (let
    (
      (postmortem (unwrap! (map-get? postmortems { postmortem-id: postmortem-id }) err-not-found))
    )
    (asserts! (is-eq (get created-by postmortem) tx-sender) err-unauthorized)
    (asserts! (is-eq (get status postmortem) status-published) err-invalid-status)
    
    (map-set postmortems
      { postmortem-id: postmortem-id }
      (merge postmortem {
        status: status-archived,
        archived-at: (some stacks-block-height)
      })
    )
    
    (var-set archived-count (+ (var-get archived-count) u1))
    (ok true)
  )
)

(define-public (update-postmortem-metadata
  (postmortem-id uint)
  (affected-users uint)
  (downtime-minutes uint)
  (detected-by (string-ascii 64))
  (ascii-art (string-ascii 256))
)
  (let
    (
      (postmortem (unwrap! (map-get? postmortems { postmortem-id: postmortem-id }) err-not-found))
    )
    (asserts! (is-eq (get created-by postmortem) tx-sender) err-unauthorized)
    
    (map-set postmortem-metadata
      { postmortem-id: postmortem-id }
      {
        affected-users: affected-users,
        downtime-minutes: downtime-minutes,
        detected-by: detected-by,
        ascii-art: ascii-art
      }
    )
    
    (ok true)
  )
)

(define-public (update-postmortem-version (postmortem-id uint))
  (let
    (
      (postmortem (unwrap! (map-get? postmortems { postmortem-id: postmortem-id }) err-not-found))
    )
    (asserts! (is-eq (get created-by postmortem) tx-sender) err-unauthorized)
    (asserts! (is-eq (get status postmortem) status-draft) err-invalid-status)
    
    (map-set postmortems
      { postmortem-id: postmortem-id }
      (merge postmortem {
        version: (+ (get version postmortem) u1)
      })
    )
    
    (ok true)
  )
)

;; Read-Only Functions
(define-read-only (get-postmortem (postmortem-id uint))
  (ok (map-get? postmortems { postmortem-id: postmortem-id }))
)

(define-read-only (get-postmortem-metadata (postmortem-id uint))
  (ok (map-get? postmortem-metadata { postmortem-id: postmortem-id }))
)

(define-read-only (get-user-stats (user principal))
  (ok (map-get? user-postmortems { user: user }))
)

(define-read-only (get-category-count (category uint))
  (ok (map-get? category-counts { category: category }))
)

(define-read-only (get-global-stats)
  (ok {
    total-postmortems: (var-get total-postmortems),
    published-count: (var-get published-count),
    archived-count: (var-get archived-count),
    draft-count: (- (- (var-get total-postmortems) (var-get published-count)) (var-get archived-count))
  })
)

(define-read-only (get-postmortem-status (postmortem-id uint))
  (match (map-get? postmortems { postmortem-id: postmortem-id })
    postmortem (ok (get status postmortem))
    err-not-found
  )
)

(define-read-only (is-postmortem-published (postmortem-id uint))
  (match (map-get? postmortems { postmortem-id: postmortem-id })
    postmortem (ok (is-eq (get status postmortem) status-published))
    err-not-found
  )
)

(define-read-only (get-postmortem-counter)
  (ok (var-get postmortem-counter))
)

