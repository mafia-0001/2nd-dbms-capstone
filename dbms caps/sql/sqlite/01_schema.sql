-- ============================================================================
-- PROJECT 2: Traffic Violation & Smart Challan Management System
-- File: sql/sqlite/01_schema.sql
-- Target DBMS: SQLite 3 (Zero-setup local execution & automated test suite)
-- ============================================================================
PRAGMA foreign_keys = ON;

DROP TABLE IF EXISTS AUDIT_LOG;
DROP TABLE IF EXISTS APPEAL;
DROP TABLE IF EXISTS PAYMENT;
DROP TABLE IF EXISTS CHALLAN;
DROP TABLE IF EXISTS EVIDENCE;
DROP TABLE IF EXISTS VIOLATION;
DROP TABLE IF EXISTS VIOLATION_TYPE;
DROP TABLE IF EXISTS LOCATION;
DROP TABLE IF EXISTS OFFICER;
DROP TABLE IF EXISTS LICENSE;
DROP TABLE IF EXISTS DRIVER;
DROP TABLE IF EXISTS VEHICLE;
DROP TABLE IF EXISTS OWNER;

CREATE TABLE OWNER (
    owner_id        INTEGER PRIMARY KEY AUTOINCREMENT,
    full_name       TEXT NOT NULL,
    phone           TEXT NOT NULL UNIQUE,
    email           TEXT NOT NULL UNIQUE,
    address         TEXT NOT NULL,
    city            TEXT NOT NULL,
    state           TEXT NOT NULL,
    created_at      TEXT NOT NULL DEFAULT (datetime('now'))
);

CREATE TABLE VEHICLE (
    vehicle_id          INTEGER PRIMARY KEY AUTOINCREMENT,
    owner_id            INTEGER NOT NULL REFERENCES OWNER(owner_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    registration_no     TEXT NOT NULL UNIQUE,
    chassis_no          TEXT NOT NULL UNIQUE,
    vehicle_type        TEXT NOT NULL CHECK (vehicle_type IN ('TWO_WHEELER', 'FOUR_WHEELER', 'HEAVY_VEHICLE', 'AUTO_RICKSHAW', 'EV')),
    make_model          TEXT NOT NULL,
    manufacture_year    INTEGER NOT NULL CHECK (manufacture_year BETWEEN 1980 AND 2027),
    registration_state  TEXT NOT NULL
);

CREATE TABLE DRIVER (
    driver_id       INTEGER PRIMARY KEY AUTOINCREMENT,
    full_name       TEXT NOT NULL,
    phone           TEXT NOT NULL UNIQUE,
    dob             TEXT NOT NULL,
    address         TEXT NOT NULL
);

CREATE TABLE LICENSE (
    license_id      INTEGER PRIMARY KEY AUTOINCREMENT,
    driver_id       INTEGER NOT NULL UNIQUE REFERENCES DRIVER(driver_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    license_number  TEXT NOT NULL UNIQUE,
    license_class   TEXT NOT NULL CHECK (license_class IN ('MCWG', 'LMV', 'HMV', 'TRANS')),
    issue_date      TEXT NOT NULL,
    expiry_date     TEXT NOT NULL,
    status          TEXT NOT NULL DEFAULT 'ACTIVE' CHECK (status IN ('ACTIVE', 'SUSPENDED', 'EXPIRED', 'REVOKED')),
    CHECK (expiry_date > issue_date)
);

CREATE TABLE OFFICER (
    officer_id      INTEGER PRIMARY KEY AUTOINCREMENT,
    badge_number    TEXT NOT NULL UNIQUE,
    full_name       TEXT NOT NULL,
    rank_title      TEXT NOT NULL CHECK (rank_title IN ('CONSTABLE', 'HEAD_CONSTABLE', 'ASI', 'SI', 'INSPECTOR', 'ACP')),
    station_zone    TEXT NOT NULL,
    phone           TEXT NOT NULL UNIQUE
);

CREATE TABLE LOCATION (
    location_id       INTEGER PRIMARY KEY AUTOINCREMENT,
    junction_name     TEXT NOT NULL,
    road_name         TEXT NOT NULL,
    city              TEXT NOT NULL,
    zone              TEXT NOT NULL,
    latitude          REAL NOT NULL,
    longitude         REAL NOT NULL,
    speed_limit_kmph  INTEGER NOT NULL CHECK (speed_limit_kmph BETWEEN 20 AND 120),
    UNIQUE (latitude, longitude)
);

CREATE TABLE VIOLATION_TYPE (
    violation_type_id INTEGER PRIMARY KEY AUTOINCREMENT,
    code              TEXT NOT NULL UNIQUE,
    title             TEXT NOT NULL,
    category          TEXT NOT NULL CHECK (category IN ('MOVING_SPEED', 'DOCUMENT_SAFETY', 'PARKING_PERMIT')),
    base_penalty      REAL NOT NULL CHECK (base_penalty > 0),
    demerit_points    INTEGER NOT NULL CHECK (demerit_points BETWEEN 0 AND 12)
);

CREATE TABLE VIOLATION (
    violation_id         INTEGER PRIMARY KEY AUTOINCREMENT,
    vehicle_id           INTEGER NOT NULL REFERENCES VEHICLE(vehicle_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    driver_id            INTEGER NULL REFERENCES DRIVER(driver_id) ON UPDATE CASCADE ON DELETE SET NULL,
    officer_id           INTEGER NOT NULL REFERENCES OFFICER(officer_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    location_id          INTEGER NOT NULL REFERENCES LOCATION(location_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    violation_type_id    INTEGER NOT NULL REFERENCES VIOLATION_TYPE(violation_type_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    violation_timestamp  TEXT NOT NULL,
    recorded_speed_kmph  INTEGER NULL CHECK (recorded_speed_kmph IS NULL OR recorded_speed_kmph > 0),
    description          TEXT NULL
);

CREATE TABLE EVIDENCE (
    evidence_id     INTEGER PRIMARY KEY AUTOINCREMENT,
    violation_id    INTEGER NOT NULL REFERENCES VIOLATION(violation_id) ON UPDATE CASCADE ON DELETE CASCADE,
    evidence_type   TEXT NOT NULL CHECK (evidence_type IN ('ANPR_IMAGE', 'CCTV_VIDEO', 'BODYCAM', 'SPEED_RADAR', 'MANUAL_PHOTO')),
    file_url        TEXT NOT NULL,
    camera_code     TEXT NOT NULL,
    captured_at     TEXT NOT NULL,
    mongo_doc_id    TEXT NULL
);

CREATE TABLE CHALLAN (
    challan_id      INTEGER PRIMARY KEY AUTOINCREMENT,
    violation_id    INTEGER NOT NULL UNIQUE REFERENCES VIOLATION(violation_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    challan_number  TEXT NOT NULL UNIQUE,
    issue_date      TEXT NOT NULL,
    due_date        TEXT NOT NULL,
    fine_amount     REAL NOT NULL CHECK (fine_amount > 0),
    late_fee        REAL NOT NULL DEFAULT 0.00 CHECK (late_fee >= 0),
    status          TEXT NOT NULL DEFAULT 'UNPAID' CHECK (status IN ('UNPAID', 'PAID', 'OVERDUE', 'APPEALED', 'WAIVED')),
    CHECK (due_date >= issue_date)
);

CREATE TABLE PAYMENT (
    payment_id      INTEGER PRIMARY KEY AUTOINCREMENT,
    challan_id      INTEGER NOT NULL REFERENCES CHALLAN(challan_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    transaction_ref TEXT NOT NULL UNIQUE,
    payment_date    TEXT NOT NULL DEFAULT (datetime('now')),
    amount_paid     REAL NOT NULL CHECK (amount_paid > 0),
    payment_mode    TEXT NOT NULL CHECK (payment_mode IN ('UPI', 'CARD', 'NETBANKING', 'CASH')),
    payment_status  TEXT NOT NULL CHECK (payment_status IN ('SUCCESS', 'FAILED', 'REFUNDED'))
);

CREATE TABLE APPEAL (
    appeal_id              INTEGER PRIMARY KEY AUTOINCREMENT,
    challan_id             INTEGER NOT NULL REFERENCES CHALLAN(challan_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    reviewed_by_officer_id INTEGER NULL REFERENCES OFFICER(officer_id) ON UPDATE CASCADE ON DELETE SET NULL,
    appeal_date            TEXT NOT NULL,
    reason                 TEXT NOT NULL,
    decision_date          TEXT NULL,
    decision_status        TEXT NOT NULL DEFAULT 'PENDING' CHECK (decision_status IN ('PENDING', 'APPROVED', 'REJECTED')),
    officer_remarks        TEXT NULL
);

CREATE TABLE AUDIT_LOG (
    audit_id        INTEGER PRIMARY KEY AUTOINCREMENT,
    table_name      TEXT NOT NULL,
    record_id       INTEGER NOT NULL,
    action_type     TEXT NOT NULL,
    old_status      TEXT NULL,
    new_status      TEXT NULL,
    changed_at      TEXT NOT NULL DEFAULT (datetime('now')),
    changed_by      TEXT NOT NULL DEFAULT 'SYSTEM'
);

CREATE INDEX idx_violation_vehicle_ts ON VIOLATION (vehicle_id, violation_timestamp);
CREATE INDEX idx_challan_status_due ON CHALLAN (status, due_date);
CREATE INDEX idx_violation_location_ts ON VIOLATION (location_id, violation_timestamp);
CREATE INDEX idx_payment_status_date ON PAYMENT (payment_status, payment_date);

CREATE VIEW vw_outstanding_challans AS
SELECT c.challan_id, c.challan_number, c.issue_date, c.due_date, c.status,
       (c.fine_amount + c.late_fee) AS total_payable,
       v.registration_no, v.vehicle_type, o.full_name AS owner_name, o.phone AS owner_phone,
       vt.title AS violation_title, l.junction_name, l.city
FROM CHALLAN c
JOIN VIOLATION vl ON c.violation_id = vl.violation_id
JOIN VEHICLE v ON vl.vehicle_id = v.vehicle_id
JOIN OWNER o ON v.owner_id = o.owner_id
JOIN VIOLATION_TYPE vt ON vl.violation_type_id = vt.violation_type_id
JOIN LOCATION l ON vl.location_id = l.location_id
WHERE c.status IN ('UNPAID', 'OVERDUE');

CREATE VIEW vw_officer_workload AS
SELECT off.officer_id, off.badge_number, off.full_name AS officer_name, off.rank_title, off.station_zone,
       COUNT(vl.violation_id) AS total_violations_logged,
       COALESCE(SUM(c.fine_amount + c.late_fee), 0.00) AS total_fines_issued,
       COALESCE(SUM(CASE WHEN c.status = 'PAID' THEN c.fine_amount + c.late_fee ELSE 0 END), 0.00) AS fines_collected
FROM OFFICER off
LEFT JOIN VIOLATION vl ON off.officer_id = vl.officer_id
LEFT JOIN CHALLAN c ON vl.violation_id = c.violation_id
GROUP BY off.officer_id, off.badge_number, off.full_name, off.rank_title, off.station_zone;
