# Phase 7: Testing & Verification Matrix

Automated test suite implemented in `tests/test_dbms_suite.py` (using Python `unittest` + `sqlite3`).

| Test ID | Category | Test Case Description | Expected Outcome |
| :--- | :--- | :--- | :--- |
| `test_01` | Volume | Verify 13 tables exist and total seed records >= 200 (actual: 396). | **PASS** |
| `test_02` | Negative / Integrity | Insert duplicate `registration_no` (`HR26DK4821`) and negative `base_penalty` (`-500`). | **PASS** (`IntegrityError` raised) |
| `test_03` | Referential Integrity | Insert `VIOLATION` referencing non-existent `vehicle_id = 99999`. | **PASS** (`IntegrityError` raised) |
| `test_04` | Trigger | Insert `SUCCESS` payment for already `PAID` `challan_id = 1`. | **PASS** (Blocked by `trg_prevent_double_payment`) |
| `test_05` | ACID Transaction | Execute `Violation -> Challan -> Payment` with simulated payment failure. | **PASS** (Full `ROLLBACK`; 0 orphan rows) |
| `test_06` | Concurrency | Spawn 2 threads attempting to pay `UNPAID` `challan_id = 6` simultaneously. | **PASS** (Exactly 1 `PAID`, 1 blocked; `AUDIT_LOG` updated) |
| `test_07` | Security | Pass `' OR '1'='1` to vehicle lookup; test `vehicle_owner` calling `process_payment`. | **PASS** (0 rows leaked; `PermissionError` raised) |
| `test_08` | Complex SQL | Verify >5 violations in 6 months returns >= 3 vehicles; `UNION ALL` totals 70 challans. | **PASS** |

## How to Run Tests Locally
```bash
python3 tests/test_dbms_suite.py
python3 app/challan_cli.py --demo
```
