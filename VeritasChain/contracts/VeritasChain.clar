;; VeritasChain - Decentralized Academic Credential Verification on Stacks
;; A smart contract for immutable academic credential issuance and verification

;; Constants
(define-constant REGISTRY_ADMIN tx-sender)
(define-constant ERR_NOT_AUTHORIZED (err u200))
(define-constant ERR_CREDENTIAL_DUPLICATE (err u201))
(define-constant ERR_CREDENTIAL_MISSING (err u202))
(define-constant ERR_HASH_INVALID (err u203))
(define-constant ERR_PAYMENT_INVALID (err u204))
(define-constant ERR_PAYMENT_FAILED (err u205))

;; Data Variables
(define-data-var issuance-cost uint u2000000) ;; 2 STX in microSTX
(define-data-var credentials-issued uint u0)
(define-data-var registry-active bool true)

;; Data Maps
(define-map verified-credentials 
  { credential-hash: (buff 32) }
  {
    issuer: principal,
    issued-at: uint,
    chain-height: uint,
    description: (string-ascii 256),
    cost-paid: uint
  }
)

(define-map issuer-credential-ledger
  { issuer: principal }
  { total: uint }
)

(define-map credential-holders
  { credential-hash: (buff 32) }
  { holder: principal }
)

;; Public Functions

;; Issue a new academic credential
(define-public (issue-credential (credential-hash (buff 32)) (description (string-ascii 256)))
  (let
    (
      (payment-required (var-get issuance-cost))
      (height-now block-height)
      (time-now (unwrap! (get-block-info? time height-now) ERR_HASH_INVALID))
    )
    (asserts! (var-get registry-active) ERR_NOT_AUTHORIZED)
    (asserts! (> (len credential-hash) u0) ERR_HASH_INVALID)
    (asserts! (is-none (map-get? verified-credentials { credential-hash: credential-hash })) ERR_CREDENTIAL_DUPLICATE)
    
    ;; Process payment
    (try! (stx-transfer? payment-required tx-sender (as-contract tx-sender)))
    
    ;; Record credential
    (map-set verified-credentials
      { credential-hash: credential-hash }
      {
        issuer: tx-sender,
        issued-at: time-now,
        chain-height: height-now,
        description: description,
        cost-paid: payment-required
      }
    )
    
    ;; Record holder
    (map-set credential-holders
      { credential-hash: credential-hash }
      { holder: tx-sender }
    )
    
    ;; Update issuer ledger
    (map-set issuer-credential-ledger
      { issuer: tx-sender }
      { total: (+ (get-issuer-total tx-sender) u1) }
    )
    
    ;; Increment global counter
    (var-set credentials-issued (+ (var-get credentials-issued) u1))
    
    (ok { 
      credential-hash: credential-hash,
      issuer: tx-sender,
      issued-at: time-now,
      chain-height: height-now
    })
  )
)

;; Authenticate a credential
(define-public (authenticate-credential (credential-hash (buff 32)))
  (match (map-get? verified-credentials { credential-hash: credential-hash })
    credential-record (ok credential-record)
    ERR_CREDENTIAL_MISSING
  )
)

;; Append information to existing credential
(define-public (append-info (credential-hash (buff 32)) (new-description (string-ascii 256)))
  (let
    (
      (current-credential (unwrap! (map-get? verified-credentials { credential-hash: credential-hash }) ERR_CREDENTIAL_MISSING))
      (holder-info (unwrap! (map-get? credential-holders { credential-hash: credential-hash }) ERR_CREDENTIAL_MISSING))
    )
    (asserts! (is-eq tx-sender (get holder holder-info)) ERR_NOT_AUTHORIZED)
    
    (map-set verified-credentials
      { credential-hash: credential-hash }
      (merge current-credential { description: new-description })
    )
    
    (ok true)
  )
)

;; Bulk credential issuance
(define-public (bulk-issue (credential-hashes (list 10 (buff 32))) (descriptions (list 10 (string-ascii 256))))
  (let
    (
      (full-payment (* (var-get issuance-cost) (len credential-hashes)))
    )
    (asserts! (var-get registry-active) ERR_NOT_AUTHORIZED)
    (asserts! (is-eq (len credential-hashes) (len descriptions)) ERR_HASH_INVALID)
    
    ;; Process bulk payment
    (try! (stx-transfer? full-payment tx-sender (as-contract tx-sender)))
    
    ;; Issue all credentials
    (ok (map process-credential-issuance credential-hashes descriptions))
  )
)

;; Admin Functions

;; Adjust issuance cost
(define-public (adjust-issuance-cost (new-cost uint))
  (begin
    (asserts! (is-eq tx-sender REGISTRY_ADMIN) ERR_NOT_AUTHORIZED)
    (asserts! (> new-cost u0) ERR_PAYMENT_INVALID)
    (var-set issuance-cost new-cost)
    (ok new-cost)
  )
)

;; Control registry status
(define-public (control-registry (active bool))
  (begin
    (asserts! (is-eq tx-sender REGISTRY_ADMIN) ERR_NOT_AUTHORIZED)
    (var-set registry-active active)
    (ok active)
  )
)

;; Extract accumulated funds
(define-public (extract-funds (amount uint) (destination principal))
  (begin
    (asserts! (is-eq tx-sender REGISTRY_ADMIN) ERR_NOT_AUTHORIZED)
    (try! (as-contract (stx-transfer? amount tx-sender destination)))
    (ok amount)
  )
)

;; Read-only Functions

;; Retrieve credential details
(define-read-only (retrieve-credential (credential-hash (buff 32)))
  (map-get? verified-credentials { credential-hash: credential-hash })
)

;; Get credential holder
(define-read-only (retrieve-holder (credential-hash (buff 32)))
  (map-get? credential-holders { credential-hash: credential-hash })
)

;; Check credential existence
(define-read-only (credential-exists (credential-hash (buff 32)))
  (is-some (map-get? verified-credentials { credential-hash: credential-hash }))
)

;; Get issuer's total credentials
(define-read-only (get-issuer-total (issuer principal))
  (default-to u0 (get total (map-get? issuer-credential-ledger { issuer: issuer })))
)

;; Get current cost
(define-read-only (get-issuance-cost)
  (var-get issuance-cost)
)

;; Get total issued
(define-read-only (get-credentials-issued)
  (var-get credentials-issued)
)

;; Check registry status
(define-read-only (is-registry-active)
  (var-get registry-active)
)

;; Get registry info
(define-read-only (get-registry-info)
  {
    admin: REGISTRY_ADMIN,
    credentials-issued: (var-get credentials-issued),
    issuance-cost: (var-get issuance-cost),
    active: (var-get registry-active)
  }
)

;; Private Functions

;; Helper for bulk processing
(define-private (process-credential-issuance (credential-hash (buff 32)) (description (string-ascii 256)))
  (let
    (
      (height-now block-height)
      (time-now (unwrap-panic (get-block-info? time height-now)))
    )
    (if (is-none (map-get? verified-credentials { credential-hash: credential-hash }))
      (begin
        (map-set verified-credentials
          { credential-hash: credential-hash }
          {
            issuer: tx-sender,
            issued-at: time-now,
            chain-height: height-now,
            description: description,
            cost-paid: (var-get issuance-cost)
          }
        )
        (map-set credential-holders
          { credential-hash: credential-hash }
          { holder: tx-sender }
        )
        (map-set issuer-credential-ledger
          { issuer: tx-sender }
          { total: (+ (get-issuer-total tx-sender) u1) }
        )
        (var-set credentials-issued (+ (var-get credentials-issued) u1))
        { processed: true, hash: credential-hash }
      )
      { processed: false, hash: credential-hash }
    )
  )
)

;; Validation Functions

;; Validate hash format
(define-read-only (validate-hash (credential-hash (buff 32)))
  (and 
    (> (len credential-hash) u0)
    (is-eq (len credential-hash) u32)
  )
)

;; Get issuer statistics
(define-read-only (get-issuer-stats (issuer principal))
  {
    credentials-issued: (get-issuer-total issuer),
    total-costs-paid: (* (get-issuer-total issuer) (var-get issuance-cost))
  }
)