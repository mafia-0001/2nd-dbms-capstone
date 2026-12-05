-- ============================================================================
-- PROJECT 2: Traffic Violation & Smart Challan Management System
-- File: sql/mysql/07_rbac_and_security.sql
-- Covers: Role-Based Access Control (DCL: CREATE ROLE, GRANT, REVOKE)
--         & SQL Injection Prevention via Prepared Statements
-- ============================================================================

USE traffic_challan_db;

-- ============================================================================
-- 1. ROLE-BASED ACCESS CONTROL (RBAC - Least Privilege)
-- ============================================================================

CREATE ROLE IF NOT EXISTS 'role_traffic_officer';
CREATE ROLE IF NOT EXISTS 'role_payment_admin';
CREATE ROLE IF NOT EXISTS 'role_appeal_officer';
CREATE ROLE IF NOT EXISTS 'role_vehicle_owner';
CREATE ROLE IF NOT EXISTS 'role_system_admin';

-- 1.1 Traffic Officer: Can read master tables, log violations/evidence/challans, cannot modify payments
GRANT SELECT ON traffic_challan_db.OWNER TO 'role_traffic_officer';
GRANT SELECT ON traffic_challan_db.VEHICLE TO 'role_traffic_officer';
GRANT SELECT ON traffic_challan_db.DRIVER TO 'role_traffic_officer';
GRANT SELECT ON traffic_challan_db.LICENSE TO 'role_traffic_officer';
GRANT SELECT ON traffic_challan_db.LOCATION TO 'role_traffic_officer';
GRANT SELECT ON traffic_challan_db.VIOLATION_TYPE TO 'role_traffic_officer';
GRANT SELECT, INSERT ON traffic_challan_db.VIOLATION TO 'role_traffic_officer';
GRANT SELECT, INSERT ON traffic_challan_db.EVIDENCE TO 'role_traffic_officer';
GRANT SELECT, INSERT ON traffic_challan_db.CHALLAN TO 'role_traffic_officer';
GRANT EXECUTE ON PROCEDURE traffic_challan_db.sp_issue_violation_and_challan TO 'role_traffic_officer';

-- 1.2 Payment Admin: Can view outstanding challans and process payments; cannot delete violations
GRANT SELECT ON traffic_challan_db.vw_outstanding_challans TO 'role_payment_admin';
GRANT SELECT, UPDATE (status, late_fee) ON traffic_challan_db.CHALLAN TO 'role_payment_admin';
GRANT SELECT, INSERT ON traffic_challan_db.PAYMENT TO 'role_payment_admin';
GRANT EXECUTE ON PROCEDURE traffic_challan_db.sp_process_challan_payment TO 'role_payment_admin';

-- 1.3 Appeal Officer: Can review pending appeals and waive/uphold challans
GRANT SELECT ON traffic_challan_db.vw_pending_appeals TO 'role_appeal_officer';
GRANT SELECT, UPDATE ON traffic_challan_db.APPEAL TO 'role_appeal_officer';
GRANT SELECT, UPDATE (status) ON traffic_challan_db.CHALLAN TO 'role_appeal_officer';

-- 1.4 Vehicle Owner (Citizen): Read-only on public views + can file appeals
GRANT SELECT ON traffic_challan_db.vw_outstanding_challans TO 'role_vehicle_owner';
GRANT INSERT ON traffic_challan_db.APPEAL TO 'role_vehicle_owner';

-- 1.5 System Admin: Full database privileges
GRANT ALL PRIVILEGES ON traffic_challan_db.* TO 'role_system_admin';

-- Create sample users and assign roles
CREATE USER IF NOT EXISTS 'officer_rajesh'@'localhost' IDENTIFIED BY 'Officer#2026!';
CREATE USER IF NOT EXISTS 'pay_admin'@'localhost'      IDENTIFIED BY 'PayAdmin#2026!';
CREATE USER IF NOT EXISTS 'appeal_acp'@'localhost'     IDENTIFIED BY 'Appeal#2026!';

GRANT 'role_traffic_officer' TO 'officer_rajesh'@'localhost';
GRANT 'role_payment_admin'   TO 'pay_admin'@'localhost';
GRANT 'role_appeal_officer'  TO 'appeal_acp'@'localhost';

SET DEFAULT ROLE 'role_traffic_officer' TO 'officer_rajesh'@'localhost';
SET DEFAULT ROLE 'role_payment_admin'   TO 'pay_admin'@'localhost';
SET DEFAULT ROLE 'role_appeal_officer'  TO 'appeal_acp'@'localhost';

-- Example REVOKE (Least-privilege enforcement)
-- REVOKE INSERT ON traffic_challan_db.CHALLAN FROM 'role_vehicle_owner';

-- ============================================================================
-- 2. SQL INJECTION PREVENTION (Prepared Statements)
-- ============================================================================
-- Vulnerable pattern (NEVER DO THIS in application code):
--   "SELECT * FROM VEHICLE WHERE registration_no = '" + user_input + "'"
--   If user_input = "' OR '1'='1", all vehicles are leaked!

-- Safe pattern in SQL using PREPARE / EXECUTE:
PREPARE stmt_lookup_vehicle FROM
    'SELECT v.registration_no, o.full_name, c.challan_number, c.fine_amount, c.status
       FROM VEHICLE v
       JOIN OWNER o ON v.owner_id = o.owner_id
       LEFT JOIN VIOLATION vl ON v.vehicle_id = vl.vehicle_id
       LEFT JOIN CHALLAN c ON vl.violation_id = c.violation_id
      WHERE v.registration_no = ?';

-- Even if malicious input is passed, it is treated strictly as a literal string:
SET @malicious_input = "' OR '1'='1";
EXECUTE stmt_lookup_vehicle USING @malicious_input; -- Returns 0 rows safely!

SET @valid_input = 'HR26DK4821';
EXECUTE stmt_lookup_vehicle USING @valid_input;     -- Returns only HR26DK4821!

DEALLOCATE PREPARE stmt_lookup_vehicle;
