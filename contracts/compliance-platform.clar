;; Transportation Document Services Compliance Platform
;; Permit processing and regulatory filing management

(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-expired (err u103))

(define-map carriers
  { carrier-id: principal }
  {
    carrier-name: (string-ascii 100),
    dot-number: (string-ascii 20),
    registration-date: uint,
    active: bool
  }
)

(define-map permits
  { permit-id: uint }
  {
    carrier-id: principal,
    permit-type: (string-ascii 50),
    jurisdiction: (string-ascii 50),
    issue-date: uint,
    expiration-date: uint,
    status: (string-ascii 20),
    active: bool
  }
)

(define-map credentials
  { credential-id: uint }
  {
    carrier-id: principal,
    credential-type: (string-ascii 50),
    issue-date: uint,
    expiration-date: uint,
    verified: bool
  }
)

(define-map regulatory-filings
  { filing-id: uint }
  {
    carrier-id: principal,
    filing-type: (string-ascii 50),
    jurisdiction: (string-ascii 50),
    filing-date: uint,
    status: (string-ascii 20),
    approved: bool
  }
)

(define-map documents
  { document-id: uint }
  {
    carrier-id: principal,
    document-type: (string-ascii 50),
    description: (string-ascii 200),
    upload-date: uint,
    expiration-date: uint,
    verified: bool
  }
)

(define-data-var permit-nonce uint u0)
(define-data-var credential-nonce uint u0)
(define-data-var filing-nonce uint u0)
(define-data-var document-nonce uint u0)

(define-public (register-carrier (carrier-id principal) (carrier-name (string-ascii 100)) (dot-number (string-ascii 20)))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set carriers
      { carrier-id: carrier-id }
      {
        carrier-name: carrier-name,
        dot-number: dot-number,
        registration-date: stacks-block-height,
        active: true
      }
    ))
  )
)

(define-public (process-permit (carrier-id principal) (permit-type (string-ascii 50)) (jurisdiction (string-ascii 50)) (expiration-date uint))
  (let 
    (
      (carrier (unwrap! (map-get? carriers { carrier-id: carrier-id }) err-not-found))
      (permit-id (var-get permit-nonce))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (get active carrier) err-unauthorized)
    (var-set permit-nonce (+ permit-id u1))
    (ok (map-set permits
      { permit-id: permit-id }
      {
        carrier-id: carrier-id,
        permit-type: permit-type,
        jurisdiction: jurisdiction,
        issue-date: stacks-block-height,
        expiration-date: expiration-date,
        status: "active",
        active: true
      }
    ))
  )
)

(define-public (renew-permit (permit-id uint) (new-expiration uint))
  (let ((permit (unwrap! (map-get? permits { permit-id: permit-id }) err-not-found)))
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set permits
      { permit-id: permit-id }
      (merge permit { expiration-date: new-expiration, status: "active" })
    ))
  )
)

(define-public (track-credential (carrier-id principal) (credential-type (string-ascii 50)) (expiration-date uint))
  (let 
    (
      (carrier (unwrap! (map-get? carriers { carrier-id: carrier-id }) err-not-found))
      (credential-id (var-get credential-nonce))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set credential-nonce (+ credential-id u1))
    (ok (map-set credentials
      { credential-id: credential-id }
      {
        carrier-id: carrier-id,
        credential-type: credential-type,
        issue-date: stacks-block-height,
        expiration-date: expiration-date,
        verified: false
      }
    ))
  )
)

(define-public (verify-credential (credential-id uint))
  (let ((credential (unwrap! (map-get? credentials { credential-id: credential-id }) err-not-found)))
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set credentials
      { credential-id: credential-id }
      (merge credential { verified: true })
    ))
  )
)

(define-public (submit-regulatory-filing (carrier-id principal) (filing-type (string-ascii 50)) (jurisdiction (string-ascii 50)))
  (let 
    (
      (carrier (unwrap! (map-get? carriers { carrier-id: carrier-id }) err-not-found))
      (filing-id (var-get filing-nonce))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set filing-nonce (+ filing-id u1))
    (ok (map-set regulatory-filings
      { filing-id: filing-id }
      {
        carrier-id: carrier-id,
        filing-type: filing-type,
        jurisdiction: jurisdiction,
        filing-date: stacks-block-height,
        status: "submitted",
        approved: false
      }
    ))
  )
)

(define-public (approve-filing (filing-id uint))
  (let ((filing (unwrap! (map-get? regulatory-filings { filing-id: filing-id }) err-not-found)))
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set regulatory-filings
      { filing-id: filing-id }
      (merge filing { status: "approved", approved: true })
    ))
  )
)

(define-public (upload-document (carrier-id principal) (document-type (string-ascii 50)) (description (string-ascii 200)) (expiration-date uint))
  (let 
    (
      (carrier (unwrap! (map-get? carriers { carrier-id: carrier-id }) err-not-found))
      (document-id (var-get document-nonce))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set document-nonce (+ document-id u1))
    (ok (map-set documents
      { document-id: document-id }
      {
        carrier-id: carrier-id,
        document-type: document-type,
        description: description,
        upload-date: stacks-block-height,
        expiration-date: expiration-date,
        verified: false
      }
    ))
  )
)

(define-public (verify-document (document-id uint))
  (let ((document (unwrap! (map-get? documents { document-id: document-id }) err-not-found)))
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set documents
      { document-id: document-id }
      (merge document { verified: true })
    ))
  )
)

(define-read-only (get-carrier (carrier-id principal))
  (map-get? carriers { carrier-id: carrier-id })
)

(define-read-only (get-permit (permit-id uint))
  (map-get? permits { permit-id: permit-id })
)

(define-read-only (get-credential (credential-id uint))
  (map-get? credentials { credential-id: credential-id })
)

(define-read-only (get-filing (filing-id uint))
  (map-get? regulatory-filings { filing-id: filing-id })
)

(define-read-only (get-document (document-id uint))
  (map-get? documents { document-id: document-id })
)

(define-read-only (is-permit-valid (permit-id uint) (current-block uint))
  (match (map-get? permits { permit-id: permit-id })
    permit (ok (and (get active permit) (< current-block (get expiration-date permit))))
    (err err-not-found)
  )
)

(define-read-only (get-permit-count)
  (ok (var-get permit-nonce))
)

(define-read-only (get-filing-count)
  (ok (var-get filing-nonce))
)
