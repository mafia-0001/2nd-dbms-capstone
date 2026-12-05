# Traffic Violation & Smart Challan Management System (DBMS Capstone — Project 2)

**Course:** Database Management Systems (`ETCCMS304`) — B.Tech. CSE / Cyber Security / Data Science (Semester III)  
**Domain:** Traffic Enforcement, E-Challan Lifecycle, Atomic Payments, Appeals & Hotspot Analytics  

---

## Key Highlights & Rubric Coverage

| Rubric Component | Weight | Implementation in Repository |
| :--- | :---: | :--- |
| **Requirement Analysis & Business Rules** | 10% | [`docs/01_requirements_and_business_rules.md`](docs/01_requirements_and_business_rules.md) |
| **ER/EER + Relational Design (13 Tables)** | 15% | [`docs/02_er_eer_design.md`](docs/02_er_eer_design.md), [`sql/mysql/01_ddl_schema.sql`](sql/mysql/01_ddl_schema.sql) |
| **Functional Dependencies & BCNF Normalization** | 15% | [`docs/03_relational_schema_and_normalization.md`](docs/03_relational_schema_and_normalization.md) |
| **SQL & Advanced Queries (All 7 Reports)** | 15% | [`sql/mysql/03_complex_queries.sql`](sql/mysql/03_complex_queries.sql) (Joins, Correlated Subqueries, Set Ops, CTEs, Window Functions) |
| **Views, Indexes, Procedures, Functions & Triggers** | 15% | [`sql/mysql/04_views_and_indexes.sql`](sql/mysql/04_views_and_indexes.sql), [`sql/mysql/05_procedures_functions_triggers.sql`](sql/mysql/05_procedures_functions_triggers.sql) |
| **Transactions, Concurrency, RBAC & SQLi Prevention** | 15% | [`sql/mysql/06_transactions_and_concurrency.sql`](sql/mysql/06_transactions_and_concurrency.sql), [`sql/mysql/07_rbac_and_security.sql`](sql/mysql/07_rbac_and_security.sql) |
| **CO4: MongoDB NoSQL + Star Schema ETL + Python App** | 10% | [`nosql/`](nosql/), [`analytics/star_schema_etl.sql`](analytics/star_schema_etl.sql), [`app/challan_cli.py`](app/challan_cli.py) |
| **Testing & Verification (8 Automated Suites)** | 5% | [`tests/test_dbms_suite.py`](tests/test_dbms_suite.py), [`docs/07_testing_and_results.md`](docs/07_testing_and_results.md) |

---

## Database Architecture (ER Overview)

```mermaid
erDiagram
    OWNER ||--o{ VEHICLE : owns
    DRIVER ||--|| LICENSE : holds
    VEHICLE ||--o{ VIOLATION : involved_in
    DRIVER |o--o{ VIOLATION : commits
    OFFICER ||--o{ VIOLATION : records
    LOCATION ||--o{ VIOLATION : occurs_at
    VIOLATION_TYPE ||--o{ VIOLATION : classifies
    VIOLATION ||--o{ EVIDENCE : supported_by
    VIOLATION ||--|| CHALLAN : generates
    CHALLAN ||--o{ PAYMENT : settled_by
    CHALLAN ||--o{ APPEAL : contested_via
    OFFICER |o--o{ APPEAL : reviews
```

- **13 Normalized (BCNF) Tables:** `OWNER`, `VEHICLE`, `DRIVER`, `LICENSE`, `OFFICER`, `LOCATION`, `VIOLATION_TYPE`, `VIOLATION`, `EVIDENCE`, `CHALLAN`, `PAYMENT`, `APPEAL`, `AUDIT_LOG`
- **396 Realistic Seed Records** (Indian vehicle plates, NCR junctions, 70 violations, 70 challans, 42 payments, 10 appeals)

---

## Quick Start

### Option 1: Zero-Setup Local Run & Automated Tests (Python 3 + SQLite)
No external database server needed—uses Python's built-in `sqlite3`:
```bash
# Run interactive demo (seeds 396 rows, runs reports, ACID rollback & SQLi demo)
python3 app/challan_cli.py --demo

# Run full automated test suite (8 unit tests: constraints, triggers, concurrency, security)
python3 tests/test_dbms_suite.py
```

### Option 2: Full MySQL 8.0+ Execution
```bash
mysql -u root -p < sql/mysql/01_ddl_schema.sql
mysql -u root -p < sql/mysql/02a_seed_masters.sql
mysql -u root -p < sql/mysql/02b_seed_events_challans.sql
mysql -u root -p < sql/mysql/04_views_and_indexes.sql
mysql -u root -p < sql/mysql/05_procedures_functions_triggers.sql
mysql -u root -p < sql/mysql/03_complex_queries.sql
mysql -u root -p < sql/mysql/06_transactions_and_concurrency.sql
mysql -u root -p < sql/mysql/07_rbac_and_security.sql
mysql -u root -p < analytics/star_schema_etl.sql
```

### Option 3: MongoDB Evidence Extension (CO4)
```bash
mongosh traffic_evidence_db nosql/mongodb_evidence_setup.js
mongosh traffic_evidence_db nosql/mongodb_aggregations.js
```

---

## Repository Structure
```text
├── README.md
├── .gitignore
├── app/
│   └── challan_cli.py                         # Zero-dependency Python + SQLite CLI & ACID/SQLi demo
├── analytics/
│   └── star_schema_etl.sql                    # CO4 Data Warehouse Star Schema + ETL pipeline
├── docs/
│   ├── 01_requirements_and_business_rules.md  # Phase 1: Problem, stakeholders, business rules
│   ├── 02_er_eer_design.md                    # Phase 2: ER/EER diagrams & cardinality matrix
│   ├── 03_relational_schema_and_normalization.md # Phase 3: Candidate keys, FDs, 1NF->BCNF proofs
│   ├── 04_sql_and_query_optimization.md       # Phase 4: Query mapping & EXPLAIN analysis
│   ├── 05_transactions_concurrency_security.md# Phase 5: ACID, locking, RBAC & SQLi prevention
│   ├── 06_co4_nosql_and_analytics.md          # Phase 6: MongoDB vs SQL justification & Star Schema
│   └── 07_testing_and_results.md              # Phase 7: Test matrix & verification results
├── nosql/
│   ├── mongodb_evidence_setup.js              # MongoDB $jsonSchema collection & sample docs
│   └── mongodb_aggregations.js                # MongoDB CRUD & 3 aggregation pipelines
├── sql/
│   ├── mysql/
│   │   ├── 01_ddl_schema.sql                  # 13 BCNF tables with PK/FK/UNIQUE/CHECK
│   │   ├── 02a_seed_masters.sql               # 119 master records
│   │   ├── 02b_seed_events_challans.sql       # 277 transactional records
│   │   ├── 03_complex_queries.sql             # All 7 Project 2 analytical SQL queries
│   │   ├── 04_views_and_indexes.sql           # 3 views, 4 indexes + EXPLAIN
│   │   ├── 05_procedures_functions_triggers.sql # 3 procedures (with cursor), 2 functions, 3 triggers
│   │   ├── 06_transactions_and_concurrency.sql# Mandatory challenge, SAVEPOINT, 2-session lock
│   │   └── 07_rbac_and_security.sql           # 5 RBAC roles + prepared statement SQLi defense
│   └── sqlite/
│       └── 01_schema.sql                      # SQLite-compatible DDL, views, indexes, triggers
└── tests/
    └── test_dbms_suite.py                     # Automated unittest suite
```
