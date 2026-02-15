;; title: PerformanceProtocol
;; version: 1.0.0
;; summary: Creative partnership voting contract for performer engagement and showcase collaboration
;; description: Enables community-driven curation through voting on performer engagements,
;;              showcase collaborations, and maintains reputation scoring for participants

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-voted (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-not-authorized (err u104))
(define-constant err-proposal-closed (err u105))
(define-constant err-invalid-parameters (err u106))

;; Voting thresholds
(define-constant min-reputation u10)
(define-constant proposal-duration u144) ;; ~1 day in blocks (10 min blocks)

;; data vars
(define-data-var proposal-count uint u0)
(define-data-var performer-count uint u0)

;; data maps

;; Performer profiles with reputation scores
(define-map performers
    principal
    {
        reputation: uint,
        total-votes-received: uint,
        successful-collaborations: uint,
        joined-at: uint
    }
)

;; Proposals for engagements and collaborations
(define-map proposals
    uint
    {
        proposer: principal,
        performer: principal,
        proposal-type: (string-ascii 20), ;; "engagement" or "collaboration"
        title: (string-utf8 100),
        description: (string-utf8 500),
        votes-for: uint,
        votes-against: uint,
        created-at: uint,
        ends-at: uint,
        executed: bool,
        status: (string-ascii 10) ;; "active", "passed", "rejected"
    }
)

;; Track votes to prevent double voting
(define-map votes
    { proposal-id: uint, voter: principal }
    { vote: bool, weight: uint }
)

;; Showcase collaborations that have been approved
(define-map collaborations
    uint
    {
        proposal-id: uint,
        performer: principal,
        curator: principal,
        approved-at: uint,
        completed: bool
    }
)

;; Track collaboration count
(define-data-var collaboration-count uint u0)

;; private functions

;; Calculate voting weight based on reputation
(define-private (calculate-vote-weight (voter principal))
    (let ((performer-data (map-get? performers voter)))
        (match performer-data
            data (+ u1 (/ (get reputation data) u10))
            u1
        )
    )
)

;; Update performer reputation
(define-private (update-reputation (performer principal) (delta int))
    (match (map-get? performers performer)
        current-data (ok (map-set performers performer
            (merge current-data {
                reputation: (if (> delta 0)
                    (+ (get reputation current-data) (to-uint delta))
                    (if (>= (get reputation current-data) (to-uint (* delta -1)))
                        (- (get reputation current-data) (to-uint (* delta -1)))
                        u0
                    )
                )
            })
        ))
        err-not-found
    )
)

;; read only functions

;; Get performer profile
(define-read-only (get-performer (performer principal))
    (map-get? performers performer)
)

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
    (map-get? proposals proposal-id)
)

;; Get vote details
(define-read-only (get-vote (proposal-id uint) (voter principal))
    (map-get? votes { proposal-id: proposal-id, voter: voter })
)

;; Get collaboration details
(define-read-only (get-collaboration (collaboration-id uint))
    (map-get? collaborations collaboration-id)
)

;; Get total proposals
(define-read-only (get-proposal-count)
    (ok (var-get proposal-count))
)

;; Get total performers
(define-read-only (get-performer-count)
    (ok (var-get performer-count))
)

;; Check if proposal is active
(define-read-only (is-proposal-active (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal (and
            (is-eq (get status proposal) "active")
            (< stacks-block-height (get ends-at proposal))
        )
        false
    )
)

;; public functions

;; Register as a performer
(define-public (register-performer)
    (let ((caller tx-sender))
        (asserts! (is-none (map-get? performers caller)) err-already-exists)
        (map-set performers caller {
            reputation: u50,
            total-votes-received: u0,
            successful-collaborations: u0,
            joined-at: stacks-block-height
        })
        (var-set performer-count (+ (var-get performer-count) u1))
        (ok true)
    )
)

;; Create a proposal for engagement or collaboration
(define-public (create-proposal
    (performer principal)
    (proposal-type (string-ascii 20))
    (title (string-utf8 100))
    (description (string-utf8 500)))
    (let
        (
            (proposal-id (+ (var-get proposal-count) u1))
            (caller tx-sender)
        )
        ;; Validate inputs
        (asserts! (or (is-eq proposal-type "engagement") (is-eq proposal-type "collaboration")) err-invalid-parameters)
        (asserts! (is-some (map-get? performers performer)) err-not-found)

        ;; Create proposal
        (map-set proposals proposal-id {
            proposer: caller,
            performer: performer,
            proposal-type: proposal-type,
            title: title,
            description: description,
            votes-for: u0,
            votes-against: u0,
            created-at: stacks-block-height,
            ends-at: (+ stacks-block-height proposal-duration),
            executed: false,
            status: "active"
        })

        (var-set proposal-count proposal-id)
        (ok proposal-id)
    )
)

;; Vote on a proposal
(define-public (vote-on-proposal (proposal-id uint) (vote-for bool))
    (let
        (
            (caller tx-sender)
            (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
            (vote-weight (calculate-vote-weight caller))
        )
        ;; Validate voting conditions
        (asserts! (is-none (map-get? votes { proposal-id: proposal-id, voter: caller })) err-already-voted)
        (asserts! (is-proposal-active proposal-id) err-proposal-closed)

        ;; Record vote
        (map-set votes
            { proposal-id: proposal-id, voter: caller }
            { vote: vote-for, weight: vote-weight }
        )

        ;; Update vote counts
        (map-set proposals proposal-id
            (merge proposal {
                votes-for: (if vote-for
                    (+ (get votes-for proposal) vote-weight)
                    (get votes-for proposal)
                ),
                votes-against: (if (not vote-for)
                    (+ (get votes-against proposal) vote-weight)
                    (get votes-against proposal)
                )
            })
        )

        (ok true)
    )
)

;; Finalize a proposal after voting period
(define-public (finalize-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
            (passed (> (get votes-for proposal) (get votes-against proposal)))
        )
        ;; Validate proposal can be finalized
        (asserts! (>= stacks-block-height (get ends-at proposal)) err-proposal-closed)
        (asserts! (not (get executed proposal)) err-already-exists)

        ;; Update proposal status
        (map-set proposals proposal-id
            (merge proposal {
                executed: true,
                status: (if passed "passed" "rejected")
            })
        )

        ;; Update performer reputation based on outcome
        (if passed
            (begin
                (try! (update-reputation (get performer proposal) 10))

                ;; If it's a collaboration, create collaboration record
                (if (is-eq (get proposal-type proposal) "collaboration")
                    (let ((collab-id (+ (var-get collaboration-count) u1)))
                        (map-set collaborations collab-id {
                            proposal-id: proposal-id,
                            performer: (get performer proposal),
                            curator: (get proposer proposal),
                            approved-at: stacks-block-height,
                            completed: false
                        })
                        (var-set collaboration-count collab-id)
                        (ok true)
                    )
                    (ok true)
                )
            )
            (ok true)
        )
    )
)

;; Complete a collaboration
(define-public (complete-collaboration (collaboration-id uint))
    (let
        (
            (collaboration (unwrap! (map-get? collaborations collaboration-id) err-not-found))
            (caller tx-sender)
        )
        ;; Only curator or performer can mark as complete
        (asserts! (or
            (is-eq caller (get curator collaboration))
            (is-eq caller (get performer collaboration))
        ) err-not-authorized)

        (asserts! (not (get completed collaboration)) err-already-exists)

        ;; Mark as completed
        (map-set collaborations collaboration-id
            (merge collaboration { completed: true })
        )

        ;; Update performer stats
        (let ((performer-data (unwrap! (map-get? performers (get performer collaboration)) err-not-found)))
            (map-set performers (get performer collaboration)
                (merge performer-data {
                    successful-collaborations: (+ (get successful-collaborations performer-data) u1),
                    reputation: (+ (get reputation performer-data) u20)
                })
            )
        )

        (ok true)
    )
)

;; Award reputation (contract owner only, for external achievements)
(define-public (award-reputation (performer principal) (amount uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (is-some (map-get? performers performer)) err-not-found)
        (update-reputation performer (to-int amount))
    )
)
