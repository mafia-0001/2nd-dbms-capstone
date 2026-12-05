-- ============================================================================
-- PROJECT 2: Traffic Violation & Smart Challan Management System
-- File: sql/mysql/05_procedures_functions_triggers.sql
-- Covers: 2+ Functions, 3+ Procedures (including Cursor), 3+ Triggers
-- ============================================================================

USE traffic_challan_db;

DELIMITER //

-- ============================================================================
-- 1. STORED FUNCTIONS
-- ============================================================================

-- Function 1: Calculate total payable amount (fine + late fee) for a challan
DROP FUNCTION IF EXISTS fn_calculate_total_due //
CREATE FUNCTION fn_calculate_total_due(p_challan_id INT)
RETURNS DECIMAL(10,2)
DETERMINISTIC
READS SQL DATA
BEGIN
    DECLARE v_total DECIMAL(10,2) DEFAULT 0.00;
    SELECT (fine_amount + late_fee)
      INTO v_total
      FROM CHALLAN
     WHERE challan_id = p_challan_id;
    RETURN COALESCE(v_total, 0.00);
END //

-- Function 2: Get total unpaid/overdue balance for a vehicle owner
DROP FUNCTION IF EXISTS fn_get_owner_unpaid_balance //
CREATE FUNCTION fn_get_owner_unpaid_balance(p_owner_id INT)
RETURNS DECIMAL(10,2)
READS SQL DATA
BEGIN
    DECLARE v_balance DECIMAL(10,2) DEFAULT 0.00;
    SELECT COALESCE(SUM(c.fine_amount + c.late_fee), 0.00)
      INTO v_balance
      FROM CHALLAN c
      INNER JOIN VIOLATION vl ON c.violation_id = vl.violation_id
      INNER JOIN VEHICLE v    ON vl.vehicle_id = v.vehicle_id
     WHERE v.owner_id = p_owner_id
       AND c.status IN ('UNPAID', 'OVERDUE');
    RETURN v_balance;
END //

-- ============================================================================
-- 2. TRIGGERS
-- ============================================================================

-- Trigger 1: Prevent duplicate SUCCESS payment on already PAID or WAIVED challan
DROP TRIGGER IF EXISTS trg_prevent_double_payment //
CREATE TRIGGER trg_prevent_double_payment
BEFORE INSERT ON PAYMENT
FOR EACH ROW
BEGIN
    DECLARE v_status VARCHAR(20);
    SELECT status INTO v_status
      FROM CHALLAN
     WHERE challan_id = NEW.challan_id;

    IF NEW.payment_status = 'SUCCESS' AND v_status IN ('PAID', 'WAIVED') THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Business Rule Violation: Challan is already PAID or WAIVED.';
    END IF;
END //

-- Trigger 2: Automatically mark CHALLAN as PAID when a valid SUCCESS payment is inserted
DROP TRIGGER IF EXISTS trg_after_payment_success //
CREATE TRIGGER trg_after_payment_success
AFTER INSERT ON PAYMENT
FOR EACH ROW
BEGIN
    DECLARE v_due DECIMAL(10,2);
    IF NEW.payment_status = 'SUCCESS' THEN
        SELECT (fine_amount + late_fee) INTO v_due
          FROM CHALLAN
         WHERE challan_id = NEW.challan_id;

        IF NEW.amount_paid >= v_due THEN
            UPDATE CHALLAN
               SET status = 'PAID'
             WHERE challan_id = NEW.challan_id;
        END IF;
    END IF;
END //

-- Trigger 3: Automatic Audit Logging whenever CHALLAN status changes
DROP TRIGGER IF EXISTS trg_challan_status_audit //
CREATE TRIGGER trg_challan_status_audit
AFTER UPDATE ON CHALLAN
FOR EACH ROW
BEGIN
    IF OLD.status <> NEW.status THEN
        INSERT INTO AUDIT_LOG (table_name, record_id, action_type, old_status, new_status, changed_by)
        VALUES ('CHALLAN', NEW.challan_id, 'STATUS_UPDATE', OLD.status, NEW.status, CURRENT_USER());
    END IF;
END //

-- ============================================================================
-- 3. STORED PROCEDURES (Including CURSOR demonstration)
-- ============================================================================

-- Procedure 1: Issue a Violation + Evidence + Challan atomically
DROP PROCEDURE IF EXISTS sp_issue_violation_and_challan //
CREATE PROCEDURE sp_issue_violation_and_challan(
    IN  p_vehicle_id        INT,
    IN  p_driver_id         INT,
    IN  p_officer_id        INT,
    IN  p_location_id       INT,
    IN  p_violation_type_id INT,
    IN  p_recorded_speed    SMALLINT,
    IN  p_evidence_type     VARCHAR(20),
    IN  p_file_url          VARCHAR(255),
    IN  p_camera_code       VARCHAR(40),
    OUT p_challan_number    VARCHAR(30)
)
BEGIN
    DECLARE v_violation_id INT;
    DECLARE v_base_penalty DECIMAL(10,2);
    DECLARE v_prior_count  INT DEFAULT 0;
    DECLARE v_final_fine   DECIMAL(10,2);

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    SELECT base_penalty INTO v_base_penalty
      FROM VIOLATION_TYPE
     WHERE violation_type_id = p_violation_type_id;

    -- Repeat-offender check: 25% surcharge if vehicle has >3 prior violations in 6 months
    SELECT COUNT(*) INTO v_prior_count
      FROM VIOLATION
     WHERE vehicle_id = p_vehicle_id
       AND violation_timestamp >= DATE_SUB(NOW(), INTERVAL 6 MONTH);

    SET v_final_fine = IF(v_prior_count >= 3, ROUND(v_base_penalty * 1.25, 2), v_base_penalty);

    INSERT INTO VIOLATION (vehicle_id, driver_id, officer_id, location_id, violation_type_id, violation_timestamp, recorded_speed_kmph, description)
    VALUES (p_vehicle_id, p_driver_id, p_officer_id, p_location_id, p_violation_type_id, NOW(), p_recorded_speed, 'Issued via sp_issue_violation_and_challan');

    SET v_violation_id = LAST_INSERT_ID();

    INSERT INTO EVIDENCE (violation_id, evidence_type, file_url, camera_code, captured_at)
    VALUES (v_violation_id, p_evidence_type, p_file_url, p_camera_code, NOW());

    SET p_challan_number = CONCAT('CH-2026-', LPAD(v_violation_id, 5, '0'));

    INSERT INTO CHALLAN (violation_id, challan_number, issue_date, due_date, fine_amount, late_fee, status)
    VALUES (v_violation_id, p_challan_number, CURDATE(), DATE_ADD(CURDATE(), INTERVAL 30 DAY), v_final_fine, 0.00, 'UNPAID');

    COMMIT;
END //

-- Procedure 2: Process Challan Payment with Row-Level Locking (FOR UPDATE)
DROP PROCEDURE IF EXISTS sp_process_challan_payment //
CREATE PROCEDURE sp_process_challan_payment(
    IN p_challan_id      INT,
    IN p_transaction_ref VARCHAR(50),
    IN p_amount_paid     DECIMAL(10,2),
    IN p_payment_mode    VARCHAR(20)
)
BEGIN
    DECLARE v_status VARCHAR(20);
    DECLARE v_total_due DECIMAL(10,2);

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    -- Acquire exclusive row lock to prevent concurrent double-payment
    SELECT status, (fine_amount + late_fee)
      INTO v_status, v_total_due
      FROM CHALLAN
     WHERE challan_id = p_challan_id
       FOR UPDATE;

    IF v_status IN ('PAID', 'WAIVED') THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Payment rejected: Challan is already settled or waived.';
    END IF;

    IF p_amount_paid < v_total_due THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Payment rejected: Partial payment is not permitted.';
    END IF;

    INSERT INTO PAYMENT (challan_id, transaction_ref, payment_date, amount_paid, payment_mode, payment_status)
    VALUES (p_challan_id, p_transaction_ref, NOW(), p_amount_paid, p_payment_mode, 'SUCCESS');

    -- trg_after_payment_success updates CHALLAN.status to 'PAID' and trg_challan_status_audit logs it
    COMMIT;
END //

-- Procedure 3: Cursor-based batch job to apply late fees to past-due UNPAID challans
DROP PROCEDURE IF EXISTS sp_apply_overdue_late_fees //
CREATE PROCEDURE sp_apply_overdue_late_fees(OUT p_updated_count INT)
BEGIN
    DECLARE v_done INT DEFAULT 0;
    DECLARE v_cid  INT;

    DECLARE cur_overdue CURSOR FOR
        SELECT challan_id
          FROM CHALLAN
         WHERE status = 'UNPAID'
           AND due_date < CURDATE();

    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = 1;

    SET p_updated_count = 0;

    START TRANSACTION;
    OPEN cur_overdue;

    read_loop: LOOP
        FETCH cur_overdue INTO v_cid;
        IF v_done = 1 THEN
            LEAVE read_loop;
        END IF;

        UPDATE CHALLAN
           SET status = 'OVERDUE',
               late_fee = late_fee + 500.00
         WHERE challan_id = v_cid;

        SET p_updated_count = p_updated_count + 1;
    END LOOP;

    CLOSE cur_overdue;
    COMMIT;
END //

DELIMITER ;
