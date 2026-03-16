;; NutriX - Blockchain Nutrient Tracking Smart Contract
;; This contract allows users to log their daily food intake and earn rewards
;; for maintaining healthy eating habits and consistent tracking.

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-registered (err u101))
(define-constant err-already-registered (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-already-claimed (err u104))
(define-constant err-no-entries (err u105))
(define-constant err-invalid-date (err u106))
(define-constant err-entry-not-found (err u107))

;; Token name for rewards
(define-fungible-token nutrix-token)

;; Data Variables
(define-data-var base-reward-rate uint u100)
(define-data-var goal-achievement-multiplier uint u150)
(define-data-var total-users uint u0)
(define-data-var total-entries uint u0)

;; Data Maps

;; User Profile Storage
(define-map users
  principal
  {
    registered: bool,
    total-entries: uint,
    total-rewards: uint,
    current-streak: uint,
    last-log-date: uint,
    registration-date: uint,
    daily-calorie-goal: uint,
    daily-protein-goal: uint,
    daily-carbs-goal: uint,
    daily-fats-goal: uint
  }
)

;; Food Entry Storage
(define-map food-entries
  { user: principal, entry-id: uint }
  {
    date: uint,
    meal-type: (string-ascii 20),
    food-name: (string-ascii 100),
    calories: uint,
    protein: uint,
    carbs: uint,
    fats: uint,
    fiber: uint,
    vitamins: uint,
    timestamp: uint
  }
)

;; Daily Summary Storage
(define-map daily-summaries
  { user: principal, date: uint }
  {
    total-calories: uint,
    total-protein: uint,
    total-carbs: uint,
    total-fats: uint,
    total-fiber: uint,
    total-vitamins: uint,
    entry-count: uint,
    goals-met: bool,
    reward-claimed: bool
  }
)

;; Leaderboard Storage
(define-map leaderboard
  principal
  {
    total-logs: uint,
    longest-streak: uint,
    total-rewards-earned: uint,
    rank-score: uint
  }
)

;; Entry Counter per User
(define-map user-entry-counter
  principal
  uint
)

;; Private Functions

;; Calculate rank score based on logs, streak, and rewards
(define-private (calculate-rank-score (logs uint) (streak uint) (rewards uint))
  (+ (* logs u10) (* streak u50) (/ rewards u100))
)

;; Check if nutritional goals are met
(define-private (check-goals-met 
  (cal-consumed uint) (cal-goal uint)
  (prot-consumed uint) (prot-goal uint)
  (carbs-consumed uint) (carbs-goal uint)
  (fats-consumed uint) (fats-goal uint))
  (and 
    (>= cal-consumed (* cal-goal u80 (/ u1 u100)))
    (<= cal-consumed (* cal-goal u120 (/ u1 u100)))
    (>= prot-consumed (* prot-goal u80 (/ u1 u100)))
    (>= carbs-consumed (* carbs-goal u70 (/ u1 u100)))
    (>= fats-consumed (* fats-goal u70 (/ u1 u100)))
  )
)

;; Calculate streak based on last log date
(define-private (calculate-streak (last-date uint) (current-date uint) (current-streak uint))
  (if (is-eq (- current-date last-date) u1)
    (+ current-streak u1)
    (if (is-eq last-date current-date)
      current-streak
      u1
    )
  )
)

;; Update user's leaderboard position
(define-private (update-leaderboard-internal (user principal) (total-logs uint) (streak uint) (rewards uint))
  (let
    (
      (current-data (default-to 
        { total-logs: u0, longest-streak: u0, total-rewards-earned: u0, rank-score: u0 }
        (map-get? leaderboard user)
      ))
      (new-longest-streak (if (> streak (get longest-streak current-data)) streak (get longest-streak current-data)))
      (new-rank-score (calculate-rank-score total-logs new-longest-streak rewards))
    )
    (map-set leaderboard user {
      total-logs: total-logs,
      longest-streak: new-longest-streak,
      total-rewards-earned: rewards,
      rank-score: new-rank-score
    })
  )
)

;; Public Functions

;; Register a new user with nutritional goals
(define-public (register-user 
  (calorie-goal uint) 
  (protein-goal uint) 
  (carbs-goal uint) 
  (fats-goal uint))
  (let
    (
      (caller tx-sender)
    )
    ;; Check if user is already registered
    (asserts! (is-none (map-get? users caller)) err-already-registered)
    
    ;; Validate goals
    (asserts! (> calorie-goal u0) err-invalid-amount)
    (asserts! (> protein-goal u0) err-invalid-amount)
    (asserts! (> carbs-goal u0) err-invalid-amount)
    (asserts! (> fats-goal u0) err-invalid-amount)
    
    ;; Create user profile
    (map-set users caller {
      registered: true,
      total-entries: u0,
      total-rewards: u0,
      current-streak: u0,
      last-log-date: u0,
      registration-date: stacks-block-height,
      daily-calorie-goal: calorie-goal,
      daily-protein-goal: protein-goal,
      daily-carbs-goal: carbs-goal,
      daily-fats-goal: fats-goal
    })
    
    ;; Initialize entry counter
    (map-set user-entry-counter caller u0)
    
    ;; Increment total users
    (var-set total-users (+ (var-get total-users) u1))
    
    (ok true)
  )
)

;; Log a food entry
(define-public (log-food-entry
  (date uint)
  (meal-type (string-ascii 20))
  (food-name (string-ascii 100))
  (calories uint)
  (protein uint)
  (carbs uint)
  (fats uint)
  (fiber uint)
  (vitamins uint))
  (let
    (
      (caller tx-sender)
      (user-data (unwrap! (map-get? users caller) err-not-registered))
      (current-entry-id (default-to u0 (map-get? user-entry-counter caller)))
      (new-entry-id (+ current-entry-id u1))
      (current-summary (default-to 
        { 
          total-calories: u0, total-protein: u0, total-carbs: u0, 
          total-fats: u0, total-fiber: u0, total-vitamins: u0, 
          entry-count: u0, goals-met: false, reward-claimed: false 
        }
        (map-get? daily-summaries { user: caller, date: date })
      ))
      (new-streak (calculate-streak (get last-log-date user-data) date (get current-streak user-data)))
    )
    ;; Validate inputs
    (asserts! (> date u0) err-invalid-date)
    (asserts! (> calories u0) err-invalid-amount)
    
    ;; Create food entry
    (map-set food-entries
      { user: caller, entry-id: new-entry-id }
      {
        date: date,
        meal-type: meal-type,
        food-name: food-name,
        calories: calories,
        protein: protein,
        carbs: carbs,
        fats: fats,
        fiber: fiber,
        vitamins: vitamins,
        timestamp: stacks-block-height
      }
    )
    
    ;; Update daily summary
    (let
      (
        (new-total-calories (+ (get total-calories current-summary) calories))
        (new-total-protein (+ (get total-protein current-summary) protein))
        (new-total-carbs (+ (get total-carbs current-summary) carbs))
        (new-total-fats (+ (get total-fats current-summary) fats))
        (new-total-fiber (+ (get total-fiber current-summary) fiber))
        (new-total-vitamins (+ (get total-vitamins current-summary) vitamins))
        (new-entry-count (+ (get entry-count current-summary) u1))
        (goals-met (check-goals-met 
          new-total-calories (get daily-calorie-goal user-data)
          new-total-protein (get daily-protein-goal user-data)
          new-total-carbs (get daily-carbs-goal user-data)
          new-total-fats (get daily-fats-goal user-data)
        ))
      )
      (map-set daily-summaries
        { user: caller, date: date }
        {
          total-calories: new-total-calories,
          total-protein: new-total-protein,
          total-carbs: new-total-carbs,
          total-fats: new-total-fats,
          total-fiber: new-total-fiber,
          total-vitamins: new-total-vitamins,
          entry-count: new-entry-count,
          goals-met: goals-met,
          reward-claimed: (get reward-claimed current-summary)
        }
      )
    )
    
    ;; Update user profile
    (map-set users caller 
      (merge user-data {
        total-entries: (+ (get total-entries user-data) u1),
        current-streak: new-streak,
        last-log-date: date
      })
    )
    
    ;; Update entry counter
    (map-set user-entry-counter caller new-entry-id)
    
    ;; Update global counter
    (var-set total-entries (+ (var-get total-entries) u1))
    
    ;; Update leaderboard
    (update-leaderboard-internal 
      caller 
      (+ (get total-entries user-data) u1)
      new-streak
      (get total-rewards user-data)
    )
    
    (ok new-entry-id)
  )
)

;; Claim daily reward
(define-public (claim-daily-reward (date uint))
  (let
    (
      (caller tx-sender)
      (user-data (unwrap! (map-get? users caller) err-not-registered))
      (daily-data (unwrap! (map-get? daily-summaries { user: caller, date: date }) err-no-entries))
      (base-reward (var-get base-reward-rate))
      (multiplier (if (get goals-met daily-data) (var-get goal-achievement-multiplier) u100))
      (streak-bonus (if (> (get current-streak user-data) u7) u120 u100))
      (total-reward (/ (* (* base-reward multiplier) streak-bonus) u10000))
    )
    ;; Check if reward already claimed
    (asserts! (not (get reward-claimed daily-data)) err-already-claimed)
    
    ;; Check if user has entries for the date
    (asserts! (> (get entry-count daily-data) u0) err-no-entries)
    
    ;; Mint reward tokens
    (try! (ft-mint? nutrix-token total-reward caller))
    
    ;; Update daily summary
    (map-set daily-summaries
      { user: caller, date: date }
      (merge daily-data { reward-claimed: true })
    )
    
    ;; Update user rewards
    (map-set users caller
      (merge user-data {
        total-rewards: (+ (get total-rewards user-data) total-reward)
      })
    )
    
    ;; Update leaderboard
    (update-leaderboard-internal
      caller
      (get total-entries user-data)
      (get current-streak user-data)
      (+ (get total-rewards user-data) total-reward)
    )
    
    (ok total-reward)
  )
)

;; Read-only Functions

;; Get user profile
(define-read-only (get-user-profile (user principal))
  (map-get? users user)
)

;; Get food entry
(define-read-only (get-food-entry (user principal) (entry-id uint))
  (map-get? food-entries { user: user, entry-id: entry-id })
)

;; Get daily summary
(define-read-only (get-daily-summary (user principal) (date uint))
  (map-get? daily-summaries { user: user, date: date })
)

;; Get user's total entries count
(define-read-only (get-user-entry-count (user principal))
  (default-to u0 (map-get? user-entry-counter user))
)

;; Get leaderboard entry
(define-read-only (get-leaderboard-entry (user principal))
  (map-get? leaderboard user)
)

;; Get user's current streak
(define-read-only (get-user-streak (user principal))
  (match (map-get? users user)
    user-data (ok (get current-streak user-data))
    err-not-registered
  )
)

;; Get user's total rewards
(define-read-only (get-user-rewards (user principal))
  (match (map-get? users user)
    user-data (ok (get total-rewards user-data))
    err-not-registered
  )
)

;; Get user's token balance
(define-read-only (get-token-balance (user principal))
  (ok (ft-get-balance nutrix-token user))
)

;; Get current reward rate
(define-read-only (get-reward-rate)
  (ok (var-get base-reward-rate))
)

;; Get goal multiplier
(define-read-only (get-goal-multiplier)
  (ok (var-get goal-achievement-multiplier))
)

;; Get total registered users
(define-read-only (get-total-users)
  (ok (var-get total-users))
)

;; Get total food entries
(define-read-only (get-total-entries)
  (ok (var-get total-entries))
)

;; Get daily nutrition totals
(define-read-only (get-daily-nutrition (user principal) (date uint))
  (match (map-get? daily-summaries { user: user, date: date })
    summary (ok {
      calories: (get total-calories summary),
      protein: (get total-protein summary),
      carbs: (get total-carbs summary),
      fats: (get total-fats summary),
      fiber: (get total-fiber summary),
      vitamins: (get total-vitamins summary)
    })
    err-no-entries
  )
)

;; Admin Functions

;; Update base reward rate (owner only)
(define-public (update-reward-rate (new-rate uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> new-rate u0) err-invalid-amount)
    (var-set base-reward-rate new-rate)
    (ok true)
  )
)

;; Update goal achievement multiplier (owner only)
(define-public (update-goal-multiplier (new-multiplier uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (>= new-multiplier u100) err-invalid-amount)
    (var-set goal-achievement-multiplier new-multiplier)
    (ok true)
  )
)

;; Transfer tokens between users
(define-public (transfer-tokens (amount uint) (sender principal) (recipient principal))
  (begin
    (asserts! (is-eq tx-sender sender) err-owner-only)
    (asserts! (> amount u0) err-invalid-amount)
    (ft-transfer? nutrix-token amount sender recipient)
  )
)

;; Get token name
(define-read-only (get-token-name)
  (ok "NutriX Token")
)

;; Get token symbol
(define-read-only (get-token-symbol)
  (ok "NTRX")
)

;; Get token decimals
(define-read-only (get-token-decimals)
  (ok u6)
)

;; title: nutrix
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

