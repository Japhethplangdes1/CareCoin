;; title: Care Management Contract
;; version: 1.0.0
;; summary: Manages family care responsibilities and task coordination
;; description: Handles family registration, care task creation, assignment, and completion tracking

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_OWNER_ONLY (err u200))
(define-constant ERR_NOT_FAMILY_MEMBER (err u201))
(define-constant ERR_TASK_NOT_FOUND (err u202))
(define-constant ERR_TASK_ALREADY_ASSIGNED (err u203))
(define-constant ERR_TASK_NOT_ASSIGNED_TO_YOU (err u204))
(define-constant ERR_TASK_ALREADY_COMPLETED (err u205))
(define-constant ERR_INVALID_TASK_DATA (err u206))
(define-constant ERR_FAMILY_NOT_FOUND (err u207))
(define-constant ERR_ALREADY_FAMILY_MEMBER (err u208))
(define-constant ERR_INSUFFICIENT_REPUTATION (err u209))
(define-constant ERR_EMERGENCY_REQUEST_FAILED (err u210))

;; Task status constants
(define-constant TASK_STATUS_OPEN u1)
(define-constant TASK_STATUS_ASSIGNED u2)
(define-constant TASK_STATUS_IN_PROGRESS u3)
(define-constant TASK_STATUS_COMPLETED u4)
(define-constant TASK_STATUS_VERIFIED u5)

;; Task type constants
(define-constant TASK_TYPE_DAILY_CHECKUP u1)
(define-constant TASK_TYPE_MEDICAL_APPOINTMENT u2)
(define-constant TASK_TYPE_GROCERY_SHOPPING u3)
(define-constant TASK_TYPE_HOUSEHOLD_MAINTENANCE u4)
(define-constant TASK_TYPE_EMERGENCY_RESPONSE u5)
(define-constant TASK_TYPE_COMPANIONSHIP u6)
(define-constant TASK_TYPE_TRANSPORTATION u7)

;; Data variables
(define-data-var next-family-id uint u1)
(define-data-var next-task-id uint u1)
(define-data-var next-member-id uint u1)
(define-data-var emergency-response-enabled bool true)

;; Family structure
(define-map families uint {
    name: (string-ascii 100),
    description: (string-ascii 200),
    admin: principal,
    member-count: uint,
    active-tasks: uint,
    total-care-credits-earned: uint,
    created-at: uint
})

;; Family members
(define-map family-members principal {
    member-id: uint,
    family-id: uint,
    name: (string-ascii 100),
    role: (string-ascii 50),
    contact-info: (string-ascii 200),
    reputation-score: uint,
    tasks-completed: uint,
    tasks-assigned: uint,
    emergency-contact: bool,
    joined-at: uint
})

;; Care tasks
(define-map care-tasks uint {
    family-id: uint,
    title: (string-ascii 100),
    description: (string-ascii 300),
    task-type: uint,
    reward-amount: uint,
    assigned-to: (optional principal),
    created-by: principal,
    status: uint,
    priority-level: uint,
    due-date: uint,
    completion-date: (optional uint),
    verification-required: bool,
    created-at: uint
})

;; Task assignments tracking
(define-map task-assignments { task-id: uint, member: principal } {
    assigned-at: uint,
    started-at: (optional uint),
    completed-at: (optional uint),
    notes: (string-ascii 500)
})

;; Family membership lookup
(define-map member-families principal uint)

;; Emergency requests
(define-map emergency-requests uint {
    family-id: uint,
    requested-by: principal,
    request-type: (string-ascii 100),
    urgency-level: uint,
    description: (string-ascii 300),
    reward-multiplier: uint,
    status: uint,
    created-at: uint
})

;; Public functions

;; Family management functions

;; Create a new family
(define-public (create-family (name (string-ascii 100)) (description (string-ascii 200)))
    (let ((family-id (var-get next-family-id)))
        (map-set families family-id {
            name: name,
            description: description,
            admin: tx-sender,
            member-count: u1,
            active-tasks: u0,
            total-care-credits-earned: u0,
            created-at: burn-block-height
        })
        ;; Add creator as first family member
        (map-set family-members tx-sender {
            member-id: (var-get next-member-id),
            family-id: family-id,
            name: "Family Admin",
            role: "Administrator",
            contact-info: "Primary contact",
            reputation-score: u100,
            tasks-completed: u0,
            tasks-assigned: u0,
            emergency-contact: true,
            joined-at: burn-block-height
        })
        (map-set member-families tx-sender family-id)
        (var-set next-family-id (+ family-id u1))
        (var-set next-member-id (+ (var-get next-member-id) u1))
        (print {action: "family-created", family-id: family-id, admin: tx-sender, name: name})
        (ok family-id)
    )
)

;; Register a new family member
(define-public (register-family-member 
    (family-id uint) 
    (member-name (string-ascii 100)) 
    (role (string-ascii 50)) 
    (contact-info (string-ascii 200))
    (emergency-contact bool))
    (let ((family-data (unwrap! (map-get? families family-id) ERR_FAMILY_NOT_FOUND))
          (existing-member (map-get? family-members tx-sender)))
        ;; Check if already a family member
        (asserts! (is-none existing-member) ERR_ALREADY_FAMILY_MEMBER)
        
        ;; Add new member
        (map-set family-members tx-sender {
            member-id: (var-get next-member-id),
            family-id: family-id,
            name: member-name,
            role: role,
            contact-info: contact-info,
            reputation-score: u50, ;; Starting reputation
            tasks-completed: u0,
            tasks-assigned: u0,
            emergency-contact: emergency-contact,
            joined-at: burn-block-height
        })
        (map-set member-families tx-sender family-id)
        
        ;; Update family member count
        (map-set families family-id (merge family-data {
            member-count: (+ (get member-count family-data) u1)
        }))
        
        (var-set next-member-id (+ (var-get next-member-id) u1))
        (print {action: "member-registered", family-id: family-id, member: tx-sender, name: member-name})
        (ok (var-get next-member-id))
    )
)

;; Care task management functions

;; Create a new care task
(define-public (create-care-task
    (title (string-ascii 100))
    (description (string-ascii 300))
    (task-type uint)
    (reward-amount uint)
    (priority-level uint)
    (due-date uint)
    (verification-required bool))
    (let ((member-data (unwrap! (map-get? family-members tx-sender) ERR_NOT_FAMILY_MEMBER))
          (task-id (var-get next-task-id))
          (family-id (get family-id member-data)))
        
        ;; Validate task data
        (asserts! (and (> (len title) u0) (> reward-amount u0)) ERR_INVALID_TASK_DATA)
        
        ;; Create task
        (map-set care-tasks task-id {
            family-id: family-id,
            title: title,
            description: description,
            task-type: task-type,
            reward-amount: reward-amount,
            assigned-to: none,
            created-by: tx-sender,
            status: TASK_STATUS_OPEN,
            priority-level: priority-level,
            due-date: due-date,
            completion-date: none,
            verification-required: verification-required,
            created-at: burn-block-height
        })
        
        ;; Update family active tasks count
        (let ((family-data (unwrap! (map-get? families family-id) ERR_FAMILY_NOT_FOUND)))
            (map-set families family-id (merge family-data {
                active-tasks: (+ (get active-tasks family-data) u1)
            }))
        )
        
        (var-set next-task-id (+ task-id u1))
        (print {action: "task-created", task-id: task-id, family-id: family-id, title: title, reward: reward-amount})
        (ok task-id)
    )
)

;; Assign task to family member
(define-public (assign-task (task-id uint) (assignee principal))
    (let ((task-data (unwrap! (map-get? care-tasks task-id) ERR_TASK_NOT_FOUND))
          (assignee-data (unwrap! (map-get? family-members assignee) ERR_NOT_FAMILY_MEMBER))
          (member-data (unwrap! (map-get? family-members tx-sender) ERR_NOT_FAMILY_MEMBER)))
        
        ;; Check if task is open and in same family
        (asserts! (is-eq (get status task-data) TASK_STATUS_OPEN) ERR_TASK_ALREADY_ASSIGNED)
        (asserts! (is-eq (get family-id task-data) (get family-id assignee-data)) ERR_NOT_FAMILY_MEMBER)
        
        ;; Update task status and assignment
        (map-set care-tasks task-id (merge task-data {
            assigned-to: (some assignee),
            status: TASK_STATUS_ASSIGNED
        }))
        
        ;; Record assignment
        (map-set task-assignments { task-id: task-id, member: assignee } {
            assigned-at: burn-block-height,
            started-at: none,
            completed-at: none,
            notes: ""
        })
        
        ;; Update member's assigned tasks count
        (map-set family-members assignee (merge assignee-data {
            tasks-assigned: (+ (get tasks-assigned assignee-data) u1)
        }))
        
        (print {action: "task-assigned", task-id: task-id, assignee: assignee})
        (ok true)
    )
)

;; Accept a task assignment (self-assignment for open tasks)
(define-public (accept-task (task-id uint))
    (let ((task-data (unwrap! (map-get? care-tasks task-id) ERR_TASK_NOT_FOUND))
          (member-data (unwrap! (map-get? family-members tx-sender) ERR_NOT_FAMILY_MEMBER)))
        
        ;; Check if task is open and in same family
        (asserts! (is-eq (get status task-data) TASK_STATUS_OPEN) ERR_TASK_ALREADY_ASSIGNED)
        (asserts! (is-eq (get family-id task-data) (get family-id member-data)) ERR_NOT_FAMILY_MEMBER)
        
        ;; Update task status and assignment
        (map-set care-tasks task-id (merge task-data {
            assigned-to: (some tx-sender),
            status: TASK_STATUS_ASSIGNED
        }))
        
        ;; Record assignment
        (map-set task-assignments { task-id: task-id, member: tx-sender } {
            assigned-at: burn-block-height,
            started-at: none,
            completed-at: none,
            notes: ""
        })
        
        ;; Update member's assigned tasks count
        (map-set family-members tx-sender (merge member-data {
            tasks-assigned: (+ (get tasks-assigned member-data) u1)
        }))
        
        (print {action: "task-accepted", task-id: task-id, assignee: tx-sender})
        (ok true)
    )
)

;; Start working on an assigned task
(define-public (start-task (task-id uint))
    (let ((task-data (unwrap! (map-get? care-tasks task-id) ERR_TASK_NOT_FOUND))
          (assignment-key { task-id: task-id, member: tx-sender })
          (assignment-data (unwrap! (map-get? task-assignments assignment-key) ERR_TASK_NOT_ASSIGNED_TO_YOU)))
        
        ;; Check if task is assigned to caller
        (asserts! (is-eq (unwrap! (get assigned-to task-data) ERR_TASK_NOT_ASSIGNED_TO_YOU) tx-sender) ERR_TASK_NOT_ASSIGNED_TO_YOU)
        (asserts! (is-eq (get status task-data) TASK_STATUS_ASSIGNED) ERR_TASK_ALREADY_COMPLETED)
        
        ;; Update task status
        (map-set care-tasks task-id (merge task-data {
            status: TASK_STATUS_IN_PROGRESS
        }))
        
        ;; Update assignment record
        (map-set task-assignments assignment-key (merge assignment-data {
            started-at: (some burn-block-height)
        }))
        
        (print {action: "task-started", task-id: task-id, worker: tx-sender})
        (ok true)
    )
)

;; Complete a care task and claim rewards
(define-public (complete-task (task-id uint) (completion-notes (string-ascii 500)))
    (let ((task-data (unwrap! (map-get? care-tasks task-id) ERR_TASK_NOT_FOUND))
          (assignment-key { task-id: task-id, member: tx-sender })
          (assignment-data (unwrap! (map-get? task-assignments assignment-key) ERR_TASK_NOT_ASSIGNED_TO_YOU))
          (member-data (unwrap! (map-get? family-members tx-sender) ERR_NOT_FAMILY_MEMBER))
          (family-data (unwrap! (map-get? families (get family-id task-data)) ERR_FAMILY_NOT_FOUND)))
        
        ;; Check if task is assigned to caller and in progress
        (asserts! (is-eq (unwrap! (get assigned-to task-data) ERR_TASK_NOT_ASSIGNED_TO_YOU) tx-sender) ERR_TASK_NOT_ASSIGNED_TO_YOU)
        (asserts! (is-eq (get status task-data) TASK_STATUS_IN_PROGRESS) ERR_TASK_ALREADY_COMPLETED)
        
        ;; Update task status
        (map-set care-tasks task-id (merge task-data {
            status: TASK_STATUS_COMPLETED,
            completion-date: (some burn-block-height)
        }))
        
        ;; Update assignment record
        (map-set task-assignments assignment-key (merge assignment-data {
            completed-at: (some burn-block-height),
            notes: completion-notes
        }))
        
        ;; Update member stats
        (map-set family-members tx-sender (merge member-data {
            tasks-completed: (+ (get tasks-completed member-data) u1),
            reputation-score: (+ (get reputation-score member-data) u10)
        }))
        
        ;; Update family stats
        (map-set families (get family-id task-data) (merge family-data {
            active-tasks: (- (get active-tasks family-data) u1),
            total-care-credits-earned: (+ (get total-care-credits-earned family-data) (get reward-amount task-data))
        }))
        
        ;; Note: Care tokens should be minted by calling the care-coin contract separately
        (print {action: "task-completed", task-id: task-id, worker: tx-sender, reward: (get reward-amount task-data)})
        (ok true)
    )
)

;; Emergency care request
(define-public (request-emergency-care
    (request-type (string-ascii 100))
    (urgency-level uint)
    (description (string-ascii 300))
    (reward-multiplier uint))
    (let ((member-data (unwrap! (map-get? family-members tx-sender) ERR_NOT_FAMILY_MEMBER))
          (family-id (get family-id member-data))
          (emergency-id (var-get next-task-id)))
        
        ;; Check if emergency response is enabled
        (asserts! (var-get emergency-response-enabled) ERR_EMERGENCY_REQUEST_FAILED)
        
        ;; Create emergency task with higher priority and multiplied rewards
        (map-set care-tasks emergency-id {
            family-id: family-id,
            title: "EMERGENCY: Care Needed",
            description: description,
            task-type: TASK_TYPE_EMERGENCY_RESPONSE,
            reward-amount: (* u100 reward-multiplier), ;; Base 100 tokens * multiplier
            assigned-to: none,
            created-by: tx-sender,
            status: TASK_STATUS_OPEN,
            priority-level: u10, ;; Highest priority
            due-date: (+ burn-block-height u6), ;; 6 blocks (~1 hour)
            completion-date: none,
            verification-required: true,
            created-at: burn-block-height
        })
        
        ;; Record emergency request
        (map-set emergency-requests emergency-id {
            family-id: family-id,
            requested-by: tx-sender,
            request-type: request-type,
            urgency-level: urgency-level,
            description: description,
            reward-multiplier: reward-multiplier,
            status: TASK_STATUS_OPEN,
            created-at: burn-block-height
        })
        
        (var-set next-task-id (+ emergency-id u1))
        (print {action: "emergency-request", emergency-id: emergency-id, requester: tx-sender, urgency: urgency-level})
        (ok emergency-id)
    )
)

;; Read-only functions

;; Get family information
(define-read-only (get-family (family-id uint))
    (map-get? families family-id)
)

;; Get family member information
(define-read-only (get-family-member (member principal))
    (map-get? family-members member)
)

;; Get care task information
(define-read-only (get-care-task (task-id uint))
    (map-get? care-tasks task-id)
)

;; Get task assignment details
(define-read-only (get-task-assignment (task-id uint) (member principal))
    (map-get? task-assignments { task-id: task-id, member: member })
)

;; Check if user is family member
(define-read-only (is-family-member (user principal))
    (is-some (map-get? family-members user))
)

;; Get family ID for a member
(define-read-only (get-member-family-id (member principal))
    (map-get? member-families member)
)

;; Get emergency request details
(define-read-only (get-emergency-request (emergency-id uint))
    (map-get? emergency-requests emergency-id)
)

;; Get contract statistics
(define-read-only (get-contract-stats)
    {
        total-families: (- (var-get next-family-id) u1),
        total-members: (- (var-get next-member-id) u1),
        total-tasks: (- (var-get next-task-id) u1),
        emergency-response-enabled: (var-get emergency-response-enabled)
    }
)

;; Administrative functions (owner only)

;; Toggle emergency response system
(define-public (toggle-emergency-response)
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_OWNER_ONLY)
        (var-set emergency-response-enabled (not (var-get emergency-response-enabled)))
        (print {action: "emergency-response-toggled", enabled: (var-get emergency-response-enabled)})
        (ok (var-get emergency-response-enabled))
    )
)

;; Remove family member (admin function)
(define-public (remove-family-member (member-to-remove principal))
    (let ((member-data (unwrap! (map-get? family-members member-to-remove) ERR_NOT_FAMILY_MEMBER))
          (family-id (get family-id member-data))
          (family-data (unwrap! (map-get? families family-id) ERR_FAMILY_NOT_FOUND))
          (caller-data (unwrap! (map-get? family-members tx-sender) ERR_NOT_FAMILY_MEMBER)))
        
        ;; Check if caller is family admin or contract owner
        (asserts! (or (is-eq tx-sender (get admin family-data)) 
                      (is-eq tx-sender CONTRACT_OWNER)) ERR_OWNER_ONLY)
        (asserts! (is-eq (get family-id caller-data) family-id) ERR_NOT_FAMILY_MEMBER)
        
        ;; Remove member
        (map-delete family-members member-to-remove)
        (map-delete member-families member-to-remove)
        
        ;; Update family member count
        (map-set families family-id (merge family-data {
            member-count: (- (get member-count family-data) u1)
        }))
        
        (print {action: "member-removed", family-id: family-id, removed-member: member-to-remove})
        (ok true)
    )
)
