-- ============================================================================
-- PROJECT 2: Traffic Violation & Smart Challan Management System
-- File: analytics/star_schema_etl.sql
-- Purpose: CO4 Data Warehouse Star Schema + ETL Pipeline from Operational Tables
-- ============================================================================

CREATE DATABASE IF NOT EXISTS traffic_analytics_dw;
USE traffic_analytics_dw;

-- 1. DIMENSION TABLES
CREATE TABLE IF NOT EXISTS dim_date (
    date_key     INT PRIMARY KEY,
    full_date    DATE NOT NULL,
    day_of_week  VARCHAR(12) NOT NULL,
    month_num    TINYINT NOT NULL,
    month_name   VARCHAR(12) NOT NULL,
    quarter_num  TINYINT NOT NULL,
    year_num     SMALLINT NOT NULL
);

CREATE TABLE IF NOT EXISTS dim_location (
    location_key     INT PRIMARY KEY,
    junction_name    VARCHAR(120) NOT NULL,
    city             VARCHAR(60) NOT NULL,
    zone             VARCHAR(50) NOT NULL,
    speed_limit_kmph SMALLINT NOT NULL
);

CREATE TABLE IF NOT EXISTS dim_vehicle (
    vehicle_key        INT PRIMARY KEY,
    registration_no    VARCHAR(20) NOT NULL,
    vehicle_type       VARCHAR(30) NOT NULL,
    registration_state VARCHAR(50) NOT NULL
);

CREATE TABLE IF NOT EXISTS dim_violation_type (
    violation_type_key INT PRIMARY KEY,
    code               VARCHAR(20) NOT NULL,
    title              VARCHAR(120) NOT NULL,
    category           VARCHAR(30) NOT NULL,
    demerit_points     TINYINT NOT NULL
);

-- 2. FACT TABLE
CREATE TABLE IF NOT EXISTS fact_challan_events (
    fact_id            INT AUTO_INCREMENT PRIMARY KEY,
    challan_id         INT NOT NULL UNIQUE,
    date_key           INT NOT NULL REFERENCES dim_date(date_key),
    location_key       INT NOT NULL REFERENCES dim_location(location_key),
    vehicle_key        INT NOT NULL REFERENCES dim_vehicle(vehicle_key),
    violation_type_key INT NOT NULL REFERENCES dim_violation_type(violation_type_key),
    fine_amount        DECIMAL(10,2) NOT NULL,
    late_fee           DECIMAL(10,2) NOT NULL,
    collected_amount   DECIMAL(10,2) NOT NULL,
    is_paid            TINYINT(1) NOT NULL,
    is_appealed        TINYINT(1) NOT NULL
);

-- 3. ETL PIPELINE (Extract from traffic_challan_db -> Transform -> Load into DW)
INSERT IGNORE INTO dim_date (date_key, full_date, day_of_week, month_num, month_name, quarter_num, year_num)
SELECT DISTINCT
    CAST(DATE_FORMAT(issue_date, '%Y%m%d') AS UNSIGNED),
    issue_date,
    DAYNAME(issue_date),
    MONTH(issue_date),
    MONTHNAME(issue_date),
    QUARTER(issue_date),
    YEAR(issue_date)
FROM traffic_challan_db.CHALLAN;

INSERT IGNORE INTO dim_location (location_key, junction_name, city, zone, speed_limit_kmph)
SELECT location_id, junction_name, city, zone, speed_limit_kmph
FROM traffic_challan_db.LOCATION;

INSERT IGNORE INTO dim_vehicle (vehicle_key, registration_no, vehicle_type, registration_state)
SELECT vehicle_id, registration_no, vehicle_type, registration_state
FROM traffic_challan_db.VEHICLE;

INSERT IGNORE INTO dim_violation_type (violation_type_key, code, title, category, demerit_points)
SELECT violation_type_id, code, title, category, demerit_points
FROM traffic_challan_db.VIOLATION_TYPE;

INSERT IGNORE INTO fact_challan_events
    (challan_id, date_key, location_key, vehicle_key, violation_type_key, fine_amount, late_fee, collected_amount, is_paid, is_appealed)
SELECT
    c.challan_id,
    CAST(DATE_FORMAT(c.issue_date, '%Y%m%d') AS UNSIGNED),
    vl.location_id,
    vl.vehicle_id,
    vl.violation_type_id,
    c.fine_amount,
    c.late_fee,
    CASE WHEN c.status = 'PAID' THEN (c.fine_amount + c.late_fee) ELSE 0.00 END,
    CASE WHEN c.status = 'PAID' THEN 1 ELSE 0 END,
    CASE WHEN EXISTS (SELECT 1 FROM traffic_challan_db.APPEAL a WHERE a.challan_id = c.challan_id) THEN 1 ELSE 0 END
FROM traffic_challan_db.CHALLAN c
JOIN traffic_challan_db.VIOLATION vl ON c.violation_id = vl.violation_id;

-- 4. OLAP Roll-up Query: Revenue & Collection Rate by City and Month
SELECT
    dl.city,
    dd.year_num,
    dd.month_name,
    COUNT(f.fact_id) AS total_challans,
    SUM(f.fine_amount + f.late_fee) AS total_billed,
    SUM(f.collected_amount) AS total_collected,
    ROUND(100.0 * SUM(f.is_paid) / COUNT(f.fact_id), 1) AS collection_rate_pct
FROM fact_challan_events f
JOIN dim_date dd ON f.date_key = dd.date_key
JOIN dim_location dl ON f.location_key = dl.location_key
GROUP BY dl.city, dd.year_num, dd.month_num, dd.month_name
ORDER BY dd.year_num, dd.month_num, total_billed DESC;
