# Phase 2: Conceptual Design (ER / EER Model)

## 1. Entity-Relationship (ER) Overview
The conceptual schema models 12 core domain entities (plus `AUDIT_LOG` for trigger-based compliance tracking) covering the complete traffic enforcement lifecycle.

### Entities & Key Attributes
1. **OWNER** (`owner_id` PK, `full_name`, `phone` UNIQUE, `email` UNIQUE, `address`, `city`, `state`)
2. **VEHICLE** (`vehicle_id` PK, `owner_id` FK, `registration_no` UNIQUE, `chassis_no` UNIQUE, `vehicle_type`, `make_model`, `manufacture_year`, `registration_state`)
3. **DRIVER** (`driver_id` PK, `full_name`, `phone` UNIQUE, `dob`, `address`)
4. **LICENSE** (`license_id` PK, `driver_id` FK UNIQUE, `license_number` UNIQUE, `license_class`, `issue_date`, `expiry_date`, `status`)
5. **OFFICER** (`officer_id` PK, `badge_number` UNIQUE, `full_name`, `rank_title`, `station_zone`, `phone`)
6. **LOCATION** (`location_id` PK, `junction_name`, `road_name`, `city`, `zone`, `latitude`, `longitude`, `speed_limit_kmph`)
7. **VIOLATION_TYPE** (`violation_type_id` PK, `code` UNIQUE, `title`, `category`, `base_penalty`, `demerit_points`)
8. **VIOLATION** (`violation_id` PK, `vehicle_id` FK, `driver_id` FK NULLABLE, `officer_id` FK, `location_id` FK, `violation_type_id` FK, `violation_timestamp`, `recorded_speed_kmph`, `description`)
9. **EVIDENCE** (`evidence_id` PK, `violation_id` FK, `evidence_type`, `file_url`, `camera_code`, `captured_at`, `mongo_doc_id`)
10. **CHALLAN** (`challan_id` PK, `violation_id` FK UNIQUE, `challan_number` UNIQUE, `issue_date`, `due_date`, `fine_amount`, `late_fee`, `status`)
11. **PAYMENT** (`payment_id` PK, `challan_id` FK, `transaction_ref` UNIQUE, `payment_date`, `amount_paid`, `payment_mode`, `payment_status`)
12. **APPEAL** (`appeal_id` PK, `challan_id` FK, `reviewed_by_officer_id` FK NULLABLE, `appeal_date`, `reason`, `decision_date`, `decision_status`, `officer_remarks`)
13. **AUDIT_LOG** (`audit_id` PK, `table_name`, `record_id`, `action_type`, `old_status`, `new_status`, `changed_at`, `changed_by`)

---

## 2. Complete ER Diagram (Mermaid)

```mermaid
erDiagram
    OWNER ||--o{ VEHICLE : "owns (1:N)"
    DRIVER ||--|| LICENSE : "holds (1:1)"
    VEHICLE ||--o{ VIOLATION : "involved_in (1:N)"
    DRIVER |o--o{ VIOLATION : "commits (0..1:N)"
    OFFICER ||--o{ VIOLATION : "records (1:N)"
    LOCATION ||--o{ VIOLATION : "occurs_at (1:N)"
    VIOLATION_TYPE ||--o{ VIOLATION : "classifies (1:N)"
    VIOLATION ||--o{ EVIDENCE : "supported_by (1:N)"
    VIOLATION ||--|| CHALLAN : "generates (1:1)"
    CHALLAN ||--o{ PAYMENT : "settled_by (1:N)"
    CHALLAN ||--o{ APPEAL : "contested_via (1:N)"
    OFFICER |o--o{ APPEAL : "reviews (0..1:N)"

    OWNER {
        int owner_id PK
        varchar full_name
        varchar phone UK
        varchar email UK
        varchar city
    }
    VEHICLE {
        int vehicle_id PK
        int owner_id FK
        varchar registration_no UK
        varchar chassis_no UK
        varchar vehicle_type
        varchar make_model
    }
    DRIVER {
        int driver_id PK
        varchar full_name
        varchar phone UK
        date dob
    }
    LICENSE {
        int license_id PK
        int driver_id FK
        varchar license_number UK
        date issue_date
        date expiry_date
        varchar status
    }
    OFFICER {
        int officer_id PK
        varchar badge_number UK
        varchar full_name
        varchar rank_title
        varchar station_zone
    }
    LOCATION {
        int location_id PK
        varchar junction_name
        varchar city
        varchar zone
        int speed_limit_kmph
    }
    VIOLATION_TYPE {
        int violation_type_id PK
        varchar code UK
        varchar title
        varchar category
        decimal base_penalty
        int demerit_points
    }
    VIOLATION {
        int violation_id PK
        int vehicle_id FK
        int driver_id FK
        int officer_id FK
        int location_id FK
        int violation_type_id FK
        datetime violation_timestamp
    }
    EVIDENCE {
        int evidence_id PK
        int violation_id FK
        varchar evidence_type
        varchar file_url
        varchar mongo_doc_id
    }
    CHALLAN {
        int challan_id PK
        int violation_id FK
        varchar challan_number UK
        date issue_date
        date due_date
        decimal fine_amount
        varchar status
    }
    PAYMENT {
        int payment_id PK
        int challan_id FK
        varchar transaction_ref UK
        decimal amount_paid
        varchar payment_mode
        varchar payment_status
    }
    APPEAL {
        int appeal_id PK
        int challan_id FK
        int reviewed_by_officer_id FK
        varchar decision_status
        text reason
    }
```

---

## 3. Enhanced ER (EER) Specialization & Cardinality Matrix

### EER Specialization: `VIOLATION_TYPE` & `PERSON` Hierarchy
In an EER model, `VIOLATION_TYPE` exhibits **disjoint, total specialization** based on enforcement category (`category` discriminator):
- **Superclass:** `VIOLATION_TYPE` (`violation_type_id`, `code`, `title`, `base_penalty`, `demerit_points`)
- **Subclasses (logical):**
  - `SPEED_&_MOVING_VIOLATION` (e.g., Over-speeding, Red-light jump, Wrong-side driving — uses `recorded_speed_kmph` vs `speed_limit_kmph`)
  - `DOCUMENT_&_COMPLIANCE_VIOLATION` (e.g., No Helmet, No Seatbelt, Expired Insurance/PUC, Driving Without License)
  - `PARKING_&_PERMIT_VIOLATION` (e.g., No-Parking Zone, Restricted Heavy Vehicle Entry)

*(Implementation Note: We apply the **Single-Table with Discriminator (`category`)** strategy in relational mapping to avoid excessive outer-joins on every violation query while preserving full EER semantics.)*

### Cardinality & Participation Constraints
| Relationship | Cardinality | Participation (Min, Max) | Justification |
| :--- | :---: | :--- | :--- |
| `OWNER` — `VEHICLE` | `1 : N` | Owner `(1, N)`, Vehicle `(1, 1)` | Every registered vehicle must belong to one owner; an owner can own multiple vehicles. |
| `DRIVER` — `LICENSE` | `1 : 1` | Driver `(1, 1)`, License `(1, 1)` | Each driver holds one active license record; each license belongs to exactly one driver. |
| `VEHICLE` — `VIOLATION` | `1 : N` | Vehicle `(0, N)`, Violation `(1, 1)` | A vehicle may have zero or more violations; every violation must reference a vehicle. |
| `DRIVER` — `VIOLATION` | `1 : N` | Driver `(0, N)`, Violation `(0, 1)` | **Partial participation** on Violation: ANPR cameras capture the plate (`vehicle_id`), even when the driver is not stopped at the scene (`driver_id` can be `NULL`). |
| `VIOLATION` — `EVIDENCE` | `1 : N` | Violation `(1, N)`, Evidence `(1, 1)` | Every violation has supporting evidence; each evidence item belongs to one violation. |
| `VIOLATION` — `CHALLAN` | `1 : 1` | Violation `(1, 1)`, Challan `(1, 1)` | Each violation generates exactly one challan (`violation_id` is `UNIQUE` in `CHALLAN`). |
| `CHALLAN` — `PAYMENT` | `1 : N` | Challan `(0, N)`, Payment `(1, 1)` | A challan can have 0 failed attempts and 1 successful payment (history preserved). |
| `CHALLAN` — `APPEAL` | `1 : N` | Challan `(0, N)`, Appeal `(1, 1)` | A challan may be contested; each appeal belongs to one challan. |
