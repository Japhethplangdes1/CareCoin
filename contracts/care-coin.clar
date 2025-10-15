;; title: CareCoin Token Contract
;; version: 1.0.0
;; summary: Tokenized elderly care credits system
;; description: A SIP-010 compliant token for managing family care responsibilities

;; Token definitions
(define-fungible-token care-coin)

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_OWNER_ONLY (err u100))
(define-constant ERR_NOT_TOKEN_OWNER (err u101))
(define-constant ERR_INSUFFICIENT_BALANCE (err u102))
(define-constant ERR_INVALID_AMOUNT (err u103))
(define-constant ERR_UNAUTHORIZED_MINTER (err u104))
(define-constant ERR_TRANSFER_FAILED (err u105))
(define-constant ERR_INVALID_RECIPIENT (err u106))

;; Token constants
(define-constant TOKEN_NAME "CareCoin")
(define-constant TOKEN_SYMBOL "CARE")
(define-constant TOKEN_DECIMALS u6)
(define-constant MAX_SUPPLY u1000000000000) ;; 1 million tokens with 6 decimals
(define-constant INITIAL_SUPPLY u500000000000) ;; 500k initial tokens

;; Data variables
(define-data-var token-uri (optional (string-utf8 256)) none)
(define-data-var total-supply uint u0)

;; Data maps
(define-map authorized-minters principal bool)
(define-map user-care-stats principal {
    tokens-earned: uint,
    tokens-spent: uint,
    care-tasks-completed: uint,
    reputation-score: uint
})

;; Emergency fund for urgent care situations
(define-map emergency-funds principal uint)

;; Initialize contract with initial supply to owner
(begin
    (try! (ft-mint? care-coin INITIAL_SUPPLY CONTRACT_OWNER))
    (var-set total-supply INITIAL_SUPPLY)
    (map-set authorized-minters CONTRACT_OWNER true)
)

;; Public functions

;; SIP-010 Standard functions
(define-public (transfer (amount uint) (from principal) (to principal) (memo (optional (buff 34))))
    (begin
        (asserts! (is-eq from tx-sender) ERR_NOT_TOKEN_OWNER)
        (asserts! (> amount u0) ERR_INVALID_AMOUNT)
        (asserts! (not (is-eq from to)) ERR_INVALID_RECIPIENT)
        (try! (ft-transfer? care-coin amount from to))
        (unwrap-panic (update-user-spending from amount))
        (print {action: "transfer", amount: amount, from: from, to: to, memo: memo})
        (ok true)
    )
)

(define-public (get-name)
    (ok TOKEN_NAME)
)

(define-public (get-symbol)
    (ok TOKEN_SYMBOL)
)

(define-public (get-decimals)
    (ok TOKEN_DECIMALS)
)

(define-public (get-balance (who principal))
    (ok (ft-get-balance care-coin who))
)

(define-public (get-total-supply)
    (ok (var-get total-supply))
)

(define-public (get-token-uri)
    (ok (var-get token-uri))
)

;; Care-specific token functions

;; Mint tokens for completed care tasks
(define-public (mint-care-tokens (recipient principal) (amount uint) (task-description (string-ascii 100)))
    (begin
        (asserts! (is-authorized-minter tx-sender) ERR_UNAUTHORIZED_MINTER)
        (asserts! (> amount u0) ERR_INVALID_AMOUNT)
        (asserts! (<= (+ (var-get total-supply) amount) MAX_SUPPLY) ERR_INVALID_AMOUNT)
        (try! (ft-mint? care-coin amount recipient))
        (var-set total-supply (+ (var-get total-supply) amount))
        (unwrap-panic (update-user-earnings recipient amount))
        (print {action: "mint", recipient: recipient, amount: amount, task: task-description})
        (ok true)
    )
)

;; Burn tokens when spending on care services
(define-public (burn-care-tokens (amount uint) (service-description (string-ascii 100)))
    (begin
        (asserts! (> amount u0) ERR_INVALID_AMOUNT)
        (asserts! (>= (ft-get-balance care-coin tx-sender) amount) ERR_INSUFFICIENT_BALANCE)
        (try! (ft-burn? care-coin amount tx-sender))
        (var-set total-supply (- (var-get total-supply) amount))
        (unwrap-panic (update-user-spending tx-sender amount))
        (print {action: "burn", spender: tx-sender, amount: amount, service: service-description})
        (ok true)
    )
)

;; Emergency token allocation for urgent care
(define-public (allocate-emergency-tokens (recipient principal) (amount uint) (emergency-type (string-ascii 50)))
    (begin
        (asserts! (is-authorized-minter tx-sender) ERR_UNAUTHORIZED_MINTER)
        (asserts! (> amount u0) ERR_INVALID_AMOUNT)
        (let ((current-emergency-balance (default-to u0 (map-get? emergency-funds recipient))))
            (try! (ft-mint? care-coin amount recipient))
            (var-set total-supply (+ (var-get total-supply) amount))
            (map-set emergency-funds recipient (+ current-emergency-balance amount))
            (print {action: "emergency-allocation", recipient: recipient, amount: amount, type: emergency-type})
            (ok true)
        )
    )
)

;; Family token pooling - transfer to family pool
(define-public (contribute-to-family-pool (pool-address principal) (amount uint))
    (begin
        (asserts! (> amount u0) ERR_INVALID_AMOUNT)
        (asserts! (>= (ft-get-balance care-coin tx-sender) amount) ERR_INSUFFICIENT_BALANCE)
        (try! (ft-transfer? care-coin amount tx-sender pool-address))
        (print {action: "family-pool-contribution", contributor: tx-sender, pool: pool-address, amount: amount})
        (ok true)
    )
)

;; Administrative functions

;; Add authorized minter (care management contract)
(define-public (add-authorized-minter (minter principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_OWNER_ONLY)
        (map-set authorized-minters minter true)
        (print {action: "minter-added", minter: minter})
        (ok true)
    )
)

;; Remove authorized minter
(define-public (remove-authorized-minter (minter principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_OWNER_ONLY)
        (map-delete authorized-minters minter)
        (print {action: "minter-removed", minter: minter})
        (ok true)
    )
)

;; Set token URI
(define-public (set-token-uri (new-uri (optional (string-utf8 256))))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_OWNER_ONLY)
        (var-set token-uri new-uri)
        (print {action: "uri-updated", uri: new-uri})
        (ok true)
    )
)

;; Read-only functions

;; Check if user is authorized minter
(define-read-only (is-authorized-minter (user principal))
    (default-to false (map-get? authorized-minters user))
)

;; Get user care statistics
(define-read-only (get-user-care-stats (user principal))
    (map-get? user-care-stats user)
)

;; Get user emergency fund balance
(define-read-only (get-emergency-balance (user principal))
    (default-to u0 (map-get? emergency-funds user))
)

;; Calculate user care reputation based on tokens earned vs spent
(define-read-only (get-care-reputation (user principal))
    (match (map-get? user-care-stats user)
        stats (let ((earned (get tokens-earned stats))
                   (spent (get tokens-spent stats))
                   (tasks (get care-tasks-completed stats)))
                (if (and (> earned u0) (> tasks u0))
                    (ok {reputation-score: (/ (* earned u100) (+ spent u1)), care-ratio: (/ earned (+ spent u1))})
                    (ok {reputation-score: u0, care-ratio: u0})))
        (ok {reputation-score: u0, care-ratio: u0})
    )
)

;; Check if user has sufficient balance for emergency services
(define-read-only (can-afford-emergency (user principal) (cost uint))
    (let ((balance (ft-get-balance care-coin user))
          (emergency-balance (get-emergency-balance user)))
        (>= (+ balance emergency-balance) cost)
    )
)

;; Get contract information
(define-read-only (get-contract-info)
    {
        name: TOKEN_NAME,
        symbol: TOKEN_SYMBOL,
        decimals: TOKEN_DECIMALS,
        total-supply: (var-get total-supply),
        max-supply: MAX_SUPPLY,
        owner: CONTRACT_OWNER
    }
)

;; Private functions

;; Update user earnings statistics
(define-private (update-user-earnings (user principal) (amount uint))
    (let ((current-stats (default-to {tokens-earned: u0, tokens-spent: u0, care-tasks-completed: u0, reputation-score: u0}
                                    (map-get? user-care-stats user))))
        (map-set user-care-stats user {
            tokens-earned: (+ (get tokens-earned current-stats) amount),
            tokens-spent: (get tokens-spent current-stats),
            care-tasks-completed: (+ (get care-tasks-completed current-stats) u1),
            reputation-score: (get reputation-score current-stats)
        })
        (ok true)
    )
)

;; Update user spending statistics
(define-private (update-user-spending (user principal) (amount uint))
    (let ((current-stats (default-to {tokens-earned: u0, tokens-spent: u0, care-tasks-completed: u0, reputation-score: u0}
                                    (map-get? user-care-stats user))))
        (map-set user-care-stats user {
            tokens-earned: (get tokens-earned current-stats),
            tokens-spent: (+ (get tokens-spent current-stats) amount),
            care-tasks-completed: (get care-tasks-completed current-stats),
            reputation-score: (get reputation-score current-stats)
        })
        (ok true)
    )
)
