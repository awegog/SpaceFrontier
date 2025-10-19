;; SpaceFrontier Smart Contract - Satellite Mission Crowdfunding

;; Define mission phases
(define-constant PHASE-PREPARATION u1)
(define-constant PHASE-ORBITING u2)
(define-constant PHASE-TERMINATED u3)
(define-constant PHASE-LAPSED u4)

;; Error constants
(define-constant ERR_MISSION_NOT_FOUND (err u400))
(define-constant ERR_BUDGET_EXCEEDED (err u401))
(define-constant ERR_MISSION_FAILURE (err u402))
(define-constant ERR_NOT_MISSION_DIRECTOR (err u403))
(define-constant ERR_PHASES_INCOMPLETE (err u404))
(define-constant ERR_INVALID_BUDGET (err u405))
(define-constant ERR_INVALID_PHASES (err u406))
(define-constant ERR_INVALID_PLEDGE (err u407))
(define-constant ERR_INVALID_MISSION_ID (err u408))
(define-constant ERR_INVALID_PHASE (err u409))
(define-constant ERR_MISSION_LAPSED (err u410))
(define-constant ERR_INVALID_LAUNCH_WINDOW (err u411))

(define-map satellite-missions 
    uint 
    {
        mission-director: principal, 
        budget-requirement: uint, 
        pledges-secured: uint, 
        mission-phases: uint, 
        phases-cleared: uint,
        phase: uint,
        terminated: bool,
        launch-window-end: uint
    })

(define-map backer-pledges 
    {
        mission-id: uint, 
        backer: principal
    } 
    uint)

(define-data-var mission-counter uint u0)

;; Validation helper functions
(define-private (is-valid-budget (budget uint))
    (> budget u0))

(define-private (is-valid-phases (phases uint))
    (and (> phases u0) (<= phases u10)))

(define-private (is-valid-launch-window (window uint))
    (and 
        (> window u0)
        (<= window u52560)
    ))

(define-private (is-valid-mission-id (mission-id uint))
    (< mission-id (var-get mission-counter)))

(define-private (is-preparing (mission uint))
    (let ((mission-data (unwrap! (map-get? satellite-missions mission) false)))
        (is-eq (get phase mission-data) PHASE-PREPARATION)))

(define-private (is-lapsed (mission uint))
    (let ((mission-data (unwrap! (map-get? satellite-missions mission) false)))
        (and (is-eq (get phase mission-data) PHASE-PREPARATION)
             (>= block-height (get launch-window-end mission-data)))))

(define-public (initiate-mission (budget-requirement uint) (mission-phases uint) (launch-window uint))
    (begin
        (asserts! (is-valid-budget budget-requirement) ERR_INVALID_BUDGET)
        (asserts! (is-valid-phases mission-phases) ERR_INVALID_PHASES)
        (asserts! (is-valid-launch-window launch-window) ERR_INVALID_LAUNCH_WINDOW)
        (let ((id (var-get mission-counter)))
            (map-set satellite-missions id {
                mission-director: tx-sender, 
                budget-requirement: budget-requirement, 
                pledges-secured: u0, 
                mission-phases: mission-phases, 
                phases-cleared: u0,
                phase: PHASE-PREPARATION,
                terminated: false,
                launch-window-end: (+ block-height launch-window)
            })
            (var-set mission-counter (+ id u1))
            (ok id)
        )
    )
)

(define-public (pledge-to-mission (mission-id uint) (pledge uint))
    (begin
        (asserts! (is-valid-mission-id mission-id) ERR_INVALID_MISSION_ID)
        (asserts! (> pledge u0) ERR_INVALID_PLEDGE)
        (asserts! (is-preparing mission-id) ERR_INVALID_PHASE)
        (asserts! (not (is-lapsed mission-id)) ERR_MISSION_LAPSED)
        (let ((mission (unwrap! (map-get? satellite-missions mission-id) ERR_MISSION_NOT_FOUND)))
            (let ((pledges-secured (get pledges-secured mission)))
                (if (< pledges-secured (get budget-requirement mission))
                    (let ((new-pledges (+ pledges-secured pledge)))
                        (begin
                            (try! (stx-transfer? pledge tx-sender (get mission-director mission)))
                            (map-set satellite-missions mission-id (merge mission {pledges-secured: new-pledges}))
                            (map-set backer-pledges {mission-id: mission-id, backer: tx-sender} pledge)
                            (ok true)
                        ))
                    (ok false)
                )
            )
        )
    )
)

(define-public (clear-phase (mission-id uint))
    (begin
        (asserts! (is-valid-mission-id mission-id) ERR_INVALID_MISSION_ID)
        (asserts! (is-preparing mission-id) ERR_INVALID_PHASE)
        (asserts! (not (is-lapsed mission-id)) ERR_MISSION_LAPSED)
        (let ((mission (unwrap! (map-get? satellite-missions mission-id) ERR_MISSION_NOT_FOUND)))
            (asserts! (is-eq tx-sender (get mission-director mission)) ERR_NOT_MISSION_DIRECTOR)
            (let ((phases-cleared (get phases-cleared mission))
                  (mission-phases (get mission-phases mission)))
                (if (< phases-cleared mission-phases)
                    (let ((new-phases-cleared (+ phases-cleared u1)))
                        (map-set satellite-missions mission-id 
                            (merge mission {
                                phases-cleared: new-phases-cleared,
                                phase: (if (is-eq new-phases-cleared mission-phases) 
                                            PHASE-ORBITING 
                                            PHASE-PREPARATION)
                            }))
                        (ok true))
                    ERR_PHASES_INCOMPLETE
                )
            )
        )
    )
)

(define-public (disburse-mission-funds (mission-id uint))
    (begin
        (asserts! (is-valid-mission-id mission-id) ERR_INVALID_MISSION_ID)
        (asserts! (not (is-lapsed mission-id)) ERR_MISSION_LAPSED)
        (let ((mission (unwrap! (map-get? satellite-missions mission-id) ERR_MISSION_NOT_FOUND)))
            (asserts! (is-eq tx-sender (get mission-director mission)) ERR_NOT_MISSION_DIRECTOR)
            (asserts! (is-eq (get phase mission) PHASE-ORBITING) ERR_PHASES_INCOMPLETE)
            (let ((phases-cleared (get phases-cleared mission))
                  (budget-requirement (get budget-requirement mission))
                  (pledges-secured (get pledges-secured mission)))
                (if (>= pledges-secured budget-requirement)
                    (begin
                        (try! (stx-transfer? 
                            (* (/ phases-cleared (get mission-phases mission)) pledges-secured) 
                            (get mission-director mission) 
                            tx-sender))
                        (ok true))
                    (ok false)
                )
            )
        )
    )
)

(define-private (execute-backer-refund (mission-id uint))
    (let ((mission (unwrap! (map-get? satellite-missions mission-id) ERR_MISSION_NOT_FOUND)))
        (if (or (< (get phases-cleared mission) (get mission-phases mission))
                (is-lapsed mission-id))
            (let ((pledge (unwrap! (map-get? backer-pledges {mission-id: mission-id, backer: tx-sender}) ERR_MISSION_FAILURE)))
                (begin
                    (try! (stx-transfer? pledge (get mission-director mission) tx-sender))
                    (map-set satellite-missions mission-id 
                        (merge mission {
                            phase: PHASE-TERMINATED,
                            terminated: true
                        }))
                    (ok true))
            )
            (ok false)
        )
    )
)

(define-public (retrieve-pledge (mission-id uint))
    (begin
        (asserts! (is-valid-mission-id mission-id) ERR_INVALID_MISSION_ID)
        (let ((mission (unwrap! (map-get? satellite-missions mission-id) ERR_MISSION_NOT_FOUND)))
            (if (is-eq (get phase mission) PHASE-PREPARATION)
                (execute-backer-refund mission-id)
                ERR_INVALID_PHASE
            )
        )
    )
)