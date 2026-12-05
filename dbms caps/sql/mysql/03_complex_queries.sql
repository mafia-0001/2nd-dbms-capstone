-- ============================================================================
-- PROJECT 2: Traffic Violation & Smart Challan Management System
-- File: sql/mysql/03_complex_queries.sql
-- Covers: All 7 Required Project 2 Queries + Joins, Subqueries, Set Ops, CTEs, Window Functions
-- ============================================================================

USE traffic_challan_db;

-- ----------------------------------------------------------------------------
-- Q1. Find vehicles with > 5 violations in the last 6 months
--     (Uses INNER JOIN, Date filtering, GROUP BY, HAVING)
-- ----------------------------------------------------------------------------
SELECT
    v.vehicle_id,
    v.registration_no,
    v.make_model,
    o.full_name AS owner_name,
    o.phone     AS owner_phone,
    COUNT(vl.violation_id) AS violations_last_6m
FROM VEHICLE v
INNER JOIN OWNER o      ON v.owner_id = o.owner_id
INNER JOIN VIOLATION vl ON v.vehicle_id = vl.vehicle_id
WHERE vl.violation_timestamp >= DATE_SUB('2026-12-04 23:59:59', INTERVAL 6 MONTH)
GROUP BY v.vehicle_id, v.registration_no, v.make_model, o.full_name, o.phone
HAVING COUNT(vl.violation_id) > 5
ORDER BY violations_last_6m DESC;

-- ----------------------------------------------------------------------------
-- Q2. Find unpaid fines above a threshold (e.g., total due >= Rs. 2000)
--     (Uses Multi-table JOIN, Calculated expression, Filtering & Sorting)
-- ----------------------------------------------------------------------------
SELECT
    c.challan_number,
    c.issue_date,
    c.due_date,
    c.status,
    v.registration_no,
    o.full_name AS owner_name,
    o.phone     AS owner_phone,
    vt.title    AS violation_title,
    c.fine_amount,
    c.late_fee,
    (c.fine_amount + c.late_fee) AS total_due
FROM CHALLAN c
INNER JOIN VIOLATION vl      ON c.violation_id = vl.violation_id
INNER JOIN VEHICLE v         ON vl.vehicle_id = v.vehicle_id
INNER JOIN OWNER o           ON v.owner_id = o.owner_id
INNER JOIN VIOLATION_TYPE vt ON vl.violation_type_id = vt.violation_type_id
WHERE c.status IN ('UNPAID', 'OVERDUE')
  AND (c.fine_amount + c.late_fee) >= 2000.00
ORDER BY total_due DESC, c.due_date ASC;

-- ----------------------------------------------------------------------------
-- Q3. Rank violation hotspots by month
--     (Uses CTE + Window Function DENSE_RANK() OVER PARTITION BY)
-- ----------------------------------------------------------------------------
WITH MonthlyLocationCounts AS (
    SELECT
        DATE_FORMAT(vl.violation_timestamp, '%Y-%m') AS violation_month,
        l.location_id,
        l.junction_name,
        l.city,
        l.zone,
        COUNT(vl.violation_id) AS total_violations
    FROM VIOLATION vl
    INNER JOIN LOCATION l ON vl.location_id = l.location_id
    GROUP BY DATE_FORMAT(vl.violation_timestamp, '%Y-%m'), l.location_id, l.junction_name, l.city, l.zone
)
SELECT
    violation_month,
    junction_name,
    city,
    zone,
    total_violations,
    DENSE_RANK() OVER (
        PARTITION BY violation_month
        ORDER BY total_violations DESC
    ) AS hotspot_rank
FROM MonthlyLocationCounts
ORDER BY violation_month DESC, hotspot_rank ASC;

-- ----------------------------------------------------------------------------
-- Q4. Find repeat offenders using CORRELATED SUBQUERIES
--     (Finds owners whose total violations exceed the average violations per owner,
--      and drivers with >= 3 violations)
-- ----------------------------------------------------------------------------
SELECT
    o.owner_id,
    o.full_name,
    o.phone,
    o.city,
    (
        SELECT COUNT(*)
        FROM VIOLATION vl
        INNER JOIN VEHICLE v ON vl.vehicle_id = v.vehicle_id
        WHERE v.owner_id = o.owner_id
    ) AS total_violations,
    (
        SELECT COALESCE(SUM(c.fine_amount + c.late_fee), 0)
        FROM CHALLAN c
        INNER JOIN VIOLATION vl ON c.violation_id = vl.violation_id
        INNER JOIN VEHICLE v    ON vl.vehicle_id = v.vehicle_id
        WHERE v.owner_id = o.owner_id
          AND c.status IN ('UNPAID', 'OVERDUE')
    ) AS unpaid_balance
FROM OWNER o
WHERE (
    SELECT COUNT(*)
    FROM VIOLATION vl
    INNER JOIN VEHICLE v ON vl.vehicle_id = v.vehicle_id
    WHERE v.owner_id = o.owner_id
) > (
    SELECT AVG(owner_viol_count)
    FROM (
        SELECT COUNT(vl2.violation_id) AS owner_viol_count
        FROM OWNER o2
        LEFT JOIN VEHICLE v2   ON o2.owner_id = v2.owner_id
        LEFT JOIN VIOLATION vl2 ON v2.vehicle_id = vl2.vehicle_id
        GROUP BY o2.owner_id
    ) AS avg_sub
)
ORDER BY total_violations DESC;

-- ----------------------------------------------------------------------------
-- Q5. Calculate monthly collection using WINDOW & AGGREGATE queries
--     (Shows monthly revenue, transaction count, and cumulative running total)
-- ----------------------------------------------------------------------------
WITH MonthlyRevenue AS (
    SELECT
        DATE_FORMAT(p.payment_date, '%Y-%m') AS payment_month,
        COUNT(p.payment_id)                  AS successful_payments,
        SUM(p.amount_paid)                   AS monthly_collection
    FROM PAYMENT p
    WHERE p.payment_status = 'SUCCESS'
    GROUP BY DATE_FORMAT(p.payment_date, '%Y-%m')
)
SELECT
    payment_month,
    successful_payments,
    monthly_collection,
    SUM(monthly_collection) OVER (ORDER BY payment_month) AS cumulative_collection,
    ROUND(AVG(monthly_collection) OVER (), 2)             AS overall_monthly_avg
FROM MonthlyRevenue
ORDER BY payment_month;

-- ----------------------------------------------------------------------------
-- Q6. Compare appealed vs non-appealed violations using SET OPERATIONS
--     (Uses UNION ALL to label and compare fine metrics; EXCEPT/NOT IN equivalent)
-- ----------------------------------------------------------------------------
SELECT
    'APPEALED' AS appeal_category,
    c.challan_id,
    c.challan_number,
    vt.title   AS violation_title,
    c.fine_amount,
    c.status   AS current_challan_status
FROM CHALLAN c
INNER JOIN VIOLATION vl      ON c.violation_id = vl.violation_id
INNER JOIN VIOLATION_TYPE vt ON vl.violation_type_id = vt.violation_type_id
WHERE c.challan_id IN (SELECT challan_id FROM APPEAL)

UNION ALL

SELECT
    'NON_APPEALED' AS appeal_category,
    c.challan_id,
    c.challan_number,
    vt.title   AS violation_title,
    c.fine_amount,
    c.status   AS current_challan_status
FROM CHALLAN c
INNER JOIN VIOLATION vl      ON c.violation_id = vl.violation_id
INNER JOIN VIOLATION_TYPE vt ON vl.violation_type_id = vt.violation_type_id
WHERE c.challan_id NOT IN (SELECT challan_id FROM APPEAL)
ORDER BY appeal_category, fine_amount DESC;

-- ----------------------------------------------------------------------------
-- Q7. Additional Analytical Queries: SELF JOIN (Vehicles owned by same owner
--     with violations) & LEFT OUTER JOIN (Officers with zero appeals reviewed)
-- ----------------------------------------------------------------------------
-- Self-join: Pairs of vehicles belonging to the same owner
SELECT
    o.full_name       AS owner_name,
    v1.registration_no AS vehicle_1,
    v2.registration_no AS vehicle_2
FROM VEHICLE v1
INNER JOIN VEHICLE v2 ON v1.owner_id = v2.owner_id AND v1.vehicle_id < v2.vehicle_id
INNER JOIN OWNER o    ON v1.owner_id = o.owner_id;

-- Left Join: All officers and count of violations recorded + appeals reviewed
SELECT
    off.badge_number,
    off.full_name,
    off.rank_title,
    COUNT(DISTINCT vl.violation_id) AS violations_recorded,
    COUNT(DISTINCT ap.appeal_id)    AS appeals_reviewed
FROM OFFICER off
LEFT JOIN VIOLATION vl ON off.officer_id = vl.officer_id
LEFT JOIN APPEAL ap    ON off.officer_id = ap.reviewed_by_officer_id
GROUP BY off.officer_id, off.badge_number, off.full_name, off.rank_title
ORDER BY violations_recorded DESC;
