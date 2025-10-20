;; title: StackDice
;; version: 1.0.0
;; summary: A provably fair dice rolling casino game
;; description: StackDice is a provably fair dice rolling casino game with customizable multipliers and on-chain randomness verification

;; constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-INSUFFICIENT-BALANCE (err u101))
(define-constant ERR-INVALID-BET-AMOUNT (err u102))
(define-constant ERR-INVALID-MULTIPLIER (err u103))
(define-constant ERR-INVALID-PREDICTION (err u104))
(define-constant ERR-GAME-NOT-FOUND (err u105))
(define-constant ERR-GAME-ALREADY-RESOLVED (err u106))
(define-constant ERR-CONTRACT-PAUSED (err u107))
(define-constant ERR-WITHDRAWAL-FAILED (err u108))

;; Minimum and maximum bet amounts (in microSTX)
(define-constant MIN-BET-AMOUNT u1000000) ;; 1 STX
(define-constant MAX-BET-AMOUNT u100000000) ;; 100 STX

;; Dice range (1-100)
(define-constant MIN-DICE-VALUE u1)
(define-constant MAX-DICE-VALUE u100)

;; House edge (2%)
(define-constant HOUSE-EDGE u2)

;; data vars
(define-data-var contract-paused bool false)
(define-data-var game-nonce uint u0)
(define-data-var house-balance uint u0)
(define-data-var total-games-played uint u0)
(define-data-var total-wagered uint u0)
(define-data-var total-payouts uint u0)

;; data maps
(define-map games
    uint
    {
        player: principal,
        bet-amount: uint,
        prediction: uint,
        is-roll-over: bool,
        multiplier: uint,
        dice-result: (optional uint),
        payout: uint,
        block-height: uint,
        resolved: bool,
        won: bool
    }
)

(define-map player-stats
    principal
    {
        games-played: uint,
        total-wagered: uint,
        total-won: uint,
        total-lost: uint
    }
)

;; private functions

;; Generate pseudo-random number between 1-100 using block hash and other entropy sources
(define-private (generate-dice-roll (game-id uint) (player principal) (target-block uint))
    (let
        (
            (vrf-seed (unwrap-panic (get-block-info? vrf-seed target-block)))
        )
        ;; Return value between 1-100
        (+ (mod (generate-random-uint vrf-seed game-id player) u100) u1)
    )
)

;; Convert buffer to uint using VRF seed and additional entropy
(define-private (generate-random-uint (vrf-seed (buff 32)) (game-id uint) (player principal))
    (let
        (
            (combined-hash (sha256 (concat
                (concat vrf-seed (unwrap-panic (to-consensus-buff? game-id)))
                (unwrap-panic (to-consensus-buff? player))
            )))
            (slice-16 (unwrap-panic (slice? combined-hash u0 u16)))
        )
        (fold accumulate-bytes-16
            (list
                (unwrap-panic (element-at? slice-16 u0))
                (unwrap-panic (element-at? slice-16 u1))
                (unwrap-panic (element-at? slice-16 u2))
                (unwrap-panic (element-at? slice-16 u3))
                (unwrap-panic (element-at? slice-16 u4))
                (unwrap-panic (element-at? slice-16 u5))
                (unwrap-panic (element-at? slice-16 u6))
                (unwrap-panic (element-at? slice-16 u7))
                (unwrap-panic (element-at? slice-16 u8))
                (unwrap-panic (element-at? slice-16 u9))
                (unwrap-panic (element-at? slice-16 u10))
                (unwrap-panic (element-at? slice-16 u11))
                (unwrap-panic (element-at? slice-16 u12))
                (unwrap-panic (element-at? slice-16 u13))
                (unwrap-panic (element-at? slice-16 u14))
                (unwrap-panic (element-at? slice-16 u15))
            )
            u0
        )
    )
)

(define-private (accumulate-bytes-16 (byte (buff 1)) (accumulated uint))
    (+ (* accumulated u256) (buff-to-u8 byte))
)

(define-private (buff-to-u8 (byte (buff 1)))
    (unwrap-panic (index-of? 0x000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f202122232425262728292a2b2c2d2e2f303132333435363738393a3b3c3d3e3f404142434445464748494a4b4c4d4e4f505152535455565758595a5b5c5d5e5f606162636465666768696a6b6c6d6e6f707172737475767778797a7b7c7d7e7f808182838485868788898a8b8c8d8e8f909192939495969798999a9b9c9d9e9fa0a1a2a3a4a5a6a7a8a9aaabacadaeafb0b1b2b3b4b5b6b7b8b9babbbcbdbebfc0c1c2c3c4c5c6c7c8c9cacbcccdcecfd0d1d2d3d4d5d6d7d8d9dadbdcdddedfe0e1e2e3e4e5e6e7e8e9eaebecedeeeff0f1f2f3f4f5f6f7f8f9fafbfcfdfeff byte))
)

;; Calculate win chance based on prediction and roll type
(define-private (calculate-win-chance (prediction uint) (is-roll-over bool))
    (if is-roll-over
        ;; Roll over: win if dice > prediction
        (- MAX-DICE-VALUE prediction)
        ;; Roll under: win if dice < prediction
        (- prediction MIN-DICE-VALUE)
    )
)

;; Calculate multiplier based on win chance (with house edge)
;; multiplier = (100 - house-edge) / win-chance
;; Scaled by 100 for precision (e.g., 2x = 200, 1.5x = 150)
(define-private (calculate-multiplier (prediction uint) (is-roll-over bool))
    (let
        (
            (win-chance (calculate-win-chance prediction is-roll-over))
        )
        (if (> win-chance u0)
            (/ (* (- u100 HOUSE-EDGE) u100) win-chance)
            u0
        )
    )
)

;; Update player statistics
(define-private (update-player-stats (player principal) (bet-amount uint) (won bool) (payout uint))
    (let
        (
            (current-stats (default-to
                {games-played: u0, total-wagered: u0, total-won: u0, total-lost: u0}
                (map-get? player-stats player)
            ))
        )
        (map-set player-stats player
            {
                games-played: (+ (get games-played current-stats) u1),
                total-wagered: (+ (get total-wagered current-stats) bet-amount),
                total-won: (if won (+ (get total-won current-stats) payout) (get total-won current-stats)),
                total-lost: (if won (get total-lost current-stats) (+ (get total-lost current-stats) bet-amount))
            }
        )
    )
)

;; public functions

;; Initialize contract with house funds
(define-public (fund-house (amount uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
        (var-set house-balance (+ (var-get house-balance) amount))
        (ok true)
    )
)

;; Place a bet
(define-public (play-dice (bet-amount uint) (prediction uint) (is-roll-over bool))
    (let
        (
            (game-id (var-get game-nonce))
            (player tx-sender)
            (current-block block-height)
        )
        ;; Validations
        (asserts! (not (var-get contract-paused)) ERR-CONTRACT-PAUSED)
        (asserts! (and (>= bet-amount MIN-BET-AMOUNT) (<= bet-amount MAX-BET-AMOUNT)) ERR-INVALID-BET-AMOUNT)
        (asserts! (and (>= prediction MIN-DICE-VALUE) (<= prediction MAX-DICE-VALUE)) ERR-INVALID-PREDICTION)

        ;; Additional validation for prediction ranges
        (asserts! (if is-roll-over
            (< prediction MAX-DICE-VALUE)  ;; For roll-over, prediction must be < 100
            (> prediction MIN-DICE-VALUE)  ;; For roll-under, prediction must be > 1
        ) ERR-INVALID-PREDICTION)

        (let
            (
                (multiplier (calculate-multiplier prediction is-roll-over))
                (potential-payout (/ (* bet-amount multiplier) u100))
            )
            ;; Ensure house can cover potential payout
            (asserts! (>= (var-get house-balance) potential-payout) ERR-INSUFFICIENT-BALANCE)

            ;; Transfer bet amount from player to contract
            (try! (stx-transfer? bet-amount player (as-contract tx-sender)))

            ;; Create game record
            (map-set games game-id
                {
                    player: player,
                    bet-amount: bet-amount,
                    prediction: prediction,
                    is-roll-over: is-roll-over,
                    multiplier: multiplier,
                    dice-result: none,
                    payout: u0,
                    block-height: current-block,
                    resolved: false,
                    won: false
                }
            )

            ;; Increment game nonce
            (var-set game-nonce (+ game-id u1))
            (var-set total-wagered (+ (var-get total-wagered) bet-amount))

            (ok game-id)
        )
    )
)

;; Resolve a game (must be called in a subsequent block for randomness)
(define-public (resolve-game (game-id uint))
    (let
        (
            (game (unwrap! (map-get? games game-id) ERR-GAME-NOT-FOUND))
            (player (get player game))
        )
        ;; Validations
        (asserts! (not (get resolved game)) ERR-GAME-ALREADY-RESOLVED)

        ;; Ensure at least one block has passed for randomness
        (asserts! (> block-height (get block-height game)) ERR-NOT-AUTHORIZED)

        (let
            (
                (dice-result (generate-dice-roll game-id player block-height))
                (won (if (get is-roll-over game)
                    (> dice-result (get prediction game))
                    (< dice-result (get prediction game))
                ))
                (payout (if won
                    (/ (* (get bet-amount game) (get multiplier game)) u100)
                    u0
                ))
            )
            ;; Update game record
            (map-set games game-id
                (merge game {
                    dice-result: (some dice-result),
                    payout: payout,
                    resolved: true,
                    won: won
                })
            )

            ;; Handle payout if player won
            (if won
                (begin
                    (try! (as-contract (stx-transfer? payout tx-sender player)))
                    (var-set house-balance (- (var-get house-balance) payout))
                    (var-set total-payouts (+ (var-get total-payouts) payout))
                )
                (begin
                    (var-set house-balance (+ (var-get house-balance) (get bet-amount game)))
                )
            )

            ;; Update statistics
            (update-player-stats player (get bet-amount game) won payout)
            (var-set total-games-played (+ (var-get total-games-played) u1))

            (ok {dice-result: dice-result, won: won, payout: payout})
        )
    )
)

;; Withdraw house funds (owner only)
(define-public (withdraw-house-funds (amount uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (asserts! (<= amount (var-get house-balance)) ERR-INSUFFICIENT-BALANCE)
        (try! (as-contract (stx-transfer? amount tx-sender CONTRACT-OWNER)))
        (var-set house-balance (- (var-get house-balance) amount))
        (ok true)
    )
)

;; Pause/unpause contract (owner only)
(define-public (set-contract-paused (paused bool))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (var-set contract-paused paused)
        (ok true)
    )
)

;; read only functions

;; Get game details
(define-read-only (get-game (game-id uint))
    (map-get? games game-id)
)

;; Get player statistics
(define-read-only (get-player-stats (player principal))
    (map-get? player-stats player)
)

;; Get house balance
(define-read-only (get-house-balance)
    (ok (var-get house-balance))
)

;; Get contract statistics
(define-read-only (get-contract-stats)
    (ok {
        total-games-played: (var-get total-games-played),
        total-wagered: (var-get total-wagered),
        total-payouts: (var-get total-payouts),
        house-balance: (var-get house-balance),
        contract-paused: (var-get contract-paused)
    })
)

;; Calculate expected multiplier for a given prediction
(define-read-only (get-multiplier (prediction uint) (is-roll-over bool))
    (ok (calculate-multiplier prediction is-roll-over))
)

;; Calculate win chance percentage
(define-read-only (get-win-chance (prediction uint) (is-roll-over bool))
    (ok (calculate-win-chance prediction is-roll-over))
)

;; Get current game nonce
(define-read-only (get-game-nonce)
    (ok (var-get game-nonce))
)

;; Verify game fairness - anyone can verify the dice roll was fair
(define-read-only (verify-game-fairness (game-id uint))
    (match (map-get? games game-id)
        game
        (if (get resolved game)
            (let
                (
                    (recalculated-roll (generate-dice-roll
                        game-id
                        (get player game)
                        (+ (get block-height game) u1)
                    ))
                )
                (ok {
                    game-id: game-id,
                    recorded-result: (get dice-result game),
                    recalculated-result: recalculated-roll,
                    matches: (is-eq (some recalculated-roll) (get dice-result game))
                })
            )
            (err u404)
        )
        (err u404)
    )
)
