
;; title: StandardsChain
;; version: 1.0.0
;; summary: A decentralized governance system for industry protocols and compliance requirements
;; description: This contract enables organizations to propose, vote on, and implement standardized protocols
;;              and compliance requirements in a decentralized manner.

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_NOT_AUTHORIZED (err u1))
(define-constant ERR_INVALID_PROPOSAL (err u2))
(define-constant ERR_PROPOSAL_NOT_FOUND (err u3))
(define-constant ERR_VOTING_CLOSED (err u4))
(define-constant ERR_ALREADY_VOTED (err u5))
(define-constant ERR_INSUFFICIENT_STAKE (err u6))
(define-constant ERR_PROPOSAL_EXPIRED (err u7))

(define-constant PROPOSAL_DURATION u144) ;; ~24 hours in blocks
(define-constant MIN_STAKE_REQUIRED u1000000) ;; 1 STX minimum stake
(define-constant VOTING_THRESHOLD u50) ;; 50% threshold for approval

;; data vars
;;
(define-data-var next-proposal-id uint u1)
(define-data-var governance-token-supply uint u0)

;; data maps
;;
;; Proposal structure
(define-map proposals
  { proposal-id: uint }
  {
    proposer: principal,
    title: (string-ascii 100),
    description: (string-ascii 500),
    proposal-type: (string-ascii 50), ;; "protocol", "compliance", "governance"
    created-at: uint,
    voting-end: uint,
    yes-votes: uint,
    no-votes: uint,
    total-stake: uint,
    status: (string-ascii 20), ;; "active", "approved", "rejected", "expired"
    executed: bool
  }
)

;; Track votes by proposal and voter
(define-map votes
  { proposal-id: uint, voter: principal }
  { vote: bool, stake: uint, voted-at: uint }
)

;; Stakeholder registry
(define-map stakeholders
  { stakeholder: principal }
  {
    stake: uint,
    reputation: uint,
    joined-at: uint,
    is-organization: bool
  }
)

;; Compliance standards registry
(define-map compliance-standards
  { standard-id: (string-ascii 50) }
  {
    title: (string-ascii 100),
    description: (string-ascii 500),
    category: (string-ascii 50),
    created-by: principal,
    approved-at: uint,
    version: uint
  }
)

;; Protocol registry
(define-map protocols
  { protocol-id: (string-ascii 50) }
  {
    title: (string-ascii 100),
    description: (string-ascii 500),
    specification: (string-ascii 1000),
    created-by: principal,
    approved-at: uint,
    version: uint
  }
)

;; public functions
;;

;; Register as a stakeholder
(define-public (register-stakeholder (stake uint) (is-organization bool))
  (let ((caller tx-sender))
    (asserts! (>= stake MIN_STAKE_REQUIRED) ERR_INSUFFICIENT_STAKE)
    (try! (stx-transfer? stake caller (as-contract tx-sender)))
    (map-set stakeholders
      { stakeholder: caller }
      {
        stake: stake,
        reputation: u100, ;; Starting reputation
        joined-at: block-height,
        is-organization: is-organization
      }
    )
    (var-set governance-token-supply (+ (var-get governance-token-supply) stake))
    (ok true)
  )
)

;; Create a new proposal
(define-public (create-proposal
  (title (string-ascii 100))
  (description (string-ascii 500))
  (proposal-type (string-ascii 50)))
  (let
    (
      (proposal-id (var-get next-proposal-id))
      (caller tx-sender)
      (stakeholder-info (map-get? stakeholders { stakeholder: caller }))
    )
    (asserts! (is-some stakeholder-info) ERR_NOT_AUTHORIZED)
    (asserts! (>= (get stake (unwrap-panic stakeholder-info)) MIN_STAKE_REQUIRED) ERR_INSUFFICIENT_STAKE)

    (map-set proposals
      { proposal-id: proposal-id }
      {
        proposer: caller,
        title: title,
        description: description,
        proposal-type: proposal-type,
        created-at: block-height,
        voting-end: (+ block-height PROPOSAL_DURATION),
        yes-votes: u0,
        no-votes: u0,
        total-stake: u0,
        status: "active",
        executed: false
      }
    )
    (var-set next-proposal-id (+ proposal-id u1))
    (ok proposal-id)
  )
)

;; Vote on a proposal
(define-public (vote-on-proposal (proposal-id uint) (support bool))
  (let
    (
      (caller tx-sender)
      (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) ERR_PROPOSAL_NOT_FOUND))
      (stakeholder-info (unwrap! (map-get? stakeholders { stakeholder: caller }) ERR_NOT_AUTHORIZED))
      (existing-vote (map-get? votes { proposal-id: proposal-id, voter: caller }))
      (voter-stake (get stake stakeholder-info))
    )
    ;; Check if proposal is still active
    (asserts! (is-eq (get status proposal) "active") ERR_VOTING_CLOSED)
    (asserts! (<= block-height (get voting-end proposal)) ERR_PROPOSAL_EXPIRED)
    (asserts! (is-none existing-vote) ERR_ALREADY_VOTED)

    ;; Record the vote
    (map-set votes
      { proposal-id: proposal-id, voter: caller }
      { vote: support, stake: voter-stake, voted-at: block-height }
    )

    ;; Update proposal vote counts
    (if support
      (map-set proposals
        { proposal-id: proposal-id }
        (merge proposal {
          yes-votes: (+ (get yes-votes proposal) voter-stake),
          total-stake: (+ (get total-stake proposal) voter-stake)
        })
      )
      (map-set proposals
        { proposal-id: proposal-id }
        (merge proposal {
          no-votes: (+ (get no-votes proposal) voter-stake),
          total-stake: (+ (get total-stake proposal) voter-stake)
        })
      )
    )
    (ok true)
  )
)

;; Finalize a proposal after voting period
(define-public (finalize-proposal (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) ERR_PROPOSAL_NOT_FOUND))
      (total-votes (get total-stake proposal))
      (yes-votes (get yes-votes proposal))
      (approval-percentage (if (> total-votes u0) (/ (* yes-votes u100) total-votes) u0))
    )
    (asserts! (is-eq (get status proposal) "active") ERR_VOTING_CLOSED)
    (asserts! (> block-height (get voting-end proposal)) ERR_VOTING_CLOSED)

    ;; Determine if proposal passed
    (let ((new-status (if (>= approval-percentage VOTING_THRESHOLD) "approved" "rejected")))
      (map-set proposals
        { proposal-id: proposal-id }
        (merge proposal { status: new-status })
      )
      (ok new-status)
    )
  )
)

;; Execute an approved proposal (register standard or protocol)
(define-public (execute-proposal
  (proposal-id uint)
  (item-id (string-ascii 50))
  (specification (optional (string-ascii 1000))))
  (let
    (
      (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) ERR_PROPOSAL_NOT_FOUND))
      (caller tx-sender)
    )
    (asserts! (is-eq (get status proposal) "approved") ERR_INVALID_PROPOSAL)
    (asserts! (not (get executed proposal)) ERR_INVALID_PROPOSAL)
    (asserts! (is-eq caller (get proposer proposal)) ERR_NOT_AUTHORIZED)

    ;; Register based on proposal type
    (if (is-eq (get proposal-type proposal) "compliance")
      (begin
        (map-set compliance-standards
          { standard-id: item-id }
          {
            title: (get title proposal),
            description: (get description proposal),
            category: (get proposal-type proposal),
            created-by: (get proposer proposal),
            approved-at: block-height,
            version: u1
          }
        )
        (ok "compliance-standard-registered")
      )
      (if (is-eq (get proposal-type proposal) "protocol")
        (begin
          (map-set protocols
            { protocol-id: item-id }
            {
              title: (get title proposal),
              description: (get description proposal),
              specification: (default-to "" specification),
              created-by: (get proposer proposal),
              approved-at: block-height,
              version: u1
            }
          )
          (ok "protocol-registered")
        )
        (ok "governance-change-executed")
      )
    )
  )
)

;; read only functions
;;

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
  (map-get? proposals { proposal-id: proposal-id })
)

;; Get stakeholder info
(define-read-only (get-stakeholder (stakeholder principal))
  (map-get? stakeholders { stakeholder: stakeholder })
)

;; Get vote details
(define-read-only (get-vote (proposal-id uint) (voter principal))
  (map-get? votes { proposal-id: proposal-id, voter: voter })
)

;; Get compliance standard
(define-read-only (get-compliance-standard (standard-id (string-ascii 50)))
  (map-get? compliance-standards { standard-id: standard-id })
)

;; Get protocol
(define-read-only (get-protocol (protocol-id (string-ascii 50)))
  (map-get? protocols { protocol-id: protocol-id })
)

;; Get current proposal ID
(define-read-only (get-next-proposal-id)
  (var-get next-proposal-id)
)

;; Check if proposal is active
(define-read-only (is-proposal-active (proposal-id uint))
  (match (map-get? proposals { proposal-id: proposal-id })
    proposal (and
      (is-eq (get status proposal) "active")
      (<= block-height (get voting-end proposal))
    )
    false
  )
)

;; Get governance token supply
(define-read-only (get-governance-supply)
  (var-get governance-token-supply)
)

;; private functions
;;

;; Calculate voting power based on stake and reputation
(define-private (calculate-voting-power (stake uint) (reputation uint))
  (+ stake (/ (* stake reputation) u100))
)

;; Validate proposal type
(define-private (is-valid-proposal-type (proposal-type (string-ascii 50)))
  (or
    (is-eq proposal-type "protocol")
    (or
      (is-eq proposal-type "compliance")
      (is-eq proposal-type "governance")
    )
  )
)
