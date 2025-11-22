;; title: CurriculumVote
;; version: 1.0.0
;; summary: Educational pathway governance protocol for academic program development
;; description: A decentralized system for managing curriculum proposals, stakeholder voting,
;;              and course offering prioritization with oracle integration

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-vote (err u104))
(define-constant err-voting-closed (err u105))
(define-constant err-voting-active (err u106))
(define-constant err-already-voted (err u107))
(define-constant err-not-stakeholder (err u108))
(define-constant err-invalid-status (err u109))

;; Stakeholder roles
(define-constant role-admin u1)
(define-constant role-faculty u2)
(define-constant role-student u3)
(define-constant role-industry u4)
(define-constant role-oracle u5)

;; Proposal statuses
(define-constant status-proposed u1)
(define-constant status-voting u2)
(define-constant status-approved u3)
(define-constant status-rejected u4)
(define-constant status-implemented u5)

;; data vars
;;
(define-data-var proposal-nonce uint u0)
(define-data-var course-nonce uint u0)
(define-data-var voting-period uint u1008) ;; ~1 week in blocks (assuming 10 min blocks)
(define-data-var min-quorum uint u50) ;; Minimum 50% participation

;; data maps
;;

;; Stakeholder registry
(define-map stakeholders
    principal
    {
        role: uint,
        voting-weight: uint,
        registered-at: uint,
        active: bool
    }
)

;; Curriculum proposals
(define-map proposals
    uint
    {
        proposer: principal,
        title: (string-ascii 100),
        description: (string-utf8 500),
        course-ids: (list 10 uint),
        created-at: uint,
        voting-ends-at: uint,
        status: uint,
        votes-for: uint,
        votes-against: uint,
        total-voters: uint
    }
)

;; Vote tracking
(define-map votes
    {proposal-id: uint, voter: principal}
    {
        vote: bool, ;; true = for, false = against
        weight: uint,
        voted-at: uint
    }
)

;; Course offerings
(define-map courses
    uint
    {
        name: (string-ascii 100),
        code: (string-ascii 20),
        description: (string-utf8 500),
        credits: uint,
        priority-score: uint,
        semester: (string-ascii 20),
        instructor: (optional principal),
        max-students: uint,
        enrolled-count: uint,
        active: bool
    }
)

;; Oracle data for curriculum recommendations
(define-map oracle-data
    uint ;; timestamp or data-id
    {
        oracle: principal,
        data-type: (string-ascii 50), ;; e.g., "industry-demand", "enrollment-prediction"
        value: uint,
        metadata: (string-utf8 200),
        submitted-at: uint
    }
)

;; Course enrollments
(define-map enrollments
    {course-id: uint, student: principal}
    {
        enrolled-at: uint,
        status: (string-ascii 20)
    }
)

;; public functions
;;

;; Register as a stakeholder
(define-public (register-stakeholder (role uint) (voting-weight uint))
    (let
        (
            (caller tx-sender)
        )
        (asserts! (is-none (map-get? stakeholders caller)) err-already-exists)
        (asserts! (and (>= role role-admin) (<= role role-oracle)) err-invalid-status)
        (ok (map-set stakeholders caller {
            role: role,
            voting-weight: voting-weight,
            registered-at: stacks-block-height,
            active: true
        }))
    )
)

;; Update stakeholder status (admin only)
(define-public (update-stakeholder (stakeholder principal) (active bool) (new-weight uint))
    (let
        (
            (caller tx-sender)
        )
        (asserts! (is-eq caller contract-owner) err-owner-only)
        (asserts! (is-some (map-get? stakeholders stakeholder)) err-not-found)
        (ok (map-set stakeholders stakeholder
            (merge (unwrap-panic (map-get? stakeholders stakeholder))
                {active: active, voting-weight: new-weight}
            )
        ))
    )
)

;; Create a new curriculum proposal
(define-public (create-proposal
    (title (string-ascii 100))
    (description (string-utf8 500))
    (course-ids (list 10 uint))
)
    (let
        (
            (proposal-id (+ (var-get proposal-nonce) u1))
            (caller tx-sender)
            (stakeholder-info (unwrap! (map-get? stakeholders caller) err-not-stakeholder))
        )
        (asserts! (get active stakeholder-info) err-unauthorized)
        (var-set proposal-nonce proposal-id)
        (ok (map-set proposals proposal-id {
            proposer: caller,
            title: title,
            description: description,
            course-ids: course-ids,
            created-at: stacks-block-height,
            voting-ends-at: u0,
            status: status-proposed,
            votes-for: u0,
            votes-against: u0,
            total-voters: u0
        }))
    )
)

;; Start voting on a proposal (admin only)
(define-public (start-voting (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
            (caller tx-sender)
        )
        (asserts! (is-eq caller contract-owner) err-owner-only)
        (asserts! (is-eq (get status proposal) status-proposed) err-invalid-status)
        (ok (map-set proposals proposal-id
            (merge proposal {
                status: status-voting,
                voting-ends-at: (+ stacks-block-height (var-get voting-period))
            })
        ))
    )
)

;; Cast a vote on a proposal
(define-public (cast-vote (proposal-id uint) (vote-for bool))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
            (caller tx-sender)
            (stakeholder-info (unwrap! (map-get? stakeholders caller) err-not-stakeholder))
            (vote-weight (get voting-weight stakeholder-info))
        )
        (asserts! (get active stakeholder-info) err-unauthorized)
        (asserts! (is-eq (get status proposal) status-voting) err-voting-closed)
        (asserts! (<= stacks-block-height (get voting-ends-at proposal)) err-voting-closed)
        (asserts! (is-none (map-get? votes {proposal-id: proposal-id, voter: caller})) err-already-voted)

        ;; Record the vote
        (map-set votes {proposal-id: proposal-id, voter: caller} {
            vote: vote-for,
            weight: vote-weight,
            voted-at: stacks-block-height
        })

        ;; Update proposal vote counts
        (ok (map-set proposals proposal-id
            (merge proposal {
                votes-for: (if vote-for (+ (get votes-for proposal) vote-weight) (get votes-for proposal)),
                votes-against: (if vote-for (get votes-against proposal) (+ (get votes-against proposal) vote-weight)),
                total-voters: (+ (get total-voters proposal) u1)
            })
        ))
    )
)

;; Finalize voting and determine outcome
(define-public (finalize-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
            (caller tx-sender)
            (votes-for (get votes-for proposal))
            (votes-against (get votes-against proposal))
            (total-votes (+ votes-for votes-against))
        )
        (asserts! (is-eq caller contract-owner) err-owner-only)
        (asserts! (is-eq (get status proposal) status-voting) err-invalid-status)
        (asserts! (> stacks-block-height (get voting-ends-at proposal)) err-voting-active)

        ;; Determine outcome
        (ok (map-set proposals proposal-id
            (merge proposal {
                status: (if (> votes-for votes-against) status-approved status-rejected)
            })
        ))
    )
)

;; Add or update a course offering
(define-public (add-course
    (name (string-ascii 100))
    (code (string-ascii 20))
    (description (string-utf8 500))
    (credits uint)
    (semester (string-ascii 20))
    (instructor (optional principal))
    (max-students uint)
)
    (let
        (
            (course-id (+ (var-get course-nonce) u1))
            (caller tx-sender)
        )
        (asserts! (is-eq caller contract-owner) err-owner-only)
        (var-set course-nonce course-id)
        (ok (map-set courses course-id {
            name: name,
            code: code,
            description: description,
            credits: credits,
            priority-score: u0,
            semester: semester,
            instructor: instructor,
            max-students: max-students,
            enrolled-count: u0,
            active: true
        }))
    )
)

;; Update course priority score
(define-public (update-course-priority (course-id uint) (priority-score uint))
    (let
        (
            (course (unwrap! (map-get? courses course-id) err-not-found))
            (caller tx-sender)
        )
        (asserts! (is-eq caller contract-owner) err-owner-only)
        (ok (map-set courses course-id
            (merge course {priority-score: priority-score})
        ))
    )
)

;; Enroll student in a course
(define-public (enroll-course (course-id uint))
    (let
        (
            (course (unwrap! (map-get? courses course-id) err-not-found))
            (caller tx-sender)
            (stakeholder-info (unwrap! (map-get? stakeholders caller) err-not-stakeholder))
            (current-enrolled (get enrolled-count course))
        )
        (asserts! (is-eq (get role stakeholder-info) role-student) err-unauthorized)
        (asserts! (get active course) err-invalid-status)
        (asserts! (< current-enrolled (get max-students course)) err-invalid-status)
        (asserts! (is-none (map-get? enrollments {course-id: course-id, student: caller})) err-already-exists)

        ;; Record enrollment
        (map-set enrollments {course-id: course-id, student: caller} {
            enrolled-at: stacks-block-height,
            status: "active"
        })

        ;; Update course enrollment count
        (ok (map-set courses course-id
            (merge course {enrolled-count: (+ current-enrolled u1)})
        ))
    )
)

;; Submit oracle data (oracle role only)
(define-public (submit-oracle-data
    (data-id uint)
    (data-type (string-ascii 50))
    (value uint)
    (metadata (string-utf8 200))
)
    (let
        (
            (caller tx-sender)
            (stakeholder-info (unwrap! (map-get? stakeholders caller) err-not-stakeholder))
        )
        (asserts! (is-eq (get role stakeholder-info) role-oracle) err-unauthorized)
        (asserts! (get active stakeholder-info) err-unauthorized)
        (ok (map-set oracle-data data-id {
            oracle: caller,
            data-type: data-type,
            value: value,
            metadata: metadata,
            submitted-at: stacks-block-height
        }))
    )
)

;; Update voting period (admin only)
(define-public (set-voting-period (new-period uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (var-set voting-period new-period))
    )
)

;; Update minimum quorum (admin only)
(define-public (set-min-quorum (new-quorum uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (<= new-quorum u100) err-invalid-status)
        (ok (var-set min-quorum new-quorum))
    )
)

;; read only functions
;;

;; Get stakeholder information
(define-read-only (get-stakeholder (stakeholder principal))
    (ok (map-get? stakeholders stakeholder))
)

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
    (ok (map-get? proposals proposal-id))
)

;; Get vote details
(define-read-only (get-vote (proposal-id uint) (voter principal))
    (ok (map-get? votes {proposal-id: proposal-id, voter: voter}))
)

;; Get course details
(define-read-only (get-course (course-id uint))
    (ok (map-get? courses course-id))
)

;; Get oracle data
(define-read-only (get-oracle-data (data-id uint))
    (ok (map-get? oracle-data data-id))
)

;; Get enrollment status
(define-read-only (get-enrollment (course-id uint) (student principal))
    (ok (map-get? enrollments {course-id: course-id, student: student}))
)

;; Get current proposal nonce
(define-read-only (get-proposal-count)
    (ok (var-get proposal-nonce))
)

;; Get current course nonce
(define-read-only (get-course-count)
    (ok (var-get course-nonce))
)

;; Get voting period
(define-read-only (get-voting-period)
    (ok (var-get voting-period))
)

;; Get minimum quorum
(define-read-only (get-min-quorum)
    (ok (var-get min-quorum))
)

;; Check if voting is active for a proposal
(define-read-only (is-voting-active (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal (ok (and
            (is-eq (get status proposal) status-voting)
            (<= stacks-block-height (get voting-ends-at proposal))
        ))
        (ok false)
    )
)

;; Get proposal vote summary
(define-read-only (get-vote-summary (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal (ok {
            votes-for: (get votes-for proposal),
            votes-against: (get votes-against proposal),
            total-voters: (get total-voters proposal),
            status: (get status proposal)
        })
        err-not-found
    )
)

;; private functions
;;
