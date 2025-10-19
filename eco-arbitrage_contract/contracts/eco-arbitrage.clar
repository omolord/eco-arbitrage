;; title: eco-arbitrage
;; version: 1.0.0
;; summary: Carbon credit arbitrage across multiple markets
;; description: Identifies and executes arbitrage opportunities across different carbon credit markets

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_MARKET_NOT_FOUND (err u101))
(define-constant ERR_INSUFFICIENT_LIQUIDITY (err u102))
(define-constant ERR_INVALID_PRICE (err u103))
(define-constant ERR_ARBITRAGE_NOT_PROFITABLE (err u104))
(define-constant ERR_TRADE_FAILED (err u105))
(define-constant ERR_MARKET_ALREADY_EXISTS (err u106))
(define-constant MIN_PROFIT_THRESHOLD u5) ;; Minimum 5% profit threshold

;; data vars
;;
(define-data-var total-markets uint u0)
(define-data-var total-arbitrage-volume uint u0)
(define-data-var total-profit-earned uint u0)
(define-data-var contract-paused bool false)

;; data maps
;;
;; Market structure: market-id -> {name, price-per-credit, liquidity, active}
(define-map markets
    uint
    {
        name: (string-ascii 50),
        price-per-credit: uint,
        liquidity: uint,
        active: bool
    }
)

;; Track arbitrage opportunities
(define-map arbitrage-opportunities
    uint
    {
        buy-market: uint,
        sell-market: uint,
        profit-percentage: uint,
        volume: uint,
        timestamp: uint
    }
)

;; User balances in each market
(define-map user-market-balances
    {user: principal, market-id: uint}
    uint
)

;; Arbitrage execution history
(define-map arbitrage-history
    uint
    {
        executor: principal,
        buy-market: uint,
        sell-market: uint,
        volume: uint,
        profit: uint,
        block-height: uint
    }
)

;; public functions
;;

;; Add a new carbon credit market
(define-public (add-market (name (string-ascii 50)) (price-per-credit uint) (liquidity uint))
    (let
        (
            (market-id (var-get total-markets))
        )
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (asserts! (> price-per-credit u0) ERR_INVALID_PRICE)
        (asserts! (is-none (map-get? markets market-id)) ERR_MARKET_ALREADY_EXISTS)

        (map-set markets market-id {
            name: name,
            price-per-credit: price-per-credit,
            liquidity: liquidity,
            active: true
        })

        (var-set total-markets (+ market-id u1))
        (ok market-id)
    )
)

;; Update market price (simulating market fluctuations)
(define-public (update-market-price (market-id uint) (new-price uint))
    (let
        (
            (market (unwrap! (map-get? markets market-id) ERR_MARKET_NOT_FOUND))
        )
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (asserts! (> new-price u0) ERR_INVALID_PRICE)

        (map-set markets market-id (merge market {price-per-credit: new-price}))
        (ok true)
    )
)

;; Update market liquidity
(define-public (update-market-liquidity (market-id uint) (new-liquidity uint))
    (let
        (
            (market (unwrap! (map-get? markets market-id) ERR_MARKET_NOT_FOUND))
        )
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)

        (map-set markets market-id (merge market {liquidity: new-liquidity}))
        (ok true)
    )
)

;; Execute arbitrage: buy low from one market, sell high to another
(define-public (execute-arbitrage (buy-market-id uint) (sell-market-id uint) (volume uint))
    (let
        (
            (buy-market (unwrap! (map-get? markets buy-market-id) ERR_MARKET_NOT_FOUND))
            (sell-market (unwrap! (map-get? markets sell-market-id) ERR_MARKET_NOT_FOUND))
            (buy-cost (* volume (get price-per-credit buy-market)))
            (sell-revenue (* volume (get price-per-credit sell-market)))
            (profit (if (> sell-revenue buy-cost) (- sell-revenue buy-cost) u0))
            (profit-percentage (if (> buy-cost u0) (/ (* profit u100) buy-cost) u0))
            (history-id (var-get total-arbitrage-volume))
        )
        (asserts! (not (var-get contract-paused)) ERR_UNAUTHORIZED)
        (asserts! (get active buy-market) ERR_MARKET_NOT_FOUND)
        (asserts! (get active sell-market) ERR_MARKET_NOT_FOUND)
        (asserts! (>= (get liquidity buy-market) volume) ERR_INSUFFICIENT_LIQUIDITY)
        (asserts! (>= (get liquidity sell-market) volume) ERR_INSUFFICIENT_LIQUIDITY)
        (asserts! (>= profit-percentage MIN_PROFIT_THRESHOLD) ERR_ARBITRAGE_NOT_PROFITABLE)

        ;; Update market liquidities
        (map-set markets buy-market-id
            (merge buy-market {liquidity: (- (get liquidity buy-market) volume)}))
        (map-set markets sell-market-id
            (merge sell-market {liquidity: (- (get liquidity sell-market) volume)}))

        ;; Record arbitrage execution
        (map-set arbitrage-history history-id {
            executor: tx-sender,
            buy-market: buy-market-id,
            sell-market: sell-market-id,
            volume: volume,
            profit: profit,
            block-height: stacks-block-height
        })

        ;; Update stats
        (var-set total-arbitrage-volume (+ history-id u1))
        (var-set total-profit-earned (+ (var-get total-profit-earned) profit))

        (ok {
            profit: profit,
            profit-percentage: profit-percentage,
            buy-cost: buy-cost,
            sell-revenue: sell-revenue
        })
    )
)

;; Identify arbitrage opportunity between two markets
(define-public (identify-opportunity (market-a uint) (market-b uint))
    (let
        (
            (market-a-data (unwrap! (map-get? markets market-a) ERR_MARKET_NOT_FOUND))
            (market-b-data (unwrap! (map-get? markets market-b) ERR_MARKET_NOT_FOUND))
            (price-a (get price-per-credit market-a-data))
            (price-b (get price-per-credit market-b-data))
        )
        (asserts! (get active market-a-data) ERR_MARKET_NOT_FOUND)
        (asserts! (get active market-b-data) ERR_MARKET_NOT_FOUND)

        (if (> price-b price-a)
            (ok {
                buy-market: market-a,
                sell-market: market-b,
                price-difference: (- price-b price-a),
                profit-percentage: (/ (* (- price-b price-a) u100) price-a),
                profitable: (>= (/ (* (- price-b price-a) u100) price-a) MIN_PROFIT_THRESHOLD)
            })
            (if (> price-a price-b)
                (ok {
                    buy-market: market-b,
                    sell-market: market-a,
                    price-difference: (- price-a price-b),
                    profit-percentage: (/ (* (- price-a price-b) u100) price-b),
                    profitable: (>= (/ (* (- price-a price-b) u100) price-b) MIN_PROFIT_THRESHOLD)
                })
                (ok {
                    buy-market: market-a,
                    sell-market: market-b,
                    price-difference: u0,
                    profit-percentage: u0,
                    profitable: false
                })
            )
        )
    )
)

;; Toggle market active status
(define-public (toggle-market-status (market-id uint))
    (let
        (
            (market (unwrap! (map-get? markets market-id) ERR_MARKET_NOT_FOUND))
        )
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)

        (map-set markets market-id (merge market {active: (not (get active market))}))
        (ok true)
    )
)

;; Pause/unpause contract
(define-public (toggle-contract-pause)
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (var-set contract-paused (not (var-get contract-paused)))
        (ok (var-get contract-paused))
    )
)

;; read only functions
;;

;; Get market details
(define-read-only (get-market (market-id uint))
    (ok (map-get? markets market-id))
)

;; Get total number of markets
(define-read-only (get-total-markets)
    (ok (var-get total-markets))
)

;; Get contract statistics
(define-read-only (get-contract-stats)
    (ok {
        total-markets: (var-get total-markets),
        total-arbitrage-volume: (var-get total-arbitrage-volume),
        total-profit-earned: (var-get total-profit-earned),
        contract-paused: (var-get contract-paused)
    })
)

;; Get arbitrage history entry
(define-read-only (get-arbitrage-history (history-id uint))
    (ok (map-get? arbitrage-history history-id))
)

;; Check if arbitrage is profitable between two markets
(define-read-only (check-profitability (market-a uint) (market-b uint) (volume uint))
    (let
        (
            (market-a-data (unwrap! (map-get? markets market-a) ERR_MARKET_NOT_FOUND))
            (market-b-data (unwrap! (map-get? markets market-b) ERR_MARKET_NOT_FOUND))
            (price-a (get price-per-credit market-a-data))
            (price-b (get price-per-credit market-b-data))
            (cost-a (* volume price-a))
            (cost-b (* volume price-b))
        )
        (if (> price-b price-a)
            (ok {
                profitable: (>= (/ (* (- price-b price-a) u100) price-a) MIN_PROFIT_THRESHOLD),
                potential-profit: (- cost-b cost-a),
                profit-percentage: (/ (* (- price-b price-a) u100) price-a)
            })
            (if (> price-a price-b)
                (ok {
                    profitable: (>= (/ (* (- price-a price-b) u100) price-b) MIN_PROFIT_THRESHOLD),
                    potential-profit: (- cost-a cost-b),
                    profit-percentage: (/ (* (- price-a price-b) u100) price-b)
                })
                (ok {
                    profitable: false,
                    potential-profit: u0,
                    profit-percentage: u0
                })
            )
        )
    )
)

;; Get user balance in a specific market
(define-read-only (get-user-market-balance (user principal) (market-id uint))
    (ok (default-to u0 (map-get? user-market-balances {user: user, market-id: market-id})))
)

;; Check if contract is paused
(define-read-only (is-contract-paused)
    (ok (var-get contract-paused))
)

;; private functions
;;
