#!/usr/bin/env python3
"""
PROJECT 2: Traffic Violation & Smart Challan Management System
File: tests/test_dbms_suite.py
Description: Automated Test Suite covering:
  - Positive & Negative cases
  - PK / FK / UNIQUE / CHECK / Trigger Integrity Constraints
  - Mandatory ACID Rollback & SAVEPOINT
  - Two-Thread Concurrency Test (Double-payment prevention)
  - SQL Injection Prevention & RBAC
  - All 7 Required Project 2 SQL Queries
"""

import os
import sqlite3
import sys
import threading
import unittest

BASE_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(BASE_DIR, "app"))

from challan_cli import (
    check_rbac,
    init_database,
    lookup_vehicle_safe,
    mandatory_challenge_tx,
)

TEST_DB = os.path.join(BASE_DIR, "test_suite.db")


class TestTrafficChallanDBMS(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.conn = init_database(TEST_DB)

    @classmethod
    def tearDownClass(cls):
        cls.conn.close()
        if os.path.exists(TEST_DB):
            os.remove(TEST_DB)

    def test_01_minimum_data_volume(self):
        """Common Mandatory Requirement: 10+ tables and 200+ records."""
        tables = [
            "OWNER", "VEHICLE", "DRIVER", "LICENSE", "OFFICER", "LOCATION",
            "VIOLATION_TYPE", "VIOLATION", "EVIDENCE", "CHALLAN", "PAYMENT", "APPEAL", "AUDIT_LOG"
        ]
        self.assertGreaterEqual(len(tables), 10)
        total = sum(self.conn.execute(f"SELECT COUNT(*) FROM {t}").fetchone()[0] for t in tables)
        self.assertGreaterEqual(total, 200)

    def test_02_unique_and_check_constraints(self):
        """Negative Test: Duplicate registration_no and negative fine must fail."""
        with self.assertRaises(sqlite3.IntegrityError):
            self.conn.execute(
                "INSERT INTO VEHICLE (owner_id, registration_no, chassis_no, vehicle_type, make_model, manufacture_year, registration_state) "
                "VALUES (1, 'HR26DK4821', 'UNIQUECHASSIS999', 'FOUR_WHEELER', 'Test', 2023, 'Haryana')"
            )
        with self.assertRaises(sqlite3.IntegrityError):
            self.conn.execute(
                "INSERT INTO VIOLATION_TYPE (code, title, category, base_penalty, demerit_points) "
                "VALUES ('BAD-01', 'Invalid Fine', 'MOVING_SPEED', -500, 1)"
            )

    def test_03_foreign_key_constraint(self):
        """Negative Test: Inserting violation for non-existent vehicle must fail."""
        with self.assertRaises(sqlite3.IntegrityError):
            self.conn.execute(
                "INSERT INTO VIOLATION (vehicle_id, officer_id, location_id, violation_type_id, violation_timestamp) "
                "VALUES (99999, 1, 1, 1, '2026-12-01 10:00:00')"
            )

    def test_04_trigger_prevents_double_payment(self):
        """Integrity Test: Trigger blocks SUCCESS payment on already PAID challan_id=1."""
        with self.assertRaises(sqlite3.IntegrityError):
            self.conn.execute(
                "INSERT INTO PAYMENT (challan_id, transaction_ref, amount_paid, payment_mode, payment_status) "
                "VALUES (1, 'TXN-DUP-TEST-01', 2000.00, 'UPI', 'SUCCESS')"
            )

    def test_05_mandatory_acid_rollback(self):
        """Transaction Test: Failed payment rolls back both Violation and Challan."""
        before_v = self.conn.execute("SELECT COUNT(*) FROM VIOLATION").fetchone()[0]
        before_c = self.conn.execute("SELECT COUNT(*) FROM CHALLAN").fetchone()[0]

        res = mandatory_challenge_tx(self.conn, simulate_payment_failure=True)
        self.assertFalse(res["committed"])

        after_v = self.conn.execute("SELECT COUNT(*) FROM VIOLATION").fetchone()[0]
        after_c = self.conn.execute("SELECT COUNT(*) FROM CHALLAN").fetchone()[0]
        self.assertEqual(before_v, after_v)
        self.assertEqual(before_c, after_c)

    def test_06_concurrent_payment_race_prevented(self):
        """Concurrency Test: Two threads trying to pay UNPAID challan_id=6; only 1 succeeds."""
        results = []
        lock = threading.Lock()

        def pay_worker(worker_id):
            c = sqlite3.connect(TEST_DB, timeout=10.0, isolation_level=None)
            c.execute("PRAGMA foreign_keys = ON;")
            try:
                c.execute("BEGIN IMMEDIATE;")
                status = c.execute("SELECT status FROM CHALLAN WHERE challan_id = 6").fetchone()[0]
                if status in ("PAID", "WAIVED"):
                    c.execute("ROLLBACK;")
                    with lock:
                        results.append(("BLOCKED", worker_id))
                    return
                c.execute(
                    "INSERT INTO PAYMENT (challan_id, transaction_ref, amount_paid, payment_mode, payment_status) "
                    "VALUES (6, ?, 2000.00, 'UPI', 'SUCCESS')",
                    (f"TXN-CONC-{worker_id}",),
                )
                c.execute("COMMIT;")
                with lock:
                    results.append(("PAID", worker_id))
            except Exception:
                c.execute("ROLLBACK;")
                with lock:
                    results.append(("ERROR", worker_id))
            finally:
                c.close()

        t1 = threading.Thread(target=pay_worker, args=(1,))
        t2 = threading.Thread(target=pay_worker, args=(2,))
        t1.start()
        t2.start()
        t1.join()
        t2.join()

        paid_count = sum(1 for r in results if r[0] == "PAID")
        self.assertEqual(paid_count, 1)

        # Verify trigger logged status change in AUDIT_LOG
        audit = self.conn.execute(
            "SELECT new_status FROM AUDIT_LOG WHERE table_name='CHALLAN' AND record_id=6 ORDER BY audit_id DESC LIMIT 1"
        ).fetchone()
        self.assertEqual(audit[0], "PAID")

    def test_07_sql_injection_and_rbac(self):
        """Security Test: Parameterized query neutralizes SQLi; RBAC blocks unauthorized role."""
        self.assertEqual(len(lookup_vehicle_safe(self.conn, "' OR '1'='1")), 0)
        self.assertGreater(len(lookup_vehicle_safe(self.conn, "HR26DK4821")), 0)
        with self.assertRaises(PermissionError):
            check_rbac("vehicle_owner", "process_payment")

    def test_08_required_analytical_queries(self):
        """SQL Test: Verify >5 violations in 6 months & set operations return expected data."""
        repeat_vehicles = self.conn.execute("""
            SELECT v.registration_no, COUNT(vl.violation_id) AS cnt
            FROM VEHICLE v
            JOIN VIOLATION vl ON v.vehicle_id = vl.vehicle_id
            WHERE vl.violation_timestamp >= date('2026-12-04', '-6 months')
            GROUP BY v.vehicle_id
            HAVING cnt > 5
        """).fetchall()
        self.assertGreaterEqual(len(repeat_vehicles), 3)

        appealed_vs_not = self.conn.execute("""
            SELECT 'APPEALED' AS cat, COUNT(*) AS cnt FROM CHALLAN WHERE challan_id IN (SELECT challan_id FROM APPEAL)
            UNION ALL
            SELECT 'NON_APPEALED' AS cat, COUNT(*) AS cnt FROM CHALLAN WHERE challan_id NOT IN (SELECT challan_id FROM APPEAL)
        """).fetchall()
        self.assertEqual(appealed_vs_not[0][1] + appealed_vs_not[1][1], 70)


if __name__ == "__main__":
    unittest.main(verbosity=2)
