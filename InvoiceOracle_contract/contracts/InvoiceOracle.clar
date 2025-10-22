;; title: InvoiceOracle
;; version: 1.0.0
;; summary: Invoice verification system using external data feeds for delivery confirmation and quality assurance
;; description: This contract manages invoices with external oracle data for delivery and quality verification

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-INVOICE-NOT-FOUND (err u101))
(define-constant ERR-INVOICE-ALREADY-EXISTS (err u102))
(define-constant ERR-INVALID-STATUS (err u103))
(define-constant ERR-NOT-ORACLE (err u104))
(define-constant ERR-ALREADY-VERIFIED (err u105))
(define-constant ERR-INVALID-AMOUNT (err u106))

;; Invoice status constants
(define-constant STATUS-PENDING u0)
(define-constant STATUS-DELIVERED u1)
(define-constant STATUS-QUALITY-VERIFIED u2)
(define-constant STATUS-REJECTED u3)
(define-constant STATUS-COMPLETED u4)

;; data vars
;;
(define-data-var invoice-nonce uint u0)

;; data maps
;;

;; Map to store invoice details
(define-map invoices
    { invoice-id: uint }
    {
        seller: principal,
        buyer: principal,
        amount: uint,
        description: (string-ascii 256),
        status: uint,
        delivery-confirmed: bool,
        quality-verified: bool,
        created-at: uint,
        updated-at: uint
    }
)

;; Map to store authorized oracles
(define-map authorized-oracles
    { oracle: principal }
    { authorized: bool, oracle-type: (string-ascii 20) }
)

;; Map to store delivery confirmations from oracles
(define-map delivery-confirmations
    { invoice-id: uint }
    {
        oracle: principal,
        confirmed: bool,
        timestamp: uint,
        tracking-info: (string-ascii 128)
    }
)

;; Map to store quality assurance data from oracles
(define-map quality-assurance
    { invoice-id: uint }
    {
        oracle: principal,
        passed: bool,
        timestamp: uint,
        quality-score: uint,
        notes: (string-ascii 256)
    }
)

;; public functions
;;

;; Initialize and authorize an oracle
(define-public (authorize-oracle (oracle principal) (oracle-type (string-ascii 20)))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (ok (map-set authorized-oracles
            { oracle: oracle }
            { authorized: true, oracle-type: oracle-type }
        ))
    )
)

;; Revoke oracle authorization
(define-public (revoke-oracle (oracle principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (ok (map-set authorized-oracles
            { oracle: oracle }
            { authorized: false, oracle-type: "" }
        ))
    )
)

;; Create a new invoice
(define-public (create-invoice
    (buyer principal)
    (amount uint)
    (description (string-ascii 256)))
    (let
        (
            (new-invoice-id (+ (var-get invoice-nonce) u1))
        )
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (map-set invoices
            { invoice-id: new-invoice-id }
            {
                seller: tx-sender,
                buyer: buyer,
                amount: amount,
                description: description,
                status: STATUS-PENDING,
                delivery-confirmed: false,
                quality-verified: false,
                created-at: stacks-block-height,
                updated-at: stacks-block-height
            }
        )
        (var-set invoice-nonce new-invoice-id)
        (ok new-invoice-id)
    )
)

;; Oracle submits delivery confirmation
(define-public (submit-delivery-confirmation
    (invoice-id uint)
    (confirmed bool)
    (tracking-info (string-ascii 128)))
    (let
        (
            (invoice (unwrap! (map-get? invoices { invoice-id: invoice-id }) ERR-INVOICE-NOT-FOUND))
            (oracle-data (unwrap! (map-get? authorized-oracles { oracle: tx-sender }) ERR-NOT-ORACLE))
        )
        (asserts! (get authorized oracle-data) ERR-NOT-ORACLE)
        (asserts! (not (get delivery-confirmed invoice)) ERR-ALREADY-VERIFIED)

        ;; Store delivery confirmation
        (map-set delivery-confirmations
            { invoice-id: invoice-id }
            {
                oracle: tx-sender,
                confirmed: confirmed,
                timestamp: stacks-block-height,
                tracking-info: tracking-info
            }
        )

        ;; Update invoice
        (map-set invoices
            { invoice-id: invoice-id }
            (merge invoice {
                delivery-confirmed: confirmed,
                status: (if confirmed STATUS-DELIVERED STATUS-REJECTED),
                updated-at: stacks-block-height
            })
        )
        (ok true)
    )
)

;; Oracle submits quality assurance data
(define-public (submit-quality-assurance
    (invoice-id uint)
    (passed bool)
    (quality-score uint)
    (notes (string-ascii 256)))
    (let
        (
            (invoice (unwrap! (map-get? invoices { invoice-id: invoice-id }) ERR-INVOICE-NOT-FOUND))
            (oracle-data (unwrap! (map-get? authorized-oracles { oracle: tx-sender }) ERR-NOT-ORACLE))
        )
        (asserts! (get authorized oracle-data) ERR-NOT-ORACLE)
        (asserts! (get delivery-confirmed invoice) ERR-INVALID-STATUS)
        (asserts! (not (get quality-verified invoice)) ERR-ALREADY-VERIFIED)

        ;; Store quality assurance data
        (map-set quality-assurance
            { invoice-id: invoice-id }
            {
                oracle: tx-sender,
                passed: passed,
                timestamp: stacks-block-height,
                quality-score: quality-score,
                notes: notes
            }
        )

        ;; Update invoice
        (map-set invoices
            { invoice-id: invoice-id }
            (merge invoice {
                quality-verified: passed,
                status: (if passed STATUS-QUALITY-VERIFIED STATUS-REJECTED),
                updated-at: stacks-block-height
            })
        )
        (ok true)
    )
)

;; Buyer confirms and completes the invoice (after delivery and quality verification)
(define-public (complete-invoice (invoice-id uint))
    (let
        (
            (invoice (unwrap! (map-get? invoices { invoice-id: invoice-id }) ERR-INVOICE-NOT-FOUND))
        )
        (asserts! (is-eq tx-sender (get buyer invoice)) ERR-NOT-AUTHORIZED)
        (asserts! (get delivery-confirmed invoice) ERR-INVALID-STATUS)
        (asserts! (get quality-verified invoice) ERR-INVALID-STATUS)

        ;; Update invoice status to completed
        (map-set invoices
            { invoice-id: invoice-id }
            (merge invoice {
                status: STATUS-COMPLETED,
                updated-at: stacks-block-height
            })
        )
        (ok true)
    )
)

;; Seller or buyer can cancel/reject an invoice
(define-public (reject-invoice (invoice-id uint) (reason (string-ascii 256)))
    (let
        (
            (invoice (unwrap! (map-get? invoices { invoice-id: invoice-id }) ERR-INVOICE-NOT-FOUND))
        )
        (asserts!
            (or
                (is-eq tx-sender (get seller invoice))
                (is-eq tx-sender (get buyer invoice))
            )
            ERR-NOT-AUTHORIZED
        )

        ;; Update invoice status to rejected
        (map-set invoices
            { invoice-id: invoice-id }
            (merge invoice {
                status: STATUS-REJECTED,
                updated-at: stacks-block-height
            })
        )
        (ok true)
    )
)

;; read only functions
;;

;; Get invoice details
(define-read-only (get-invoice (invoice-id uint))
    (ok (map-get? invoices { invoice-id: invoice-id }))
)

;; Get delivery confirmation data
(define-read-only (get-delivery-confirmation (invoice-id uint))
    (ok (map-get? delivery-confirmations { invoice-id: invoice-id }))
)

;; Get quality assurance data
(define-read-only (get-quality-assurance (invoice-id uint))
    (ok (map-get? quality-assurance { invoice-id: invoice-id }))
)

;; Check if an oracle is authorized
(define-read-only (is-oracle-authorized (oracle principal))
    (match (map-get? authorized-oracles { oracle: oracle })
        oracle-data (ok (get authorized oracle-data))
        (ok false)
    )
)

;; Get current invoice nonce (total invoices created)
(define-read-only (get-invoice-count)
    (ok (var-get invoice-nonce))
)

;; Get invoice status
(define-read-only (get-invoice-status (invoice-id uint))
    (match (map-get? invoices { invoice-id: invoice-id })
        invoice (ok (get status invoice))
        ERR-INVOICE-NOT-FOUND
    )
)

;; Check if invoice is fully verified (delivery and quality)
(define-read-only (is-invoice-verified (invoice-id uint))
    (match (map-get? invoices { invoice-id: invoice-id })
        invoice (ok (and (get delivery-confirmed invoice) (get quality-verified invoice)))
        ERR-INVOICE-NOT-FOUND
    )
)

;; private functions
;;
