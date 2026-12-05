-- ============================================================================
-- PROJECT 2: Traffic Violation & Smart Challan Management System
-- File: sql/sqlite/02_triggers.sql
-- Description: SQLite Triggers (loaded after historical seed data)
-- ============================================================================

CREATE TRIGGER trg_prevent_double_payment
BEFORE INSERT ON PAYMENT
FOR EACH ROW
WHEN NEW.payment_status = 'SUCCESS'
 AND (SELECT status FROM CHALLAN WHERE challan_id = NEW.challan_id) IN ('PAID', 'WAIVED')
BEGIN
    SELECT RAISE(ABORT, 'Business Rule Violation: Challan is already PAID or WAIVED.');
END;

CREATE TRIGGER trg_after_payment_success
AFTER INSERT ON PAYMENT
FOR EACH ROW
WHEN NEW.payment_status = 'SUCCESS'
 AND NEW.amount_paid >= (SELECT fine_amount + late_fee FROM CHALLAN WHERE challan_id = NEW.challan_id)
BEGIN
    UPDATE CHALLAN SET status = 'PAID' WHERE challan_id = NEW.challan_id;
END;

CREATE TRIGGER trg_challan_status_audit
AFTER UPDATE OF status ON CHALLAN
FOR EACH ROW
WHEN OLD.status <> NEW.status
BEGIN
    INSERT INTO AUDIT_LOG (table_name, record_id, action_type, old_status, new_status, changed_by)
    VALUES ('CHALLAN', NEW.challan_id, 'STATUS_UPDATE', OLD.status, NEW.status, 'SQLITE_TRIGGER');
END;
