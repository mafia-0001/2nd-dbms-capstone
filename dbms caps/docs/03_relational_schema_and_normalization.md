# Phase 3: Relational Schema, Functional Dependencies & Normalization

## 1. Relational Schema (13 Normalized Tables)

1. **OWNER** (`owner_id` PK, `full_name`, `phone` UK, `email` UK, `address`, `city`, `state`, `created_at`)
2. **VEHICLE** (`vehicle_id` PK, `owner_id` FK → OWNER, `registration_no` UK, `chassis_no` UK, `vehicle_type`, `make_model`, `manufacture_year`, `registration_state`)
3. **DRIVER** (`driver_id` PK, `full_name`, `phone` UK, `dob`, `address`)
4. **LICENSE** (`license_id` PK, `driver_id` FK → DRIVER UK, `license_number` UK, `license_class`, `issue_date`, `expiry_date`, `status`)
5. **OFFICER** (`officer_id` PK, `badge_number` UK, `full_name`, `rank_title`, `station_zone`, `phone`)
6. **LOCATION** (`location_id` PK, `junction_name`, `road_name`, `city`, `zone`, `latitude`, `longitude`, `speed_limit_kmph`)
7. **VIOLATION_TYPE** (`violation_type_id` PK, `code` UK, `title`, `category`, `base_penalty`, `demerit_points`)
8. **VIOLATION** (`violation_id` PK, `vehicle_id` FK → VEHICLE, `driver_id` FK → DRIVER, `officer_id` FK → OFFICER, `location_id` FK → LOCATION, `violation_type_id` FK → VIOLATION_TYPE, `violation_timestamp`, `recorded_speed_kmph`, `description`)
9. **EVIDENCE** (`evidence_id` PK, `violation_id` FK → VIOLATION, `evidence_type`, `file_url`, `camera_code`, `captured_at`, `mongo_doc_id`)
10. **CHALLAN** (`challan_id` PK, `violation_id` FK → VIOLATION UK, `challan_number` UK, `issue_date`, `due_date`, `fine_amount`, `late_fee`, `status`)
11. **PAYMENT** (`payment_id` PK, `challan_id` FK → CHALLAN, `transaction_ref` UK, `payment_date`, `amount_paid`, `payment_mode`, `payment_status`)
12. **APPEAL** (`appeal_id` PK, `challan_id` FK → CHALLAN, `reviewed_by_officer_id` FK → OFFICER, `appeal_date`, `reason`, `decision_date`, `decision_status`, `officer_remarks`)
13. **AUDIT_LOG** (`audit_id` PK, `table_name`, `record_id`, `action_type`, `old_status`, `new_status`, `changed_at`, `changed_by`)

---

## 2. Candidate Key Analysis

| Table | Candidate Keys | Chosen Primary Key | Alternate (Unique) Keys |
| :--- | :--- | :--- | :--- |
| `OWNER` | `{owner_id}`, `{phone}`, `{email}` | `owner_id` | `phone`, `email` |
| `VEHICLE` | `{vehicle_id}`, `{registration_no}`, `{chassis_no}` | `vehicle_id` | `registration_no`, `chassis_no` |
| `DRIVER` | `{driver_id}`, `{phone}` | `driver_id` | `phone` |
| `LICENSE` | `{license_id}`, `{driver_id}`, `{license_number}` | `license_id` | `driver_id`, `license_number` |
| `OFFICER` | `{officer_id}`, `{badge_number}` | `officer_id` | `badge_number` |
| `VIOLATION_TYPE` | `{violation_type_id}`, `{code}` | `violation_type_id` | `code` |
| `CHALLAN` | `{challan_id}`, `{violation_id}`, `{challan_number}` | `challan_id` | `violation_id`, `challan_number` |
| `PAYMENT` | `{payment_id}`, `{transaction_ref}` | `payment_id` | `transaction_ref` |

---

## 3. Functional Dependencies (FDs)

### A. Unnormalized / Denormalized Traffic Challan Sheet (Before Decomposition)
Consider a naive flat relation `TRAFFIC_RECORD`:
`R(violation_id, violation_timestamp, vehicle_id, registration_no, owner_id, owner_name, owner_phone, violation_type_id, violation_title, base_penalty, challan_id, challan_number, fine_amount, status, payment_id, amount_paid, payment_mode)`

Key Functional Dependencies on `R`:
- `FD1`: `violation_id -> violation_timestamp, vehicle_id, violation_type_id`
- `FD2`: `vehicle_id -> registration_no, owner_id`
- `FD3`: `registration_no -> vehicle_id, owner_id`
- `FD4`: `owner_id -> owner_name, owner_phone`
- `FD5`: `violation_type_id -> violation_title, base_penalty`
- `FD6`: `challan_id -> violation_id, challan_number, fine_amount, status`
- `FD7`: `challan_number -> challan_id`
- `FD8`: `payment_id -> challan_id, amount_paid, payment_mode`

### B. FDs in Decomposed Relations
- **VEHICLE**: `vehicle_id -> owner_id, registration_no, chassis_no, vehicle_type, make_model, manufacture_year, registration_state`; `registration_no -> vehicle_id, ...`; `chassis_no -> vehicle_id, ...`
- **OWNER**: `owner_id -> full_name, phone, email, address, city, state`; `phone -> owner_id`; `email -> owner_id`
- **LICENSE**: `license_id -> driver_id, license_number, license_class, issue_date, expiry_date, status`; `license_number -> license_id`; `driver_id -> license_id`
- **VIOLATION**: `violation_id -> vehicle_id, driver_id, officer_id, location_id, violation_type_id, violation_timestamp, recorded_speed_kmph, description`
- **VIOLATION_TYPE**: `violation_type_id -> code, title, category, base_penalty, demerit_points`; `code -> violation_type_id`
- **CHALLAN**: `challan_id -> violation_id, challan_number, issue_date, due_date, fine_amount, late_fee, status`; `violation_id -> challan_id`; `challan_number -> challan_id`
- **PAYMENT**: `payment_id -> challan_id, transaction_ref, payment_date, amount_paid, payment_mode, payment_status`; `transaction_ref -> payment_id`
- **APPEAL**: `appeal_id -> challan_id, reviewed_by_officer_id, appeal_date, reason, decision_date, decision_status, officer_remarks`

---

## 4. Normalization Proof (1NF → 2NF → 3NF → BCNF)

### Step 1: First Normal Form (1NF)
- **Rule:** All attributes must be atomic (no repeating groups or multi-valued attributes).
- **Application:** In a flat sheet, a single violation might have multiple evidence files (`photo1.jpg, video1.mp4`) or multiple payment attempts. We separate `EVIDENCE` and `PAYMENT` into dedicated child tables referencing `violation_id` and `challan_id`, ensuring every cell holds a single atomic value.

### Step 2: Second Normal Form (2NF)
- **Rule:** Must be in 1NF and have **no partial dependencies** of non-prime attributes on a proper subset of any candidate key.
- **Application:** If `VIOLATION` and `EVIDENCE` were combined with composite key `(violation_id, evidence_id)`, attributes like `vehicle_id` and `violation_timestamp` would depend only on `violation_id` (partial dependency). Separating `VIOLATION` (`PK: violation_id`) and `EVIDENCE` (`PK: evidence_id, FK: violation_id`) ensures every table has a single-attribute surrogate PK (or full key dependency), eliminating all partial dependencies.

### Step 3: Third Normal Form (3NF)
- **Rule:** Must be in 2NF and have **no transitive dependencies** (`X -> Y -> Z` where `Y` is not a superkey and `Z` is non-prime).
- **Transitive Dependencies Eliminated:**
  1. `violation_id -> vehicle_id -> owner_id -> owner_name, owner_phone`: Separated into `VIOLATION`, `VEHICLE`, and `OWNER`. Updating an owner's phone number now requires updating **one row** in `OWNER` rather than every historical violation.
  2. `violation_id -> violation_type_id -> base_penalty, title`: Separated into `VIOLATION` and `VIOLATION_TYPE`. Changing a statutory penalty slab in `VIOLATION_TYPE` does not corrupt historical challan amounts stored in `CHALLAN.fine_amount`.
  3. `violation_id -> driver_id -> license_number, expiry_date`: Separated into `DRIVER` and `LICENSE`.
  4. `challan_id -> violation_id` vs `appeal_id -> reviewed_by_officer_id -> officer_name`: Separated `OFFICER`, `CHALLAN`, and `APPEAL`.

### Step 4: Boyce-Codd Normal Form (BCNF)
- **Rule:** For every non-trivial FD `X -> Y`, `X` must be a **superkey**.
- **Verification across all 13 tables:**
  - In `OWNER`: `owner_id`, `phone`, and `email` are all candidate keys (superkeys).
  - In `VEHICLE`: `vehicle_id`, `registration_no`, and `chassis_no` are all candidate keys (superkeys).
  - In `LICENSE`: `license_id`, `driver_id`, and `license_number` are all candidate keys (superkeys).
  - In `VIOLATION_TYPE`: `violation_type_id` and `code` are both candidate keys (superkeys).
  - In `CHALLAN`: `challan_id`, `violation_id`, and `challan_number` are all candidate keys (superkeys).
  - In `PAYMENT`: `payment_id` and `transaction_ref` are both candidate keys (superkeys).
  - In `LOCATION`: `location_id` is the sole determinant (`(latitude, longitude)` is also unique).
- **Conclusion:** Every determinant in every table is a superkey, so **all 13 tables satisfy BCNF**.

---

## 5. Anomaly Elimination Summary
| Anomaly Type | Problem in Unnormalized Table | How BCNF Schema Prevents It |
| :--- | :--- | :--- |
| **Insertion Anomaly** | Cannot register a new `VIOLATION_TYPE` or `OFFICER` without a violation occurring. | `VIOLATION_TYPE` and `OFFICER` are independent master tables. |
| **Update Anomaly** | Changing an owner's address requires updating N violation rows. | `OWNER.address` is stored once in `OWNER`. |
| **Deletion Anomaly** | Deleting a cancelled violation deletes the only record of the vehicle and owner. | `VEHICLE` and `OWNER` persist independently of `VIOLATION` and `CHALLAN`. |
