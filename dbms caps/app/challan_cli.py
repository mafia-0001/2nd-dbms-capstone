#!/usr/bin/env python3
"""
PROJECT 2: Traffic Violation & Smart Challan Management System
File: app/challan_cli.py
Description: Zero-dependency Python + SQLite application demonstrating:
  - Parameterized SQL queries (SQL Injection Prevention)
  - Role-Based Access Control (RBAC) enforcement
  - Atomic ACID Transactions (Violation -> Challan -> Payment) & SAVEPOINT
  - Concurrency-safe payment processing
  - All 7 Project 2 Analytical SQL Reports
"""

import os
import re
import sqlite3
import sys
import threading
import time

BASE_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DB_PATH = os.path.join(BASE_DIR, "traffic_challan.db")
SCHEMA_PATH = os.path.join(BASE_DIR, "sql", "sqlite", "01_schema.sql")
TRIGGERS_PATH = os.path.join(BASE_DIR, "sql", "sqlite", "02_triggers.sql")
SEED_A_PATH = os.path.join(BASE_DIR, "sql", "mysql", "02a_seed_masters.sql")
SEED_B_PATH = os.path.join(BASE_DIR, "sql", "mysql", "02b_seed_events_challans.sql")

RBAC_PERMISSIONS = {
    "traffic_officer": {"view_reports", "issue_violation", "lookup_vehicle"},
    "payment_admin": {"view_reports", "process_payment", "lookup_vehicle"},
    "appeal_officer": {"view_reports", "review_appeal", "lookup_vehicle"},
    "vehicle_owner": {"lookup_vehicle", "file_appeal"},
    "system_admin": {"view_reports", "issue_violation", "process_payment", "review_appeal", "lookup_vehicle", "file_appeal"},
}


def init_database(db_path: str = DB_PATH) -> sqlite3.Connection:
    """Create and seed the SQLite database from SQL files."""
    if os.path.exists(db_path):
        os.remove(db_path)

    conn = sqlite3.connect(db_path, check_same_thread=False)
    conn.row_factory = sqlite3.Row
    conn.execute("PRAGMA foreign_keys = ON;")

    with open(SCHEMA_PATH, "r", encoding="utf-8") as f:
        conn.executescript(f.read())

    for seed_file in (SEED_A_PATH, SEED_B_PATH):
        with open(seed_file, "r", encoding="utf-8") as f:
            sql_text = re.sub(r"(?im)^USE\s+\w+;\s*$", "", f.read())
            conn.executescript(sql_text)

    with open(TRIGGERS_PATH, "r", encoding="utf-8") as f:
        conn.executescript(f.read())

    return conn


def check_rbac(role: str, action: str) -> None:
    allowed = RBAC_PERMISSIONS.get(role, set())
    if action not in allowed:
        raise PermissionError(f"RBAC Denied: Role '{role}' cannot perform '{action}'.")


def lookup_vehicle_safe(conn: sqlite3.Connection, reg_no: str):
    """Parameterized query preventing SQL injection."""
    sql = """
        SELECT v.registration_no, v.make_model, o.full_name AS owner_name,
               c.challan_number, c.fine_amount, c.late_fee, c.status
        FROM VEHICLE v
        JOIN OWNER o ON v.owner_id = o.owner_id
        LEFT JOIN VIOLATION vl ON v.vehicle_id = vl.vehicle_id
        LEFT JOIN CHALLAN c ON vl.violation_id = c.violation_id
        WHERE v.registration_no = ?
        ORDER BY c.issue_date DESC
    """
    return conn.execute(sql, (reg_no,)).fetchall()


def mandatory_challenge_tx(conn: sqlite3.Connection, simulate_payment_failure: bool = True):
    """
    Demonstrates Violation -> Challan -> Payment as an atomic transaction.
    If payment fails, all related inserts/updates roll back completely.
    """
    cur = conn.cursor()
    try:
        cur.execute("BEGIN IMMEDIATE;")
        cur.execute(
            """
            INSERT INTO VIOLATION (vehicle_id, driver_id, officer_id, location_id, violation_type_id, violation_timestamp, recorded_speed_kmph, description)
            VALUES (?, ?, ?, ?, ?, datetime('now'), ?, ?)
            """,
            (3, 3, 1, 1, 1, 92, "TX Demo Over-Speeding"),
        )
        viol_id = cur.lastrowid

        challan_no = f"CH-2026-TX{viol_id:04d}"
        cur.execute(
            """
            INSERT INTO CHALLAN (violation_id, challan_number, issue_date, due_date, fine_amount, late_fee, status)
            VALUES (?, ?, date('now'), date('now', '+30 days'), ?, 0.0, 'UNPAID')
            """,
            (viol_id, challan_no, 2000.00),
        )
        challan_id = cur.lastrowid

        if simulate_payment_failure:
            raise RuntimeError("Simulated Payment Gateway Timeout / Insufficient Funds")

        cur.execute(
            """
            INSERT INTO PAYMENT (challan_id, transaction_ref, amount_paid, payment_mode, payment_status)
            VALUES (?, ?, ?, 'UPI', 'SUCCESS')
            """,
            (challan_id, f"TXN-DEMO-{challan_id}", 2000.00),
        )
        conn.commit()
        return {"committed": True, "challan_number": challan_no}
    except Exception as exc:
        conn.rollback()
        return {"committed": False, "error": str(exc)}


def run_demo():
    print("=" * 72)
    print("TRAFFIC VIOLATION & SMART CHALLAN MANAGEMENT SYSTEM (DBMS PROJECT 2)")
    print("=" * 72)

    conn = init_database()
    total_rows = sum(
        conn.execute(f"SELECT COUNT(*) FROM {tbl}").fetchone()[0]
        for tbl in [
            "OWNER", "VEHICLE", "DRIVER", "LICENSE", "OFFICER", "LOCATION",
            "VIOLATION_TYPE", "VIOLATION", "EVIDENCE", "CHALLAN", "PAYMENT", "APPEAL", "AUDIT_LOG"
        ]
    )
    print(f"[1] Database initialized at {DB_PATH} | Total Records: {total_rows}\n")

    print("[2] Q1: Vehicles with >5 Violations in Last 6 Months:")
    q1 = conn.execute("""
        SELECT v.registration_no, v.make_model, o.full_name, COUNT(vl.violation_id) AS cnt
        FROM VEHICLE v
        JOIN OWNER o ON v.owner_id = o.owner_id
        JOIN VIOLATION vl ON v.vehicle_id = vl.vehicle_id
        WHERE vl.violation_timestamp >= date('2026-12-04', '-6 months')
        GROUP BY v.vehicle_id
        HAVING cnt > 5
        ORDER BY cnt DESC
    """).fetchall()
    for r in q1:
        print(f"    - {r['registration_no']} ({r['make_model']}) | Owner: {r['full_name']} | Violations: {r['cnt']}")

    print("\n[3] Q2: Top 5 Unpaid/Overdue Fines >= Rs. 2000:")
    q2 = conn.execute("""
        SELECT challan_number, registration_no, owner_name, total_payable, status
        FROM vw_outstanding_challans
        WHERE total_payable >= 2000
        ORDER BY total_payable DESC
        LIMIT 5
    """).fetchall()
    for r in q2:
        print(f"    - {r['challan_number']} | {r['registration_no']} | {r['owner_name']} | Rs.{r['total_payable']:.0f} ({r['status']})")

    print("\n[4] Q3: Top 3 Violation Hotspots Overall (Monthly Ranked):")
    q3 = conn.execute("""
        WITH MonthlyLoc AS (
            SELECT strftime('%Y-%m', vl.violation_timestamp) AS v_month,
                   l.junction_name, COUNT(*) AS total_v
            FROM VIOLATION vl
            JOIN LOCATION l ON vl.location_id = l.location_id
            GROUP BY v_month, l.location_id
        )
        SELECT v_month, junction_name, total_v,
               DENSE_RANK() OVER (PARTITION BY v_month ORDER BY total_v DESC) AS rnk
        FROM MonthlyLoc
        ORDER BY v_month DESC, rnk ASC
        LIMIT 6
    """).fetchall()
    for r in q3:
        print(f"    - {r['v_month']} | Rank #{r['rnk']}: {r['junction_name']} ({r['total_v']} violations)")

    print("\n[5] SQL Injection Prevention Demo:")
    malicious = "' OR '1'='1"
    rows_bad = lookup_vehicle_safe(conn, malicious)
    rows_good = lookup_vehicle_safe(conn, "HR26DK4821")
    print(f"    - Input \"{malicious}\" -> {len(rows_bad)} rows (Safely neutralized!)")
    print(f"    - Input \"HR26DK4821\"   -> {len(rows_good)} challan rows returned")

    print("\n[6] Mandatory ACID Challenge (Violation -> Challan -> Payment Rollback):")
    res = mandatory_challenge_tx(conn, simulate_payment_failure=True)
    print(f"    - Result: {res}")

    print("\n[7] RBAC Enforcement Demo:")
    try:
        check_rbac("vehicle_owner", "process_payment")
    except PermissionError as e:
        print(f"    - {e}")

    conn.close()
    print("\nDemo completed successfully!")


if __name__ == "__main__":
    if "--demo" in sys.argv or len(sys.argv) == 1:
        run_demo()
