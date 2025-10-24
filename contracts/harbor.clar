;; Harbor Alliance - Cooperative Safety Net Protocol
;; Peer-to-peer emergency assistance network

(define-constant initiator tx-sender)
(define-constant err-initiator-role (err u100))
(define-constant err-operational (err u101))
(define-constant err-offline (err u102))
(define-constant err-harbor-absent (err u103))
(define-constant err-capital-shortage (err u104))
(define-constant err-non-ally (err u105))
(define-constant err-appeal-absent (err u106))
(define-constant err-title-blank (err u107))
(define-constant err-commitment-zero (err u108))
(define-constant err-threshold-low (err u109))
(define-constant err-identifier-bad (err u110))
(define-constant err-amount-bad (err u111))
(define-constant err-not-guardian (err u112))
(define-constant err-guardian-self (err u113))
(define-constant err-trace-absent (err u114))
(define-constant err-expired-window (err u115))
(define-constant err-window-zero (err u116))

(define-data-var alliance-ready bool false)
(define-data-var harbor-tally uint u0)
(define-data-var trace-tally uint u0)

(define-map safe-harbors
  { harbor-num: uint }
  {
    title: (string-ascii 50),
    fund-pool: uint,
    commitment: uint,
    aid-threshold: uint,
    allies: (list 200 principal),
    guardian: principal,
    response-window: uint,
    genesis-time: uint
  }
)

(define-map aid-appeals
  { appeal-num: uint }
  {
    harbor-num: uint,
    appellant: principal,
    aid-sought: uint,
    resolution: (string-ascii 20),
    timestamp: uint
  }
)

(define-map action-traces
  { trace-num: uint }
  {
    action: (string-ascii 20),
    harbor-num: (optional uint),
    appeal-num: (optional uint),
    actor: (optional principal),
    figure: (optional uint)
  }
)

(define-private (trace-action (action (string-ascii 20)) (harbor-num (optional uint)) (appeal-num (optional uint)) (actor (optional principal)) (figure (optional uint)))
  (let ((trace-num (+ (var-get trace-tally) u1)))
    (var-set trace-tally trace-num)
    (map-set action-traces { trace-num: trace-num } { action: action, harbor-num: harbor-num, appeal-num: appeal-num, actor: actor, figure: figure })
    trace-num
  )
)

(define-public (launch-alliance)
  (begin
    (asserts! (is-eq tx-sender initiator) err-initiator-role)
    (asserts! (not (var-get alliance-ready)) err-operational)
    (var-set alliance-ready true)
    (trace-action "launch" none none none none)
    (ok true)
  )
)

(define-public (establish-harbor (title (string-ascii 50)) (commitment uint) (aid-threshold uint) (guardian principal) (response-window uint))
  (begin
    (asserts! (var-get alliance-ready) err-offline)
    (asserts! (> (len title) u0) err-title-blank)
    (asserts! (> commitment u0) err-commitment-zero)
    (asserts! (> aid-threshold commitment) err-threshold-low)
    (asserts! (not (is-eq guardian tx-sender)) err-guardian-self)
    (asserts! (> response-window u0) err-window-zero)
    (let ((harbor-num (+ (var-get harbor-tally) u1)) (genesis-time (unwrap-panic (get-block-info? time u0))))
      (map-set safe-harbors { harbor-num: harbor-num } { title: title, fund-pool: u0, commitment: commitment, aid-threshold: aid-threshold, allies: (list), guardian: guardian, response-window: response-window, genesis-time: genesis-time })
      (var-set harbor-tally harbor-num)
      (trace-action "establish" (some harbor-num) none (some guardian) none)
      (ok harbor-num)
    )
  )
)

(define-public (seek-alliance (harbor-num uint))
  (begin
    (asserts! (var-get alliance-ready) err-offline)
    (asserts! (> harbor-num u0) err-identifier-bad)
    (asserts! (<= harbor-num (var-get harbor-tally)) err-harbor-absent)
    (let ((harbor (unwrap! (map-get? safe-harbors { harbor-num: harbor-num }) err-harbor-absent)))
      (asserts! (is-eq (stx-transfer? (get commitment harbor) tx-sender (as-contract tx-sender)) (ok true)) err-capital-shortage)
      (trace-action "alliance-seek" (some harbor-num) none (some tx-sender) none)
      (ok true)
    )
  )
)

(define-public (welcome-ally (harbor-num uint) (ally principal))
  (begin
    (asserts! (var-get alliance-ready) err-offline)
    (asserts! (> harbor-num u0) err-identifier-bad)
    (asserts! (<= harbor-num (var-get harbor-tally)) err-harbor-absent)
    (let ((harbor (unwrap! (map-get? safe-harbors { harbor-num: harbor-num }) err-harbor-absent)))
      (asserts! (is-eq tx-sender (get guardian harbor)) err-not-guardian)
      (asserts! (not (is-eq ally tx-sender)) err-guardian-self)
      (map-set safe-harbors { harbor-num: harbor-num } (merge harbor { fund-pool: (+ (get fund-pool harbor) (get commitment harbor)), allies: (unwrap! (as-max-len? (append (get allies harbor) ally) u200) err-harbor-absent) }))
      (trace-action "welcome" (some harbor-num) none (some ally) none)
      (ok true)
    )
  )
)

(define-public (raise-appeal (harbor-num uint) (aid-sought uint))
  (begin
    (asserts! (var-get alliance-ready) err-offline)
    (asserts! (> harbor-num u0) err-identifier-bad)
    (asserts! (<= harbor-num (var-get harbor-tally)) err-harbor-absent)
    (asserts! (> aid-sought u0) err-amount-bad)
    (let ((harbor (unwrap! (map-get? safe-harbors { harbor-num: harbor-num }) err-harbor-absent)) (appeal-num (+ (var-get harbor-tally) u1)) (timestamp (unwrap-panic (get-block-info? time u0))))
      (asserts! (is-some (index-of (get allies harbor) tx-sender)) err-non-ally)
      (asserts! (<= aid-sought (get aid-threshold harbor)) err-capital-shortage)
      (asserts! (<= timestamp (+ (get genesis-time harbor) (get response-window harbor))) err-expired-window)
      (map-set aid-appeals { appeal-num: appeal-num } { harbor-num: harbor-num, appellant: tx-sender, aid-sought: aid-sought, resolution: "evaluating", timestamp: timestamp })
      (var-set harbor-tally appeal-num)
      (trace-action "raise-appeal" (some harbor-num) (some appeal-num) (some tx-sender) (some aid-sought))
      (ok appeal-num)
    )
  )
)

(define-public (pass-guardianship (harbor-num uint) (successor principal))
  (begin
    (asserts! (var-get alliance-ready) err-offline)
    (asserts! (> harbor-num u0) err-identifier-bad)
    (asserts! (<= harbor-num (var-get harbor-tally)) err-harbor-absent)
    (asserts! (not (is-eq successor tx-sender)) err-guardian-self)
    (let ((harbor (unwrap! (map-get? safe-harbors { harbor-num: harbor-num }) err-harbor-absent)))
      (asserts! (is-eq tx-sender (get guardian harbor)) err-not-guardian)
      (map-set safe-harbors { harbor-num: harbor-num } (merge harbor { guardian: successor }))
      (trace-action "pass-guard" (some harbor-num) none (some successor) none)
      (ok true)
    )
  )
)

(define-read-only (view-harbor (harbor-num uint))
  (begin
    (asserts! (> harbor-num u0) err-identifier-bad)
    (asserts! (<= harbor-num (var-get harbor-tally)) err-harbor-absent)
    (ok (unwrap! (map-get? safe-harbors { harbor-num: harbor-num }) err-harbor-absent))
  )
)

(define-read-only (view-appeal (appeal-num uint))
  (begin
    (asserts! (> appeal-num u0) err-identifier-bad)
    (asserts! (<= appeal-num (var-get harbor-tally)) err-appeal-absent)
    (ok (unwrap! (map-get? aid-appeals { appeal-num: appeal-num }) err-appeal-absent))
  )
)

(define-read-only (view-trace (trace-num uint))
  (begin
    (asserts! (> trace-num u0) err-identifier-bad)
    (asserts! (<= trace-num (var-get trace-tally)) err-trace-absent)
    (ok (unwrap! (map-get? action-traces { trace-num: trace-num }) err-trace-absent))
  )
)

(define-read-only (trace-count)
  (ok (var-get trace-tally))
)