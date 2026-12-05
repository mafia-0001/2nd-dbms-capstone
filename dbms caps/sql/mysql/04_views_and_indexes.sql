-- ============================================================================
-- PROJECT 2: Traffic Violation & Smart Challan Management System
-- File: sql/mysql/04_views_and_indexes.sql
-- Description: Views for Outstanding Challans & Officer Workload + Indexes + EXPLAIN
-- ============================================================================

USE traffic_challan_db;

-- ============================================================================
-- 1. VIEWS
-- ============================================================================

-- View 1: Outstanding Challans (UNPAID or OVERDUE) with Owner & Vehicle info
CREATE OR REPLACE VIEW vw_outstanding_challans AS
SELECT
    c.challan_id,
    c.challan_number,
    c.issue_date,
    c.due_date,
    c.status,
    (c.fine_amount + c.late_fee) AS total_payable,
    v.registration_no,
    v.vehicle_type,
    o.full_name AS owner_name,
    o.phone     AS owner_phone,
    o.email     AS owner_email,
    vt.title    AS violation_title,
    l.junction_name,
    l.city
FROM CHALLAN c
INNER JOIN VIOLATION vl      ON c.violation_id = vl.violation_id
INNER JOIN VEHICLE v         ON vl.vehicle_id = v.vehicle_id
INNER JOIN OWNER o           ON v.owner_id = o.owner_id
INNER JOIN VIOLATION_TYPE vt ON vl.violation_type_id = vt.violation_type_id
INNER JOIN LOCATION l        ON vl.location_id = l.location_id
WHERE c.status IN ('UNPAID', 'OVERDUE');

-- View 2: Officer Workload & Fine Recovery Summary
CREATE OR REPLACE VIEW vw_officer_workload AS
SELECT
    off.officer_id,
    off.badge_number,
    off.full_name        AS officer_name,
    off.rank_title,
    off.station_zone,
    COUNT(vl.violation_id) AS total_violations_logged,
    COALESCE(SUM(c.fine_amount + c.late_fee), 0.00) AS total_fines_issued,
    COALESCE(SUM(CASE WHEN c.status = 'PAID' THEN c.fine_amount + c.late_fee ELSE 0 END), 0.00) AS fines_collected,
    COUNT(DISTINCT ap.appeal_id) AS appeals_reviewed
FROM OFFICER off
LEFT JOIN VIOLATION vl ON off.officer_id = vl.officer_id
LEFT JOIN CHALLAN c    ON vl.violation_id = c.violation_id
LEFT JOIN APPEAL ap    ON off.officer_id = ap.reviewed_by_officer_id
GROUP BY off.officer_id, off.badge_number, off.full_name, off.rank_title, off.station_zone;

-- View 3: Pending Appeals Queue for Appeal Officers
CREATE OR REPLACE VIEW vw_pending_appeals AS
SELECT
    ap.appeal_id,
    ap.appeal_date,
    ap.reason,
    c.challan_number,
    c.fine_amount,
    v.registration_no,
    o.full_name AS owner_name,
    vt.title    AS violation_title,
    vl.violation_timestamp
FROM APPEAL ap
INNER JOIN CHALLAN c         ON ap.challan_id = c.challan_id
INNER JOIN VIOLATION vl      ON c.violation_id = vl.violation_id
INNER JOIN VEHICLE v         ON vl.vehicle_id = v.vehicle_id
INNER JOIN OWNER o           ON v.owner_id = o.owner_id
INNER JOIN VIOLATION_TYPE vt ON vl.violation_type_id = vt.violation_type_id
WHERE ap.decision_status = 'PENDING';

-- ============================================================================
-- 2. INDEXES & QUERY OPTIMIZATION (With EXPLAIN Verification)
-- ============================================================================

-- Index 1: Composite index for 6-month repeat-offender & vehicle history lookups
CREATE INDEX idx_violation_vehicle_ts
    ON VIOLATION (vehicle_id, violation_timestamp);

-- Index 2: Composite index for outstanding challans & due-date sorting
CREATE INDEX idx_challan_status_due
    ON CHALLAN (status, due_date);

-- Index 3: Hotspot aggregation index on location & timestamp
CREATE INDEX idx_violation_location_ts
    ON VIOLATION (location_id, violation_timestamp);

-- Index 4: Payment reconciliation index
CREATE INDEX idx_payment_status_date
    ON PAYMENT (payment_status, payment_date);

-- Query Plan Analysis using EXPLAIN
EXPLAIN
SELECT v.registration_no, COUNT(vl.violation_id) AS cnt
FROM VEHICLE v
JOIN VIOLATION vl ON v.vehicle_id = vl.vehicle_id
WHERE vl.violation_timestamp >= '2026-06-04 00:00:00'
GROUP BY v.vehicle_id, v.registration_no
HAVING cnt > 5;

EXPLAIN
SELECT challan_number, fine_amount, due_date
FROM CHALLAN
WHERE status IN ('UNPAID', 'OVERDUE')
ORDER BY due_date ASC;
