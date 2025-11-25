;; title: IntegrationHub
;; version: 1.0.0
;; summary: Cross-protocol integration proposal and reward system
;; description: Ecosystem participants reward cross-protocol integration proposals that receive governance approval

;; constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_PROPOSAL_NOT_FOUND (err u101))
(define-constant ERR_PROPOSAL_ALREADY_EXISTS (err u102))
(define-constant ERR_INVALID_AMOUNT (err u103))
(define-constant ERR_PROPOSAL_NOT_APPROVED (err u104))
(define-constant ERR_ALREADY_VOTED (err u105))
(define-constant ERR_VOTING_CLOSED (err u106))
(define-constant ERR_REWARD_ALREADY_CLAIMED (err u107))
(define-constant ERR_INSUFFICIENT_FUNDS (err u108))

;; data vars
(define-data-var proposal-counter uint u0)
(define-data-var min-votes-required uint u3)

;; data maps
(define-map proposals
    uint
    {
        proposer: principal,
        title: (string-ascii 100),
        description: (string-ascii 500),
        target-protocol: (string-ascii 50),
        reward-amount: uint,
        votes-for: uint,
        votes-against: uint,
        status: (string-ascii 20),
        created-at: uint,
        voting-ends-at: uint,
        reward-claimed: bool
    }
)

(define-map votes
    {proposal-id: uint, voter: principal}
    {vote: bool, weight: uint}
)

(define-map proposal-contributors
    uint
    (list 50 {contributor: principal, amount: uint})
)

;; read only functions

(define-read-only (get-proposal (proposal-id uint))
    (map-get? proposals proposal-id)
)

(define-read-only (get-vote (proposal-id uint) (voter principal))
    (map-get? votes {proposal-id: proposal-id, voter: voter})
)

(define-read-only (get-proposal-count)
    (var-get proposal-counter)
)

(define-read-only (get-min-votes-required)
    (var-get min-votes-required)
)

(define-read-only (has-voted (proposal-id uint) (voter principal))
    (is-some (map-get? votes {proposal-id: proposal-id, voter: voter}))
)

(define-read-only (get-proposal-contributors (proposal-id uint))
    (default-to (list) (map-get? proposal-contributors proposal-id))
)

;; public functions

(define-public (create-proposal
    (title (string-ascii 100))
    (description (string-ascii 500))
    (target-protocol (string-ascii 50))
    (voting-duration uint))
    (let
        (
            (proposal-id (+ (var-get proposal-counter) u1))
        )
        (asserts! (> voting-duration u0) ERR_INVALID_AMOUNT)

        (map-set proposals proposal-id {
            proposer: tx-sender,
            title: title,
            description: description,
            target-protocol: target-protocol,
            reward-amount: u0,
            votes-for: u0,
            votes-against: u0,
            status: "pending",
            created-at: stacks-block-height,
            voting-ends-at: (+ stacks-block-height voting-duration),
            reward-claimed: false
        })

        (var-set proposal-counter proposal-id)
        (ok proposal-id)
    )
)

(define-public (contribute-reward (proposal-id uint) (amount uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) ERR_PROPOSAL_NOT_FOUND))
            (current-contributors (default-to (list) (map-get? proposal-contributors proposal-id)))
        )
        (asserts! (> amount u0) ERR_INVALID_AMOUNT)

        ;; Transfer STX from contributor to contract
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))

        ;; Update proposal reward amount
        (map-set proposals proposal-id
            (merge proposal {reward-amount: (+ (get reward-amount proposal) amount)})
        )

        ;; Track contributor
        (map-set proposal-contributors proposal-id
            (unwrap-panic (as-max-len?
                (append current-contributors {contributor: tx-sender, amount: amount})
                u50))
        )

        (ok true)
    )
)

(define-public (vote (proposal-id uint) (vote-for bool) (weight uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) ERR_PROPOSAL_NOT_FOUND))
        )
        (asserts! (not (has-voted proposal-id tx-sender)) ERR_ALREADY_VOTED)
        (asserts! (<= stacks-block-height (get voting-ends-at proposal)) ERR_VOTING_CLOSED)
        (asserts! (> weight u0) ERR_INVALID_AMOUNT)

        ;; Record vote
        (map-set votes {proposal-id: proposal-id, voter: tx-sender}
            {vote: vote-for, weight: weight}
        )

        ;; Update vote counts
        (if vote-for
            (map-set proposals proposal-id
                (merge proposal {votes-for: (+ (get votes-for proposal) weight)})
            )
            (map-set proposals proposal-id
                (merge proposal {votes-against: (+ (get votes-against proposal) weight)})
            )
        )

        (ok true)
    )
)

(define-public (finalize-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) ERR_PROPOSAL_NOT_FOUND))
            (votes-for (get votes-for proposal))
            (votes-against (get votes-against proposal))
            (total-votes (+ votes-for votes-against))
        )
        (asserts! (>= stacks-block-height (get voting-ends-at proposal)) ERR_VOTING_CLOSED)

        ;; Determine if proposal is approved
        (let
            (
                (is-approved (and
                    (>= total-votes (var-get min-votes-required))
                    (> votes-for votes-against)
                ))
            )
            (map-set proposals proposal-id
                (merge proposal {
                    status: (if is-approved "approved" "rejected")
                })
            )
            (ok is-approved)
        )
    )
)

(define-public (claim-reward (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) ERR_PROPOSAL_NOT_FOUND))
            (reward-amount (get reward-amount proposal))
        )
        (asserts! (is-eq (get proposer proposal) tx-sender) ERR_UNAUTHORIZED)
        (asserts! (is-eq (get status proposal) "approved") ERR_PROPOSAL_NOT_APPROVED)
        (asserts! (not (get reward-claimed proposal)) ERR_REWARD_ALREADY_CLAIMED)
        (asserts! (> reward-amount u0) ERR_INVALID_AMOUNT)

        ;; Transfer reward from contract to proposer
        (try! (as-contract (stx-transfer? reward-amount tx-sender (get proposer proposal))))

        ;; Mark reward as claimed
        (map-set proposals proposal-id
            (merge proposal {reward-claimed: true})
        )

        (ok reward-amount)
    )
)

;; admin functions

(define-public (set-min-votes-required (new-min uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (asserts! (> new-min u0) ERR_INVALID_AMOUNT)
        (var-set min-votes-required new-min)
        (ok true)
    )
)
