(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-worker-not-found (err u101))
(define-constant err-insufficient-funds (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-worker-exists (err u104))
(define-constant err-unauthorized (err u105))
(define-constant err-invalid-rating (err u106))

(define-data-var contract-enabled bool true)
(define-data-var next-worker-id uint u1)
(define-data-var next-log-id uint u1)
(define-data-var pension-rate uint u5)
(define-data-var referral-bonus uint u100)

(define-map workers
  { worker-id: uint }
  {
    principal: principal,
    name: (string-ascii 50),
    work-type: (string-ascii 30),
    total-earnings: uint,
    pension-balance: uint,
    work-sessions: uint,
    rating: uint,
    registered-at: uint,
    active: bool
  }
)

(define-map worker-principals
  { principal: principal }
  { worker-id: uint }
)

(define-map work-logs
  { log-id: uint }
  {
    worker-id: uint,
    work-type: (string-ascii 30),
    earnings: uint,
    hours-worked: uint,
    client-rating: uint,
    timestamp: uint,
    verified: bool
  }
)

(define-map pension-contributions
  { worker-id: uint, contribution-id: uint }
  {
    amount: uint,
    timestamp: uint,
    auto-deducted: bool
  }
)

(define-map pension-withdrawals
  { worker-id: uint, withdrawal-id: uint }
  {
    amount: uint,
    timestamp: uint,
    reason: (string-ascii 100)
  }
)

(define-map lender-verifications
  { worker-id: uint, lender: principal }
  {
    verification-timestamp: uint,
    income-period-months: uint,
    verified-earnings: uint,
    sessions-count: uint
  }
)

(define-map referrals
  { referred-id: uint }
  { referrer-id: uint }
)

(define-map skill-endorsements
  { endorser-id: uint, endorsee-id: uint, skill: (string-ascii 30) }
  {
    timestamp: uint,
    verified: bool
  }
)

(define-read-only (get-contract-info)
  {
    enabled: (var-get contract-enabled),
    total-workers: (- (var-get next-worker-id) u1),
    pension-rate: (var-get pension-rate)
  }
)

(define-read-only (get-worker (worker-id uint))
  (map-get? workers { worker-id: worker-id })
)

(define-read-only (get-worker-by-principal (worker-principal principal))
  (match (map-get? worker-principals { principal: worker-principal })
    worker-data (get-worker (get worker-id worker-data))
    none
  )
)

(define-read-only (get-work-log (log-id uint))
  (map-get? work-logs { log-id: log-id })
)

(define-read-only (calculate-pension-contribution (earnings uint))
  (/ (* earnings (var-get pension-rate)) u100)
)

(define-read-only (get-worker-income-summary (worker-id uint) (months uint))
  (let (
    (worker (unwrap! (get-worker worker-id) (err err-worker-not-found)))
    (current-time burn-block-height)
    (cutoff-time (- current-time (* months u144)))
  )
    (ok {
      worker-id: worker-id,
      total-lifetime-earnings: (get total-earnings worker),
      pension-balance: (get pension-balance worker),
      work-sessions: (get work-sessions worker),
      average-rating: (get rating worker),
      time-period-months: months
    })
  )
)

(define-read-only (verify-income-for-lender (worker-id uint) (lender principal) (months uint))
  (let (
    (worker (unwrap! (get-worker worker-id) (err err-worker-not-found)))
    (income-summary (unwrap! (get-worker-income-summary worker-id months) (err err-worker-not-found)))
  )
    (ok {
      worker-name: (get name worker),
      work-type: (get work-type worker),
      verified-earnings: (get total-lifetime-earnings income-summary),
      sessions-count: (get work-sessions income-summary),
      average-rating: (get average-rating income-summary),
      verification-timestamp: burn-block-height,
      verifier: contract-owner
    })
  )
)

(define-public (register-worker (name (string-ascii 50)) (work-type (string-ascii 30)))
  (let (
    (worker-id (var-get next-worker-id))
    (current-time burn-block-height)
  )
    (asserts! (var-get contract-enabled) (err err-owner-only))
    (asserts! (is-none (map-get? worker-principals { principal: tx-sender })) (err err-worker-exists))

    (map-set workers
      { worker-id: worker-id }
      {
        principal: tx-sender,
        name: name,
        work-type: work-type,
        total-earnings: u0,
        pension-balance: u0,
        work-sessions: u0,
        rating: u50,
        registered-at: current-time,
        active: true
      }
    )

    (map-set worker-principals
      { principal: tx-sender }
      { worker-id: worker-id }
    )

    (var-set next-worker-id (+ worker-id u1))
    (ok worker-id)
  )
)

(define-public (refer-worker (referrer-id uint))
  (let (
    (worker-data (unwrap! (map-get? worker-principals { principal: tx-sender }) (err err-worker-not-found)))
    (worker-id (get worker-id worker-data))
    (referrer (unwrap! (get-worker referrer-id) (err err-worker-not-found)))
  )
    (asserts! (var-get contract-enabled) (err err-owner-only))
    (asserts! (not (is-eq worker-id referrer-id)) (err err-unauthorized))
    (asserts! (get active referrer) (err err-unauthorized))
    (asserts! (is-none (map-get? referrals { referred-id: worker-id })) (err err-worker-exists))

    (map-set referrals
      { referred-id: worker-id }
      { referrer-id: referrer-id }
    )

    (ok true)
  )
)

(define-public (log-work (earnings uint) (hours-worked uint) (client-rating uint))
  (let (
    (worker-data (unwrap! (map-get? worker-principals { principal: tx-sender }) (err err-worker-not-found)))
    (worker-id (get worker-id worker-data))
    (worker (unwrap! (get-worker worker-id) (err err-worker-not-found)))
    (log-id (var-get next-log-id))
    (pension-contribution (calculate-pension-contribution earnings))
    (net-earnings (- earnings pension-contribution))
    (current-time burn-block-height)
    (new-total-earnings (+ (get total-earnings worker) earnings))
    (new-pension-balance (+ (get pension-balance worker) pension-contribution))
    (new-sessions (+ (get work-sessions worker) u1))
    (current-rating (get rating worker))
    (new-rating (/ (+ (* current-rating (get work-sessions worker)) client-rating) new-sessions))
    (referral-bonus-amount (var-get referral-bonus))
    (is-first-log (is-eq (get work-sessions worker) u0))
  )
    (if is-first-log
      (let (
        (referrer-data-opt (map-get? referrals { referred-id: worker-id }))
      )
        (if (is-some referrer-data-opt)
          (let (
            (referrer-data (unwrap-panic referrer-data-opt))
            (referrer-id (get referrer-id referrer-data))
            (referrer-worker-opt (get-worker referrer-id))
          )
            (if (is-some referrer-worker-opt)
              (let (
                (referrer-worker (unwrap-panic referrer-worker-opt))
                (current-referral-balance (get pension-balance referrer-worker))
              )
                (map-set workers
                  { worker-id: referrer-id }
                  (merge referrer-worker {
                    pension-balance: (+ current-referral-balance referral-bonus-amount)
                  })
                )
              )
              true
            )
          )
          true
        )
      )
      true
    )
    (asserts! (var-get contract-enabled) (err err-owner-only))
    (asserts! (> earnings u0) (err err-invalid-amount))
    (asserts! (> hours-worked u0) (err err-invalid-amount))
    (asserts! (and (>= client-rating u1) (<= client-rating u100)) (err err-invalid-rating))
    (asserts! (get active worker) (err err-unauthorized))

    (map-set work-logs
      { log-id: log-id }
      {
        worker-id: worker-id,
        work-type: (get work-type worker),
        earnings: earnings,
        hours-worked: hours-worked,
        client-rating: client-rating,
        timestamp: current-time,
        verified: true
      }
    )

    (map-set workers
      { worker-id: worker-id }
      (merge worker {
        total-earnings: new-total-earnings,
        pension-balance: new-pension-balance,
        work-sessions: new-sessions,
        rating: new-rating
      })
    )

    (var-set next-log-id (+ log-id u1))
    (ok {
      log-id: log-id,
      net-earnings: net-earnings,
      pension-contribution: pension-contribution,
      new-pension-balance: new-pension-balance
    })
  )
)

(define-public (withdraw-pension (amount uint) (reason (string-ascii 100)))
  (let (
    (worker-data (unwrap! (map-get? worker-principals { principal: tx-sender }) (err err-worker-not-found)))
    (worker-id (get worker-id worker-data))
    (worker (unwrap! (get-worker worker-id) (err err-worker-not-found)))
    (current-balance (get pension-balance worker))
    (current-time burn-block-height)
    (withdrawal-id (get work-sessions worker))
  )
    (asserts! (var-get contract-enabled) (err err-owner-only))
    (asserts! (> amount u0) (err err-invalid-amount))
    (asserts! (>= current-balance amount) (err err-insufficient-funds))
    (asserts! (get active worker) (err err-unauthorized))
    
    (map-set workers
      { worker-id: worker-id }
      (merge worker {
        pension-balance: (- current-balance amount)
      })
    )
    
    (map-set pension-withdrawals
      { worker-id: worker-id, withdrawal-id: withdrawal-id }
      {
        amount: amount,
        timestamp: current-time,
        reason: reason
      }
    )
    
    (ok {
      withdrawn: amount,
      remaining-balance: (- current-balance amount)
    })
  )
)

(define-public (request-income-verification (worker-id uint) (months uint))
  (let (
    (worker (unwrap! (get-worker worker-id) (err err-worker-not-found)))
    (current-time burn-block-height)
    (cutoff-time (- current-time (* months u144)))
  )
    (asserts! (var-get contract-enabled) (err err-owner-only))
    (asserts! (> months u0) (err err-invalid-amount))
    (asserts! (get active worker) (err err-unauthorized))
    
    (map-set lender-verifications
      { worker-id: worker-id, lender: tx-sender }
      {
        verification-timestamp: current-time,
        income-period-months: months,
        verified-earnings: (get total-earnings worker),
        sessions-count: (get work-sessions worker)
      }
    )
    
    (ok {
      worker-name: (get name worker),
      work-type: (get work-type worker),
      verified-earnings: (get total-earnings worker),
      sessions-count: (get work-sessions worker),
      average-rating: (get rating worker),
      verification-valid-until: (+ current-time u144)
    })
  )
)

(define-public (update-worker-status (worker-id uint) (active bool))
  (let (
    (worker (unwrap! (get-worker worker-id) (err err-worker-not-found)))
  )
    (asserts! (is-eq tx-sender contract-owner) (err err-owner-only))
    
    (map-set workers
      { worker-id: worker-id }
      (merge worker { active: active })
    )
    
    (ok active)
  )
)

(define-public (set-pension-rate (new-rate uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) (err err-owner-only))
    (asserts! (<= new-rate u20) (err err-invalid-amount))
    (var-set pension-rate new-rate)
    (ok new-rate)
  )
)

(define-public (toggle-contract (enabled bool))
  (begin
    (asserts! (is-eq tx-sender contract-owner) (err err-owner-only))
    (var-set contract-enabled enabled)
    (ok enabled)
  )
)

(define-read-only (get-worker-logs-count (worker-id uint))
  (let (
    (worker (unwrap! (get-worker worker-id) (err err-worker-not-found)))
  )
    (ok (get work-sessions worker))
  )
)

(define-read-only (get-lender-verification (worker-id uint) (lender principal))
  (map-get? lender-verifications { worker-id: worker-id, lender: lender })
)

(define-read-only (calculate-hourly-rate (worker-id uint))
  (match (get-worker worker-id)
    worker
    (let (
      (total-earnings (get total-earnings worker))
      (total-sessions (get work-sessions worker))
    )
      (if (> total-sessions u0)
        (ok (/ total-earnings total-sessions))
        (ok u0)
      )
    )
    (err err-worker-not-found)
  )
)

(define-read-only (get-worker-reputation-score (worker-id uint))
  (match (get-worker worker-id)
    worker
    (let (
      (rating (get rating worker))
      (sessions (get work-sessions worker))
      (earnings (get total-earnings worker))
    )
      (ok {
        base-rating: rating,
        experience-bonus: (if (<= (/ sessions u10) u20) (/ sessions u10) u20),
        earnings-tier: (if (<= (/ earnings u100000) u15) (/ earnings u100000) u15),
        total-score: (+ rating 
                       (if (<= (/ sessions u10) u20) (/ sessions u10) u20)
                       (if (<= (/ earnings u100000) u15) (/ earnings u100000) u15))
      })
    )
    (err err-worker-not-found)
  )
)

(define-public (add-manual-pension-contribution (amount uint))
  (let (
    (worker-data (unwrap! (map-get? worker-principals { principal: tx-sender }) (err err-worker-not-found)))
    (worker-id (get worker-id worker-data))
    (worker (unwrap! (get-worker worker-id) (err err-worker-not-found)))
    (current-balance (get pension-balance worker))
    (contribution-id (get work-sessions worker))
    (current-time burn-block-height)
  )
    (asserts! (var-get contract-enabled) (err err-owner-only))
    (asserts! (> amount u0) (err err-invalid-amount))
    (asserts! (get active worker) (err err-unauthorized))
    
    (map-set workers
      { worker-id: worker-id }
      (merge worker {
        pension-balance: (+ current-balance amount)
      })
    )
    
    (map-set pension-contributions
      { worker-id: worker-id, contribution-id: contribution-id }
      {
        amount: amount,
        timestamp: current-time,
        auto-deducted: false
      }
    )
    
    (ok {
      contributed: amount,
      new-balance: (+ current-balance amount)
    })
  )
)

(define-read-only (get-pension-history (worker-id uint))
  (match (get-worker worker-id)
    worker
    (ok {
      current-balance: (get pension-balance worker),
      total-contributions: (* (get work-sessions worker) (calculate-pension-contribution u1000)),
      worker-active: (get active worker)
    })
    (err err-worker-not-found)
  )
)

(define-public (verify-work-log (log-id uint))
  (let (
    (log-entry (unwrap! (get-work-log log-id) (err err-worker-not-found)))
  )
    (asserts! (is-eq tx-sender contract-owner) (err err-owner-only))
    
    (map-set work-logs
      { log-id: log-id }
      (merge log-entry { verified: true })
    )
    
    (ok true)
  )
)

(define-read-only (get-worker-stats-for-loan (worker-id uint) (months uint))
  (match (get-worker worker-id)
    worker
    (let (
      (reputation (unwrap! (get-worker-reputation-score worker-id) (err err-worker-not-found)))
      (income-summary (unwrap! (get-worker-income-summary worker-id months) (err err-worker-not-found)))
    )
      (ok {
        worker-name: (get name worker),
        work-type: (get work-type worker),
        total-earnings: (get total-lifetime-earnings income-summary),
        average-monthly-earnings: (/ (get total-lifetime-earnings income-summary) months),
        pension-savings: (get pension-balance income-summary),
        reputation-score: (get total-score reputation),
        work-consistency: (get work-sessions income-summary),
        registered-since: (get registered-at worker),
        loan-eligibility-score: (+
          (get total-score reputation)
          (if (<= (/ (get work-sessions income-summary) u5) u30)
              (/ (get work-sessions income-summary) u5) u30)
          (if (<= (/ (get pension-balance income-summary) u10000) u20)
              (/ (get pension-balance income-summary) u10000) u20)
        )
      })
    )
    (err err-worker-not-found)
  )
)

(define-public (update-worker-profile (new-name (string-ascii 50)) (new-work-type (string-ascii 30)))
  (let (
    (worker-data (unwrap! (map-get? worker-principals { principal: tx-sender }) (err err-worker-not-found)))
    (worker-id (get worker-id worker-data))
    (worker (unwrap! (get-worker worker-id) (err err-worker-not-found)))
  )
    (asserts! (var-get contract-enabled) (err err-owner-only))
    (asserts! (get active worker) (err err-unauthorized))

    (map-set workers
      { worker-id: worker-id }
      (merge worker {
        name: new-name,
        work-type: new-work-type
      })
    )

    (ok true)
  )
)

(define-public (endorse-skill (endorsee-id uint) (skill (string-ascii 30)))
  (let (
    (endorser-data (unwrap! (map-get? worker-principals { principal: tx-sender }) (err err-worker-not-found)))
    (endorser-id (get worker-id endorser-data))
    (endorsee (unwrap! (get-worker endorsee-id) (err err-worker-not-found)))
    (current-time burn-block-height)
  )
    (asserts! (var-get contract-enabled) (err err-owner-only))
    (asserts! (not (is-eq endorser-id endorsee-id)) (err err-unauthorized))
    (asserts! (get active endorsee) (err err-unauthorized))
    (asserts! (is-none (map-get? skill-endorsements { endorser-id: endorser-id, endorsee-id: endorsee-id, skill: skill })) (err err-worker-exists))

    (map-set skill-endorsements
      { endorser-id: endorser-id, endorsee-id: endorsee-id, skill: skill }
      {
        timestamp: current-time,
        verified: false
      }
    )

    (ok true)
  )
)

(define-public (verify-skill-endorsement (endorser-id uint) (endorsee-id uint) (skill (string-ascii 30)))
  (let (
    (endorsement (unwrap! (map-get? skill-endorsements { endorser-id: endorser-id, endorsee-id: endorsee-id, skill: skill }) (err err-worker-not-found)))
  )
    (asserts! (is-eq tx-sender contract-owner) (err err-owner-only))

    (map-set skill-endorsements
      { endorser-id: endorser-id, endorsee-id: endorsee-id, skill: skill }
      (merge endorsement { verified: true })
    )

    (ok true)
  )
)

(define-read-only (get-skill-endorsements (worker-id uint))
  (let (
    (worker (unwrap! (get-worker worker-id) (err err-worker-not-found)))
  )
    (ok {
      worker-name: (get name worker),
      work-type: (get work-type worker),
      endorsements-count: u0
    })
  )
)
