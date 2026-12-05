-- ============================================================================
-- PROJECT 2: Traffic Violation & Smart Challan Management System
-- File: sql/mysql/06_transactions_and_concurrency.sql
-- Covers: Mandatory Challenge (Violation -> Challan -> Payment),
--         COMMIT, ROLLBACK, SAVEPOINT, and Two-Session Concurrency Demo
-- ============================================================================

USE traffic_challan_db;

-- ============================================================================
-- SCENARIO 1: Mandatory Challenge — Full ROLLBACK on Payment Failure
-- Flow: Record Violation -> Generate Challan -> Attempt Payment -> Fail -> ROLLBACK
-- ============================================================================
START TRANSACTION;

INSERT INTO VIOLATION (vehicle_id, driver_id, officer_id, location_id, violation_type_id, violation_timestamp, recorded_speed_kmph, description)
VALUES (3, 3, 1, 1, 1, NOW(), 92, 'Over-speeding at IFFCO Chowk');

SET @new_viol_id = LAST_INSERT_ID();

INSERT INTO CHALLAN (violation_id, challan_number, issue_date, due_date, fine_amount, late_fee, status)
VALUES (@new_viol_id, 'CH-2026-99001', CURDATE(), DATE_ADD(CURDATE(), INTERVAL 30 DAY), 2000.00, 0.00, 'UNPAID');

SET @new_challan_id = LAST_INSERT_ID();

-- Simulate payment gateway failure (e.g., invalid/negative amount or gateway timeout)
-- Application detects failure and issues ROLLBACK:
ROLLBACK;

-- Verification: Neither the violation nor CH-2026-99001 exists!
SELECT * FROM CHALLAN WHERE challan_number = 'CH-2026-99001';

-- ============================================================================
-- SCENARIO 2: SAVEPOINT Demonstration — Keep Challan, Rollback Failed Payment
-- ============================================================================
START TRANSACTION;

INSERT INTO VIOLATION (vehicle_id, driver_id, officer_id, location_id, violation_type_id, violation_timestamp, recorded_speed_kmph, description)
VALUES (4, 4, 2, 3, 2, NOW(), 58, 'Red-light jump at Cyber Hub');

SET @v_id = LAST_INSERT_ID();

INSERT INTO CHALLAN (violation_id, challan_number, issue_date, due_date, fine_amount, late_fee, status)
VALUES (@v_id, 'CH-2026-99002', CURDATE(), DATE_ADD(CURDATE(), INTERVAL 30 DAY), 1000.00, 0.00, 'UNPAID');

SET @c_id = LAST_INSERT_ID();

SAVEPOINT sp_challan_issued;

-- Attempt payment with insufficient amount (or gateway error)
INSERT INTO PAYMENT (challan_id, transaction_ref, amount_paid, payment_mode, payment_status)
VALUES (@c_id, 'TXN-ERR-99002', 500.00, 'UPI', 'FAILED');

-- Roll back ONLY the failed payment attempt, preserving the valid Violation & Challan
ROLLBACK TO SAVEPOINT sp_challan_issued;

COMMIT;

-- Verification: CH-2026-99002 is committed as UNPAID; TXN-ERR-99002 was rolled back.
SELECT * FROM CHALLAN WHERE challan_number = 'CH-2026-99002';

-- ============================================================================
-- SCENARIO 3: Two-Session Concurrency Test (Preventing Double Payment / Lost Update)
-- Instructions: Run Session A and Session B in two separate MySQL client windows.
-- ============================================================================

-- ---------------- SESSION A (Terminal 1) ----------------
/*
SET SESSION TRANSACTION ISOLATION LEVEL READ COMMITTED;
START TRANSACTION;

-- Step 1: Lock target UNPAID challan row exclusively
SELECT challan_id, challan_number, fine_amount, status
FROM CHALLAN
WHERE challan_id = 39
FOR UPDATE;

-- (Pause here for 5 seconds while Session B runs Step 2!)
-- Step 3: Session A inserts payment & commits
INSERT INTO PAYMENT (challan_id, transaction_ref, amount_paid, payment_mode, payment_status)
VALUES (39, 'TXN-CONC-A-01', 2000.00, 'UPI', 'SUCCESS');

UPDATE CHALLAN SET status = 'PAID' WHERE challan_id = 39;
COMMIT;
*/

-- ---------------- SESSION B (Terminal 2) ----------------
/*
SET SESSION TRANSACTION ISOLATION LEVEL READ COMMITTED;
START TRANSACTION;

-- Step 2: Session B tries to lock the same challan_id = 39.
-- InnoDB BLOCKS Session B until Session A commits!
SELECT challan_id, challan_number, fine_amount, status
FROM CHALLAN
WHERE challan_id = 39
FOR UPDATE;

-- Step 4: Once Session A commits, Session B reads status = 'PAID' (not stale 'UNPAID'!).
-- Application/Trigger rejects Session B's duplicate payment and rolls back:
ROLLBACK;
*/
