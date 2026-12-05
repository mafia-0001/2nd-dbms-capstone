# Phase 1: Requirement Analysis & Business Rules

**Project:** Traffic Violation & Smart Challan Management System (Project 2)  
**Course:** Database Management Systems (ETCCMS304) — B.Tech. CSE / Cyber Security / Data Science (Semester III)

---

## 1. Problem Statement
Traffic enforcement authorities manage a high-volume lifecycle involving vehicle registrations, owners, drivers, driving licenses, traffic violations, camera/officer evidence, e-challan generation, fine payments, and citizen appeals. Traditional paper-based or fragmented spreadsheet systems suffer from duplicate challans, lost evidence links, inconsistent fine updates during concurrent payments, delayed appeal resolution, and an inability to detect repeat offenders or high-risk violation hotspots in real time.

The **Traffic Violation & Smart Challan Management System** centralizes the complete violation-to-settlement lifecycle in a normalized relational database (with a NoSQL MongoDB extension for semi-structured camera/sensor evidence metadata and a Star Schema for analytical reporting).

---

## 2. Objectives
1. **Maintain Master Records:** Store verified vehicle, registered owner, driver, and driving license records with strict uniqueness and referential integrity.
2. **Capture Violations & Evidence:** Record traffic violations with exact timestamps, geo-tagged locations, violation types/penalties, and linked digital evidence metadata.
3. **Automate Challan Generation:** Generate unique e-challans for recorded violations and compute applicable fines (including repeat-offender or late-payment surcharges).
4. **Ensure Atomic Payment Processing:** Process challan payments and status transitions within ACID-compliant transactions so partial updates or double-payments never occur.
5. **Manage Citizen Appeals:** Track formal appeals against challans, assign appeal officers, and update challan statuses (`APPEALED`, `WAIVED`, `UPHELD`) with full auditability.
6. **Enable Enforcement Analytics:** Identify vehicles with >5 violations in six months, repeat offenders, unpaid fine defaulters, monthly collection trends, officer workloads, and violation hotspots.

---

## 3. Users & Stakeholders
| Stakeholder | Role in System | Primary Responsibilities |
| :--- | :--- | :--- |
| **Traffic Officers** | Field / Camera Enforcement | Record violations, attach evidence, issue challans, view assigned cases. |
| **Traffic Administration** | System / Operations Admin | Manage violation types, penalty slabs, locations, officer accounts, and RBAC roles. |
| **Vehicle Owners / Drivers** | Citizens / End Users | View challans, submit online payments, file appeals with supporting reasons. |
| **Payment Administrators** | Finance / Treasury | Reconcile payments, handle failed/refunded transactions, monitor unpaid dues. |
| **Appeal Officers** | Adjudication Authority | Review contested challans, inspect evidence, approve (`WAIVED`) or reject (`UPHELD`) appeals. |
| **Management** | Senior Traffic Command | Analyze hotspot rankings, repeat offenders, monthly revenue, and officer efficiency. |

---

## 4. Functional & Non-Functional Requirements

### Functional Requirements
- **FR1 (Vehicle & Owner Registry):** Register and look up owners, vehicles (unique `registration_no`, `chassis_no`), drivers, and licenses (unique `license_no`).
- **FR2 (Violation Logging):** Log violations with `violation_type_id`, `vehicle_id`, `driver_id` (nullable for automated ANPR camera captures where driver is unidentified), `officer_id`, `location_id`, and `violation_timestamp`.
- **FR3 (Evidence Linking):** Associate one or more evidence records (CCTV, ANPR camera, bodycam, speed radar) with each violation; store flexible sensor/AI metadata in MongoDB.
- **FR4 (Challan Lifecycle):** Auto-generate a challan (`UNPAID` by default) with a due date (30 days from issue) and unique `challan_number`.
- **FR5 (Payment Processing):** Record payments (`UPI`, `CARD`, `NETBANKING`, `CASH`), validate payment amount against due amount, and atomically mark the challan `PAID`.
- **FR6 (Appeals Workflow):** Allow owners/drivers to file an appeal on an `UNPAID` challan (`PENDING` -> `APPROVED`/`REJECTED`), updating challan status to `APPEALED`, `WAIVED`, or `UNPAID` (upheld).
- **FR7 (Analytical Reporting):** Support complex SQL reports for repeat offenders, hotspots, monthly revenue, and officer workload.

### Non-Functional Requirements
- **NFR1 (ACID & Concurrency):** Payment and challan status updates must execute atomically; concurrent payment attempts on the same challan must be serialized via row-level locking (`SELECT ... FOR UPDATE`) to prevent lost updates or double charging.
- **NFR2 (Security & RBAC):** Enforce least-privilege role-based access control (`officer`, `payment_admin`, `appeal_officer`, `sys_admin`, `citizen`) and prevent SQL injection via parameterized queries / prepared statements.
- **NFR3 (Data Integrity):** Enforce `PRIMARY KEY`, `FOREIGN KEY`, `UNIQUE`, `NOT NULL`, and `CHECK` constraints at the database layer.
- **NFR4 (Performance):** Index high-cardinality lookup columns (`registration_no`, `challan_number`, `violation_timestamp`, `challan_status`, `location_id`) for sub-millisecond operational lookups.

---

## 5. Business Rules
1. **BR1 — Unique Identifiers:** Every owner's email/phone, vehicle's `registration_no` and `chassis_no`, driver's `license_no`, and challan's `challan_number` must be globally unique.
2. **BR2 — One-to-One Violation-Challan:** Each recorded violation generates at most one active challan (`violation_id` is `UNIQUE` in `CHALLAN`).
3. **BR3 — Positive Monetary Amounts:** Base penalties, total fine amounts, and payment amounts must be strictly greater than zero (`> 0`).
4. **BR4 — Valid License Window:** A driving license's `expiry_date` must always be later than its `issue_date`.
5. **BR5 — Atomic Payment Settlement:** A challan cannot transition to `PAID` unless a corresponding `SUCCESS` record exists in `PAYMENT`, and vice versa. If payment processing fails, the entire transaction rolls back.
6. **BR6 — No Double Payment:** A challan already in `PAID` or `WAIVED` status cannot accept a new `SUCCESS` payment.
7. **BR7 — Appeal Eligibility:** An appeal can only be filed against a challan whose status is `UNPAID` or `OVERDUE`, and only one active appeal per challan is permitted at a time.
8. **BR8 — Audit Trail:** Every challan status change (`UNPAID` -> `PAID`, `UNPAID` -> `APPEALED`, `APPEALED` -> `WAIVED`) must be automatically logged in `AUDIT_LOG` via database triggers.
