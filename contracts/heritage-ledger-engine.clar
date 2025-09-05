;; Heritage-Ledger-Engine: Distributed Provenance Management System
;; Blockchain-powered infrastructure for managing valuable item documentation
;; and ownership transitions through immutable ledger technology

;; =========================================================
;; Section A: System Administration Framework  
;; =========================================================

;; Primary system administrator designation
(define-constant master-administrator tx-sender)

;; Global registry counter for documented items
(define-data-var total-registered-items uint u0)

;; =========================================================
;; Section B: System Response Codes and Fixed Values
;; =========================================================

;; Response codes for transaction outcomes
(define-constant response-malformed-input (err u415))
(define-constant response-inadequate-dimensions (err u416)) 
(define-constant response-permission-violation (err u417))
(define-constant response-resource-missing (err u410))
(define-constant response-record-conflict (err u411))
(define-constant response-naming-violation (err u412))
(define-constant response-authority-required (err u413))
(define-constant response-forbidden-operation (err u414))
(define-constant response-format-violation (err u418))

;; =========================================================
;; Section C: Core Data Architecture
;; =========================================================

;; Central repository for documented heritage items
(define-map heritage-registry
  { item-reference: uint }
  {
    item-designation: (string-ascii 64),
    present-guardian: principal,
    physical-dimensions: uint,
    registration-height: uint,
    detailed-summary: (string-ascii 128),
    category-labels: (list 10 (string-ascii 32))
  }
)

;; Registry of certified validation specialists
(define-map certified-validators
  { validator-address: principal }
  { certification-status: bool }
)

;; Historical validation records storage
(define-map validation-chronicles
  { item-reference: uint }
  {
    authenticity-confirmed: bool,
    validated-by-expert: principal,
    validation-height: uint,
    expert-commentary: (string-ascii 256)
  }
)

;; Access control matrix for item visibility
(define-map access-control-matrix
  { item-reference: uint, accessor: principal }
  { access-granted: bool }
)

;; =========================================================
;; Section D: Internal Processing Functions
;; =========================================================

;; Extracts recorded dimensions from heritage item
(define-private (extract-item-dimensions (item-ref uint))
  (default-to u0
    (get physical-dimensions
      (map-get? heritage-registry { item-reference: item-ref })
    )
  )
)

;; Validates category label format compliance
(define-private (validate-category-format (category-tag (string-ascii 32)))
  (and
    (> (len category-tag) u0)
    (< (len category-tag) u33)
  )
)

;; Comprehensive category list validation procedure
(define-private (verify-category-collection (category-set (list 10 (string-ascii 32))))
  (and
    (> (len category-set) u0)
    (<= (len category-set) u10)
    (is-eq (len (filter validate-category-format category-set)) (len category-set))
  )
)

;; Heritage item existence verification function
(define-private (confirm-item-existence (item-ref uint))
  (is-some (map-get? heritage-registry { item-reference: item-ref }))
)

;; Guardian authority verification mechanism
(define-private (verify-guardian-authority (item-ref uint) (account-principal principal))
  (match (map-get? heritage-registry { item-reference: item-ref })
    heritage-record (is-eq (get present-guardian heritage-record) account-principal)
    false
  )
)

;; =========================================================
;; Section E: Public Registration Interface
;; =========================================================

;; Register new heritage item in distributed ledger
(define-public (register-heritage-item 
                (designation (string-ascii 64)) 
                (dimensions uint) 
                (summary (string-ascii 128)) 
                (categories (list 10 (string-ascii 32))))
  (let
    (
      (next-item-id (+ (var-get total-registered-items) u1))
    )
    ;; Input validation and constraint enforcement
    (asserts! (> (len designation) u0) response-naming-violation)
    (asserts! (< (len designation) u65) response-naming-violation)
    (asserts! (> dimensions u0) response-inadequate-dimensions)
    (asserts! (< dimensions u1000000000) response-inadequate-dimensions)
    (asserts! (> (len summary) u0) response-naming-violation)
    (asserts! (< (len summary) u129) response-naming-violation)
    (asserts! (verify-category-collection categories) response-malformed-input)

    ;; Establish comprehensive heritage record
    (map-insert heritage-registry
      { item-reference: next-item-id }
      {
        item-designation: designation,
        present-guardian: tx-sender,
        physical-dimensions: dimensions,
        registration-height: block-height,
        detailed-summary: summary,
        category-labels: categories
      }
    )

    ;; Grant initial access privileges to registrant
    (map-insert access-control-matrix
      { item-reference: next-item-id, accessor: tx-sender }
      { access-granted: true }
    )

    ;; Update system-wide statistics tracking
    (var-set total-registered-items next-item-id)

    ;; Return newly assigned item reference
    (ok next-item-id)
  )
)

;; Execute guardian transition procedure
(define-public (transition-item-guardianship (item-ref uint) (successor-guardian principal))
  (let
    (
      (heritage-record (unwrap! (map-get? heritage-registry { item-reference: item-ref }) response-resource-missing))
    )
    ;; Verify item existence and guardian privileges
    (asserts! (confirm-item-existence item-ref) response-resource-missing)
    (asserts! (is-eq (get present-guardian heritage-record) tx-sender) response-permission-violation)

    ;; Execute guardian transition in registry
    (map-set heritage-registry
      { item-reference: item-ref }
      (merge heritage-record { present-guardian: successor-guardian })
    )

    (ok true)
  )
)

;; Modify heritage item documentation parameters
(define-public (modify-heritage-documentation 
                (item-ref uint) 
                (updated-designation (string-ascii 64)) 
                (updated-dimensions uint) 
                (updated-summary (string-ascii 128)) 
                (updated-categories (list 10 (string-ascii 32))))
  (let
    (
      (heritage-record (unwrap! (map-get? heritage-registry { item-reference: item-ref }) response-resource-missing))
    )
    ;; Verify guardian authority and item validity
    (asserts! (confirm-item-existence item-ref) response-resource-missing)
    (asserts! (is-eq (get present-guardian heritage-record) tx-sender) response-permission-violation)

    ;; Validate all modification parameters
    (asserts! (> (len updated-designation) u0) response-naming-violation)
    (asserts! (< (len updated-designation) u65) response-naming-violation)
    (asserts! (> updated-dimensions u0) response-inadequate-dimensions)
    (asserts! (< updated-dimensions u1000000000) response-inadequate-dimensions)
    (asserts! (> (len updated-summary) u0) response-naming-violation)
    (asserts! (< (len updated-summary) u129) response-naming-violation)
    (asserts! (verify-category-collection updated-categories) response-malformed-input)

    ;; Apply comprehensive documentation updates
    (map-set heritage-registry
      { item-reference: item-ref }
      (merge heritage-record { 
        item-designation: updated-designation, 
        physical-dimensions: updated-dimensions, 
        detailed-summary: updated-summary, 
        category-labels: updated-categories 
      })
    )

    (ok true)
  )
)

;; Permanently remove heritage item from registry
(define-public (deregister-heritage-item (item-ref uint))
  (let
    (
      (heritage-record (unwrap! (map-get? heritage-registry { item-reference: item-ref }) response-resource-missing))
    )
    ;; Confirm guardian privileges and item existence
    (asserts! (confirm-item-existence item-ref) response-resource-missing)
    (asserts! (is-eq (get present-guardian heritage-record) tx-sender) response-permission-violation)

    ;; Execute permanent registry removal
    (map-delete heritage-registry { item-reference: item-ref })

    (ok true)
  )
)

;; =========================================================
;; Section F: Access Control Administration
;; =========================================================

;; Terminate access privileges for specified accessor
(define-public (terminate-access-privilege (item-ref uint) (accessor-principal principal))
  (let
    (
      (heritage-record (unwrap! (map-get? heritage-registry { item-reference: item-ref }) response-resource-missing))
    )
    ;; Validate guardian authority and item existence
    (asserts! (confirm-item-existence item-ref) response-resource-missing)
    (asserts! (is-eq (get present-guardian heritage-record) tx-sender) response-permission-violation)
    (asserts! (not (is-eq accessor-principal tx-sender)) response-naming-violation) ;; Guardian self-revocation prevention

    ;; Remove access entry from control matrix
    (map-delete access-control-matrix { item-reference: item-ref, accessor: accessor-principal })

    (ok true)
  )
)

;; Retrieve heritage item documentation with authorization
(define-public (retrieve-heritage-documentation (item-ref uint))
  (let
    (
      (heritage-record (unwrap! (map-get? heritage-registry { item-reference: item-ref }) response-resource-missing))
      (access-privileges (map-get? access-control-matrix { item-reference: item-ref, accessor: tx-sender }))
    )
    ;; Verify item exists in heritage registry
    (asserts! (confirm-item-existence item-ref) response-resource-missing)

    ;; Comprehensive access authorization verification
    (asserts! (or 
                (is-eq (get present-guardian heritage-record) tx-sender)
                (is-some access-privileges)
                (and (is-some access-privileges) (get access-granted (unwrap! access-privileges response-forbidden-operation)))
              ) 
              response-forbidden-operation)

    ;; Deliver complete heritage documentation to authorized accessor
    (ok heritage-record)
  )
)

;; =========================================================
;; Section G: Validation Infrastructure
;; =========================================================

;; Execute professional heritage item validation process
(define-public (execute-heritage-validation (item-ref uint) (validation-notes (string-ascii 256)))
  (let
    (
      (heritage-record (unwrap! (map-get? heritage-registry { item-reference: item-ref }) response-resource-missing))
      (validator-credentials (unwrap! (map-get? certified-validators { validator-address: tx-sender }) response-permission-violation))
    )
    ;; Confirm heritage item registration status
    (asserts! (confirm-item-existence item-ref) response-resource-missing)

    ;; Verify validator certification status
    (asserts! (get certification-status validator-credentials) response-permission-violation)

    (ok true)
  )
)

