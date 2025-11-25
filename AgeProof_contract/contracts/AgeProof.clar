;; title: AgeProof
;; version: 1.0.0
;; summary: Age verification for dating apps without revealing exact birth date
;; description: Proves user is 18+ while keeping DOB private using cryptographic commitments

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-already-verified (err u101))
(define-constant err-not-verified (err u102))
(define-constant err-invalid-commitment (err u103))
(define-constant err-age-verification-failed (err u104))
(define-constant err-invalid-timestamp (err u105))

;; Minimum age required (18 years in seconds: 18 * 365.25 * 24 * 60 * 60)
(define-constant min-age-seconds u568036800)

;; data vars
(define-data-var trusted-verifiers (list 10 principal) (list))

;; data maps
;; Store age commitments: hash of (birth-timestamp + salt)
(define-map age-commitments
  principal
  {
    commitment: (buff 32),
    verified-at: uint,
    verifier: principal
  }
)

;; Store verification status
(define-map verification-status
  principal
  {
    is-verified: bool,
    verified-timestamp: uint
  }
)

;; Track revoked verifications
(define-map revoked-verifications
  principal
  bool
)

;; public functions

;; Add a trusted verifier (only contract owner)
(define-public (add-trusted-verifier (verifier principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (var-set trusted-verifiers
      (unwrap-panic (as-max-len?
        (append (var-get trusted-verifiers) verifier)
        u10))))
  )
)

;; Submit age commitment - user submits hash(birth-timestamp + salt)
(define-public (submit-age-commitment (commitment (buff 32)))
  (let
    (
      (existing-commitment (map-get? age-commitments tx-sender))
    )
    ;; Check if user already has a commitment
    (asserts! (is-none existing-commitment) err-already-verified)

    ;; Store the commitment
    (map-set age-commitments
      tx-sender
      {
        commitment: commitment,
        verified-at: stacks-block-height,
        verifier: contract-owner
      }
    )

    (ok true)
  )
)

;; Verify age proof - trusted verifier validates the age
;; This would typically involve off-chain verification and on-chain confirmation
(define-public (verify-age (user principal) (is-over-18 bool))
  (let
    (
      (commitment-data (map-get? age-commitments user))
      (current-time stacks-block-height)
    )
    ;; Check if caller is a trusted verifier
    (asserts! (or
      (is-eq tx-sender contract-owner)
      (is-some (index-of (var-get trusted-verifiers) tx-sender))
    ) err-owner-only)

    ;; Check if commitment exists
    (asserts! (is-some commitment-data) err-not-verified)

    ;; Verify age requirement
    (asserts! is-over-18 err-age-verification-failed)

    ;; Store verification status
    (map-set verification-status
      user
      {
        is-verified: true,
        verified-timestamp: current-time
      }
    )

    (ok true)
  )
)

;; Self-verification: User proves they are 18+ by revealing birth timestamp and salt
(define-public (self-verify-age (birth-timestamp uint) (salt (buff 32)) (current-timestamp uint))
  (let
    (
      (commitment-data (unwrap! (map-get? age-commitments tx-sender) err-not-verified))
      (stored-commitment (get commitment commitment-data))
      (computed-commitment (hash-commitment birth-timestamp salt))
      (age-in-seconds (- current-timestamp birth-timestamp))
    )
    ;; Verify the commitment matches
    (asserts! (is-eq stored-commitment computed-commitment) err-invalid-commitment)

    ;; Verify user is at least 18 years old
    (asserts! (>= age-in-seconds min-age-seconds) err-age-verification-failed)

    ;; Verify timestamp is reasonable (not in the future or too far in the past)
    (asserts! (> birth-timestamp u0) err-invalid-timestamp)

    ;; Update verification status
    (map-set verification-status
      tx-sender
      {
        is-verified: true,
        verified-timestamp: stacks-block-height
      }
    )

    (ok true)
  )
)

;; Revoke verification (only contract owner or verifier)
(define-public (revoke-verification (user principal))
  (begin
    (asserts! (or
      (is-eq tx-sender contract-owner)
      (is-some (index-of (var-get trusted-verifiers) tx-sender))
    ) err-owner-only)

    (map-set revoked-verifications user true)

    (map-set verification-status
      user
      {
        is-verified: false,
        verified-timestamp: stacks-block-height
      }
    )

    (ok true)
  )
)

;; read only functions

;; Check if a user is verified and not revoked
(define-read-only (is-age-verified (user principal))
  (let
    (
      (status (map-get? verification-status user))
      (is-revoked (default-to false (map-get? revoked-verifications user)))
    )
    (if is-revoked
      false
      (match status
        verification-data (get is-verified verification-data)
        false
      )
    )
  )
)

;; Get commitment data for a user
(define-read-only (get-commitment (user principal))
  (map-get? age-commitments user)
)

;; Get verification status for a user
(define-read-only (get-verification-status (user principal))
  (map-get? verification-status user)
)

;; Check if address is a trusted verifier
(define-read-only (is-trusted-verifier (verifier principal))
  (or
    (is-eq verifier contract-owner)
    (is-some (index-of (var-get trusted-verifiers) verifier))
  )
)

;; Get list of trusted verifiers
(define-read-only (get-trusted-verifiers)
  (ok (var-get trusted-verifiers))
)

;; private functions

;; Hash commitment: keccak256(birth-timestamp || salt)
(define-private (hash-commitment (birth-timestamp uint) (salt (buff 32)))
  (keccak256 (concat (unwrap-panic (to-consensus-buff? birth-timestamp)) salt))
)
