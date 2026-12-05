# Phase 5: Transactions, Concurrency, Triggers & Security (CO3)

## 1. ACID Properties in Challan Lifecycle
- **Atomicity:** Recording a violation, issuing a challan, and settling a payment execute inside explicit transactions (`START TRANSACTION` / `COMMIT` / `ROLLBACK`). If any step fails, zero partial records remain.
- **Consistency:** `CHECK` constraints (`fine_amount > 0`, `expiry_date > issue_date`), `UNIQUE` keys, and triggers (`trg_prevent_double_payment`) preserve business invariants.
- **Isolation:** Concurrent payment updates use `READ COMMITTED` + pessimistic row-level locking (`SELECT ... FOR UPDATE` in MySQL, `BEGIN IMMEDIATE` in SQLite).
- **Durability:** Committed payments and `AUDIT_LOG` entries persist across crashes via InnoDB/SQLite WAL.

---

## 2. Mandatory Advanced DBMS Challenge (`sql/mysql/06_transactions_and_concurrency.sql`)
- **Scenario 1 (`ROLLBACK`):** Inserts `VIOLATION` -> `CHALLAN` -> simulates payment gateway failure -> executes `ROLLBACK`. Both the violation and challan are completely undone.
- **Scenario 2 (`SAVEPOINT`):** Inserts `VIOLATION` -> `CHALLAN` -> creates `SAVEPOINT sp_challan_issued` -> failed `PAYMENT` -> `ROLLBACK TO SAVEPOINT sp_challan_issued` -> `COMMIT`. The valid challan remains `UNPAID` while the failed payment attempt is discarded.
- **Scenario 3 (Two-Session Concurrency):** Session A locks `challan_id = 39` with `SELECT ... FOR UPDATE`, inserts `SUCCESS` payment, and commits. Session B blocks on `FOR UPDATE`, then reads the committed `PAID` status and aborts—preventing lost updates and double charging.

---

## 3. Stored Procedures, Functions, Cursors & Triggers (`sql/mysql/05_procedures_functions_triggers.sql`)
- **Functions:** `fn_calculate_total_due(challan_id)`, `fn_get_owner_unpaid_balance(owner_id)`
- **Procedures:** `sp_issue_violation_and_challan` (applies 25% repeat-offender surcharge if >=3 prior violations in 6 months), `sp_process_challan_payment` (row-locked settlement), `sp_apply_overdue_late_fees` (uses a **CURSOR** to mark past-due challans `OVERDUE` and add Rs. 500 late fee).
- **Triggers:**
  1. `trg_prevent_double_payment` (`BEFORE INSERT ON PAYMENT`)
  2. `trg_after_payment_success` (`AFTER INSERT ON PAYMENT`)
  3. `trg_challan_status_audit` (`AFTER UPDATE ON CHALLAN`)

---

## 4. Security: RBAC & SQL Injection Prevention (`sql/mysql/07_rbac_and_security.sql`)
- **RBAC (Least Privilege):** 5 database roles (`role_traffic_officer`, `role_payment_admin`, `role_appeal_officer`, `role_vehicle_owner`, `role_system_admin`) with granular `GRANT`s on tables, columns, views, and procedures.
- **SQL Injection Prevention:** Demonstrated both in MySQL (`PREPARE` / `EXECUTE ... USING @input`) and in Python (`conn.execute(sql, (reg_no,))`). Passing `' OR '1'='1` safely returns `0` rows instead of dumping all vehicle records.
