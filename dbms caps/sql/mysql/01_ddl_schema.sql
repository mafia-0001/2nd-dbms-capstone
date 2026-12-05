-- ============================================================================
-- PROJECT 2: Traffic Violation & Smart Challan Management System
-- File: sql/mysql/01_ddl_schema.sql
-- Target DBMS: MySQL 8.0+
-- Description: 13 Normalized (BCNF) Tables with PK, FK, UNIQUE, CHECK, NOT NULL
-- ============================================================================

DROP DATABASE IF EXISTS traffic_challan_db;
CREATE DATABASE traffic_challan_db
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_unicode_ci;
USE traffic_challan_db;

-- 1. OWNER
CREATE TABLE OWNER (
    owner_id        INT AUTO_INCREMENT PRIMARY KEY,
    full_name       VARCHAR(100) NOT NULL,
    phone           VARCHAR(15)  NOT NULL UNIQUE,
    email           VARCHAR(120) NOT NULL UNIQUE,
    address         VARCHAR(255) NOT NULL,
    city            VARCHAR(60)  NOT NULL,
    state           VARCHAR(60)  NOT NULL,
    created_at      TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;

-- 2. VEHICLE
CREATE TABLE VEHICLE (
    vehicle_id          INT AUTO_INCREMENT PRIMARY KEY,
    owner_id            INT          NOT NULL,
    registration_no     VARCHAR(20)  NOT NULL UNIQUE,
    chassis_no          VARCHAR(30)  NOT NULL UNIQUE,
    vehicle_type        ENUM('TWO_WHEELER', 'FOUR_WHEELER', 'HEAVY_VEHICLE', 'AUTO_RICKSHAW', 'EV') NOT NULL,
    make_model          VARCHAR(80)  NOT NULL,
    manufacture_year    SMALLINT     NOT NULL CHECK (manufacture_year BETWEEN 1980 AND 2027),
    registration_state  VARCHAR(50)  NOT NULL,
    CONSTRAINT fk_vehicle_owner
        FOREIGN KEY (owner_id) REFERENCES OWNER(owner_id)
        ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- 3. DRIVER
CREATE TABLE DRIVER (
    driver_id       INT AUTO_INCREMENT PRIMARY KEY,
    full_name       VARCHAR(100) NOT NULL,
    phone           VARCHAR(15)  NOT NULL UNIQUE,
    dob             DATE         NOT NULL,
    address         VARCHAR(255) NOT NULL
) ENGINE=InnoDB;

-- 4. LICENSE
CREATE TABLE LICENSE (
    license_id      INT AUTO_INCREMENT PRIMARY KEY,
    driver_id       INT         NOT NULL UNIQUE,
    license_number  VARCHAR(30) NOT NULL UNIQUE,
    license_class   ENUM('MCWG', 'LMV', 'HMV', 'TRANS') NOT NULL,
    issue_date      DATE        NOT NULL,
    expiry_date     DATE        NOT NULL,
    status          ENUM('ACTIVE', 'SUSPENDED', 'EXPIRED', 'REVOKED') NOT NULL DEFAULT 'ACTIVE',
    CONSTRAINT chk_license_dates CHECK (expiry_date > issue_date),
    CONSTRAINT fk_license_driver
        FOREIGN KEY (driver_id) REFERENCES DRIVER(driver_id)
        ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- 5. OFFICER
CREATE TABLE OFFICER (
    officer_id      INT AUTO_INCREMENT PRIMARY KEY,
    badge_number    VARCHAR(20)  NOT NULL UNIQUE,
    full_name       VARCHAR(100) NOT NULL,
    rank_title      ENUM('CONSTABLE', 'HEAD_CONSTABLE', 'ASI', 'SI', 'INSPECTOR', 'ACP') NOT NULL,
    station_zone    VARCHAR(60)  NOT NULL,
    phone           VARCHAR(15)  NOT NULL UNIQUE
) ENGINE=InnoDB;

-- 6. LOCATION
CREATE TABLE LOCATION (
    location_id       INT AUTO_INCREMENT PRIMARY KEY,
    junction_name     VARCHAR(120) NOT NULL,
    road_name         VARCHAR(120) NOT NULL,
    city              VARCHAR(60)  NOT NULL,
    zone              VARCHAR(50)  NOT NULL,
    latitude          DECIMAL(9,6) NOT NULL,
    longitude         DECIMAL(9,6) NOT NULL,
    speed_limit_kmph  SMALLINT     NOT NULL CHECK (speed_limit_kmph BETWEEN 20 AND 120),
    CONSTRAINT uq_location_coords UNIQUE (latitude, longitude)
) ENGINE=InnoDB;

-- 7. VIOLATION_TYPE
CREATE TABLE VIOLATION_TYPE (
    violation_type_id INT AUTO_INCREMENT PRIMARY KEY,
    code              VARCHAR(20)   NOT NULL UNIQUE,
    title             VARCHAR(120)  NOT NULL,
    category          ENUM('MOVING_SPEED', 'DOCUMENT_SAFETY', 'PARKING_PERMIT') NOT NULL,
    base_penalty      DECIMAL(10,2) NOT NULL CHECK (base_penalty > 0),
    demerit_points    TINYINT       NOT NULL CHECK (demerit_points BETWEEN 0 AND 12)
) ENGINE=InnoDB;

-- 8. VIOLATION
CREATE TABLE VIOLATION (
    violation_id         INT AUTO_INCREMENT PRIMARY KEY,
    vehicle_id           INT          NOT NULL,
    driver_id            INT          NULL, -- Nullable for ANPR camera captures without driver stop
    officer_id           INT          NOT NULL,
    location_id          INT          NOT NULL,
    violation_type_id    INT          NOT NULL,
    violation_timestamp  DATETIME     NOT NULL,
    recorded_speed_kmph  SMALLINT     NULL CHECK (recorded_speed_kmph IS NULL OR recorded_speed_kmph > 0),
    description          VARCHAR(255) NULL,
    CONSTRAINT fk_violation_vehicle
        FOREIGN KEY (vehicle_id) REFERENCES VEHICLE(vehicle_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_violation_driver
        FOREIGN KEY (driver_id) REFERENCES DRIVER(driver_id)
        ON UPDATE CASCADE ON DELETE SET NULL,
    CONSTRAINT fk_violation_officer
        FOREIGN KEY (officer_id) REFERENCES OFFICER(officer_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_violation_location
        FOREIGN KEY (location_id) REFERENCES LOCATION(location_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_violation_type
        FOREIGN KEY (violation_type_id) REFERENCES VIOLATION_TYPE(violation_type_id)
        ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- 9. EVIDENCE
CREATE TABLE EVIDENCE (
    evidence_id     INT AUTO_INCREMENT PRIMARY KEY,
    violation_id    INT          NOT NULL,
    evidence_type   ENUM('ANPR_IMAGE', 'CCTV_VIDEO', 'BODYCAM', 'SPEED_RADAR', 'MANUAL_PHOTO') NOT NULL,
    file_url        VARCHAR(255) NOT NULL,
    camera_code     VARCHAR(40)  NOT NULL,
    captured_at     DATETIME     NOT NULL,
    mongo_doc_id    VARCHAR(40)  NULL, -- Links to MongoDB evidence_metadata._id
    CONSTRAINT fk_evidence_violation
        FOREIGN KEY (violation_id) REFERENCES VIOLATION(violation_id)
        ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB;

-- 10. CHALLAN
CREATE TABLE CHALLAN (
    challan_id      INT AUTO_INCREMENT PRIMARY KEY,
    violation_id    INT           NOT NULL UNIQUE,
    challan_number  VARCHAR(30)   NOT NULL UNIQUE,
    issue_date      DATE          NOT NULL,
    due_date        DATE          NOT NULL,
    fine_amount     DECIMAL(10,2) NOT NULL CHECK (fine_amount > 0),
    late_fee        DECIMAL(10,2) NOT NULL DEFAULT 0.00 CHECK (late_fee >= 0),
    status          ENUM('UNPAID', 'PAID', 'OVERDUE', 'APPEALED', 'WAIVED') NOT NULL DEFAULT 'UNPAID',
    CONSTRAINT chk_challan_dates CHECK (due_date >= issue_date),
    CONSTRAINT fk_challan_violation
        FOREIGN KEY (violation_id) REFERENCES VIOLATION(violation_id)
        ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- 11. PAYMENT
CREATE TABLE PAYMENT (
    payment_id      INT AUTO_INCREMENT PRIMARY KEY,
    challan_id      INT           NOT NULL,
    transaction_ref VARCHAR(50)   NOT NULL UNIQUE,
    payment_date    DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
    amount_paid     DECIMAL(10,2) NOT NULL CHECK (amount_paid > 0),
    payment_mode    ENUM('UPI', 'CARD', 'NETBANKING', 'CASH') NOT NULL,
    payment_status  ENUM('SUCCESS', 'FAILED', 'REFUNDED') NOT NULL,
    CONSTRAINT fk_payment_challan
        FOREIGN KEY (challan_id) REFERENCES CHALLAN(challan_id)
        ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- 12. APPEAL
CREATE TABLE APPEAL (
    appeal_id              INT AUTO_INCREMENT PRIMARY KEY,
    challan_id             INT          NOT NULL,
    reviewed_by_officer_id INT          NULL,
    appeal_date            DATE         NOT NULL,
    reason                 TEXT         NOT NULL,
    decision_date          DATE         NULL,
    decision_status        ENUM('PENDING', 'APPROVED', 'REJECTED') NOT NULL DEFAULT 'PENDING',
    officer_remarks        VARCHAR(255) NULL,
    CONSTRAINT fk_appeal_challan
        FOREIGN KEY (challan_id) REFERENCES CHALLAN(challan_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_appeal_officer
        FOREIGN KEY (reviewed_by_officer_id) REFERENCES OFFICER(officer_id)
        ON UPDATE CASCADE ON DELETE SET NULL
) ENGINE=InnoDB;

-- 13. AUDIT_LOG (Populated automatically by Triggers)
CREATE TABLE AUDIT_LOG (
    audit_id        INT AUTO_INCREMENT PRIMARY KEY,
    table_name      VARCHAR(50) NOT NULL,
    record_id       INT         NOT NULL,
    action_type     VARCHAR(30) NOT NULL,
    old_status      VARCHAR(30) NULL,
    new_status      VARCHAR(30) NULL,
    changed_at      TIMESTAMP   NOT NULL DEFAULT CURRENT_TIMESTAMP,
    changed_by      VARCHAR(80) NOT NULL DEFAULT 'SYSTEM'
) ENGINE=InnoDB;
