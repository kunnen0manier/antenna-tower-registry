;; title: antenna_tower_registry
;; version: 1.0.0
;; summary: Smart contract for Antenna Tower Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-INVALID-INPUT u400)
(define-constant ERR-ALREADY-EXISTS u409)
(define-constant ERR-INSUFFICIENT-FUNDS u402)

(define-data-var tower-counter uint u0)
(define-data-var contract-owner principal tx-sender)

(define-map towers
  { tower-id: uint }
  {
    owner: principal,
    location: (string-ascii 100),
    height: uint,
    frequency: uint,
    status: (string-ascii 20),
    created-at: uint,
    last-updated: uint
  }
)

(define-map tower-registrations
  { owner: principal, tower-id: uint }
  { registered: bool }
)

(define-map maintenance-logs
  { tower-id: uint, log-id: uint }
  {
    maintenance-date: uint,
    description: (string-ascii 200),
    technician: principal
  }
)

(define-read-only (get-tower (tower-id uint))
  (map-get? towers { tower-id: tower-id })
)

(define-read-only (get-tower-count)
  (ok (var-get tower-counter))
)

(define-read-only (is-tower-registered (owner principal) (tower-id uint))
  (match (map-get? tower-registrations { owner: owner, tower-id: tower-id })
    registration (ok (get registered registration))
    (ok false)
  )
)

(define-public (register-tower (location (string-ascii 100)) (height uint) (frequency uint))
  (let ((tower-id (+ (var-get tower-counter) u1)))
    (if (> height u0)
      (begin
        (map-set towers
          { tower-id: tower-id }
          {
            owner: tx-sender,
            location: location,
            height: height,
            frequency: frequency,
            status: "active",
            created-at: burn-block-height,
            last-updated: burn-block-height
          }
        )
        (map-set tower-registrations
          { owner: tx-sender, tower-id: tower-id }
          { registered: true }
        )
        (var-set tower-counter tower-id)
        (ok tower-id)
      )
      (err ERR-INVALID-INPUT)
    )
  )
)

(define-public (update-tower-status (tower-id uint) (new-status (string-ascii 20)))
  (match (map-get? towers { tower-id: tower-id })
    tower
      (if (is-eq (get owner tower) tx-sender)
        (begin
          (map-set towers
            { tower-id: tower-id }
            (merge tower { status: new-status, last-updated: burn-block-height })
          )
          (ok true)
        )
        (err ERR-UNAUTHORIZED)
      )
    (err ERR-NOT-FOUND)
  )
)

(define-public (log-maintenance (tower-id uint) (description (string-ascii 200)))
  (match (map-get? towers { tower-id: tower-id })
    tower
      (if (is-eq (get owner tower) tx-sender)
        (begin
          (map-set maintenance-logs
            { tower-id: tower-id, log-id: u1 }
            {
              maintenance-date: burn-block-height,
              description: description,
              technician: tx-sender
            }
          )
          (ok true)
        )
        (err ERR-UNAUTHORIZED)
      )
    (err ERR-NOT-FOUND)
  )
)

(define-public (decommission-tower (tower-id uint))
  (match (map-get? towers { tower-id: tower-id })
    tower
      (if (is-eq (get owner tower) tx-sender)
        (begin
          (map-set towers
            { tower-id: tower-id }
            (merge tower { status: "decommissioned", last-updated: burn-block-height })
          )
          (ok true)
        )
        (err ERR-UNAUTHORIZED)
      )
    (err ERR-NOT-FOUND)
  )
)
