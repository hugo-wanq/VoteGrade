;; title: VoteGrade
;; version: 1.0.0
;; summary: Assigns quality grades to governance proposals
;; description: On-chain grading system that evaluates governance proposals
;; based on success rate and community adoption metrics

;; traits
;;

;; token definitions
;;

;; constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-PROPOSAL-NOT-FOUND (err u101))
(define-constant ERR-PROPOSAL-EXISTS (err u102))
(define-constant ERR-INVALID-GRADE (err u103))
(define-constant ERR-ALREADY-VOTED (err u104))
(define-constant ERR-PROPOSAL-CLOSED (err u105))

;; Grade thresholds (in basis points, 10000 = 100%)
(define-constant GRADE-A-THRESHOLD u8000) ;; 80%+ success rate
(define-constant GRADE-B-THRESHOLD u6000) ;; 60-79% success rate
(define-constant GRADE-C-THRESHOLD u4000) ;; 40-59% success rate
(define-constant GRADE-D-THRESHOLD u2000) ;; 20-39% success rate
;; Below 20% = Grade F

;; data vars
(define-data-var proposal-count uint u0)

;; data maps
(define-map proposals
    { proposal-id: uint }
    {
        title: (string-ascii 100),
        creator: principal,
        votes-for: uint,
        votes-against: uint,
        total-participants: uint,
        is-active: bool,
        created-at: uint,
        grade: (string-ascii 2)
    }
)

(define-map voter-records
    { proposal-id: uint, voter: principal }
    { voted: bool, vote-for: bool }
)

(define-map creator-stats
    { creator: principal }
    {
        total-proposals: uint,
        successful-proposals: uint,
        total-participation: uint
    }
)

;; public functions

;; Create a new proposal
(define-public (create-proposal (title (string-ascii 100)))
    (let
        (
            (new-id (+ (var-get proposal-count) u1))
            (current-stats (default-to
                { total-proposals: u0, successful-proposals: u0, total-participation: u0 }
                (map-get? creator-stats { creator: tx-sender })
            ))
        )
        (map-set proposals
            { proposal-id: new-id }
            {
                title: title,
                creator: tx-sender,
                votes-for: u0,
                votes-against: u0,
                total-participants: u0,
                is-active: true,
                created-at: stacks-block-height,
                grade: "NG"
            }
        )
        (map-set creator-stats
            { creator: tx-sender }
            {
                total-proposals: (+ (get total-proposals current-stats) u1),
                successful-proposals: (get successful-proposals current-stats),
                total-participation: (get total-participation current-stats)
            }
        )
        (var-set proposal-count new-id)
        (ok new-id)
    )
)

;; Cast a vote on a proposal
(define-public (vote (proposal-id uint) (vote-for bool))
    (let
        (
            (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) ERR-PROPOSAL-NOT-FOUND))
            (has-voted (default-to { voted: false, vote-for: false }
                (map-get? voter-records { proposal-id: proposal-id, voter: tx-sender })))
        )
        (asserts! (get is-active proposal) ERR-PROPOSAL-CLOSED)
        (asserts! (not (get voted has-voted)) ERR-ALREADY-VOTED)

        (map-set voter-records
            { proposal-id: proposal-id, voter: tx-sender }
            { voted: true, vote-for: vote-for }
        )

        (map-set proposals
            { proposal-id: proposal-id }
            (merge proposal {
                votes-for: (if vote-for
                    (+ (get votes-for proposal) u1)
                    (get votes-for proposal)),
                votes-against: (if vote-for
                    (get votes-against proposal)
                    (+ (get votes-against proposal) u1)),
                total-participants: (+ (get total-participants proposal) u1)
            })
        )
        (ok true)
    )
)

;; Close a proposal and calculate its grade
(define-public (close-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) ERR-PROPOSAL-NOT-FOUND))
            (creator (get creator proposal))
        )
        (asserts! (or (is-eq tx-sender creator) (is-eq tx-sender CONTRACT-OWNER)) ERR-NOT-AUTHORIZED)
        (asserts! (get is-active proposal) ERR-PROPOSAL-CLOSED)

        (let
            (
                (calculated-grade (calculate-grade
                    (get votes-for proposal)
                    (get votes-against proposal)
                    (get total-participants proposal)))
                (is-successful (or (is-eq calculated-grade "A") (is-eq calculated-grade "B")))
                (creator-current-stats (default-to
                    { total-proposals: u0, successful-proposals: u0, total-participation: u0 }
                    (map-get? creator-stats { creator: creator })
                ))
            )
            (map-set proposals
                { proposal-id: proposal-id }
                (merge proposal {
                    is-active: false,
                    grade: calculated-grade
                })
            )

            ;; Update creator stats
            (map-set creator-stats
                { creator: creator }
                {
                    total-proposals: (get total-proposals creator-current-stats),
                    successful-proposals: (if is-successful
                        (+ (get successful-proposals creator-current-stats) u1)
                        (get successful-proposals creator-current-stats)),
                    total-participation: (+ (get total-participation creator-current-stats)
                        (get total-participants proposal))
                }
            )
            (ok calculated-grade)
        )
    )
)

;; read only functions

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
    (map-get? proposals { proposal-id: proposal-id })
)

;; Get the grade for a specific proposal
(define-read-only (get-proposal-grade (proposal-id uint))
    (match (map-get? proposals { proposal-id: proposal-id })
        proposal (ok (get grade proposal))
        ERR-PROPOSAL-NOT-FOUND
    )
)

;; Get creator statistics
(define-read-only (get-creator-stats (creator principal))
    (default-to
        { total-proposals: u0, successful-proposals: u0, total-participation: u0 }
        (map-get? creator-stats { creator: creator })
    )
)

;; Calculate creator success rate (in basis points)
(define-read-only (get-creator-success-rate (creator principal))
    (let
        (
            (stats (get-creator-stats creator))
            (total (get total-proposals stats))
            (successful (get successful-proposals stats))
        )
        (if (is-eq total u0)
            u0
            (/ (* successful u10000) total)
        )
    )
)

;; Get total number of proposals
(define-read-only (get-proposal-count)
    (var-get proposal-count)
)

;; Check if user has voted on a proposal
(define-read-only (has-voted (proposal-id uint) (voter principal))
    (match (map-get? voter-records { proposal-id: proposal-id, voter: voter })
        record (get voted record)
        false
    )
)

;; Get vote details for a user on a proposal
(define-read-only (get-vote-details (proposal-id uint) (voter principal))
    (map-get? voter-records { proposal-id: proposal-id, voter: voter })
)

;; Calculate approval rate for a proposal (in basis points)
(define-read-only (get-approval-rate (proposal-id uint))
    (match (map-get? proposals { proposal-id: proposal-id })
        proposal
        (let
            (
                (total-votes (+ (get votes-for proposal) (get votes-against proposal)))
            )
            (if (is-eq total-votes u0)
                (ok u0)
                (ok (/ (* (get votes-for proposal) u10000) total-votes))
            )
        )
        ERR-PROPOSAL-NOT-FOUND
    )
)

;; private functions

;; Calculate grade based on votes
(define-private (calculate-grade (votes-for uint) (votes-against uint) (participants uint))
    (let
        (
            (total-votes (+ votes-for votes-against))
            (success-rate (if (is-eq total-votes u0)
                u0
                (/ (* votes-for u10000) total-votes)))
        )
        (if (>= success-rate GRADE-A-THRESHOLD)
            "A"
            (if (>= success-rate GRADE-B-THRESHOLD)
                "B"
                (if (>= success-rate GRADE-C-THRESHOLD)
                    "C"
                    (if (>= success-rate GRADE-D-THRESHOLD)
                        "D"
                        "F"
                    )
                )
            )
        )
    )
)
