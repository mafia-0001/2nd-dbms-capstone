# Phase 4: SQL Implementation & Query Optimization

## 1. Complex SQL Coverage (`sql/mysql/03_complex_queries.sql`)
All 7 required analytical queries from the Project 2 brief are implemented using CO2 SQL constructs:

| Req # | Business Question | SQL Constructs Used |
| :---: | :--- | :--- |
| **Q1** | Vehicles with >5 violations in 6 months | `INNER JOIN`, `DATE_SUB()`, `GROUP BY`, `HAVING` |
| **Q2** | Unpaid fines above threshold (>= Rs. 2,000) | 5-table `INNER JOIN`, derived column `(fine_amount + late_fee)`, `IN` |
| **Q3** | Rank violation hotspots by month | `CTE (WITH)`, `DATE_FORMAT()`, `DENSE_RANK() OVER (PARTITION BY ...)` |
| **Q4** | Repeat offenders (above average violations) | Nested **Correlated Subqueries** in `SELECT` and `WHERE` |
| **Q5** | Monthly collection & cumulative total | `CTE`, `SUM() OVER (ORDER BY ...)`, `AVG() OVER ()` window functions |
| **Q6** | Appealed vs Non-Appealed violations | **Set Operation (`UNION ALL`)** with `IN` / `NOT IN` |
| **Q7** | Views & Officer workload / multi-vehicle owners | `CREATE VIEW`, `LEFT OUTER JOIN`, `SELF JOIN` |

---

## 2. Views (`sql/mysql/04_views_and_indexes.sql`)
1. **`vw_outstanding_challans`**: Filters `CHALLAN` for `UNPAID` / `OVERDUE` records joined with `VEHICLE`, `OWNER`, `VIOLATION_TYPE`, and `LOCATION`.
2. **`vw_officer_workload`**: Summarizes total violations logged, total fines issued, fines collected, and appeals reviewed per officer.
3. **`vw_pending_appeals`**: Surfaces all `PENDING` appeals with owner, vehicle, and violation context for Appeal Officers.

---

## 3. Indexing & `EXPLAIN` Query Plan Analysis

| Index Name | Table & Columns | Query Pattern Accelerated |
| :--- | :--- | :--- |
| `idx_violation_vehicle_ts` | `VIOLATION(vehicle_id, violation_timestamp)` | 6-month repeat-offender lookups (Q1, Q4) |
| `idx_challan_status_due` | `CHALLAN(status, due_date)` | Outstanding/overdue fine sorting (Q2, `vw_outstanding_challans`) |
| `idx_violation_location_ts` | `VIOLATION(location_id, violation_timestamp)` | Monthly hotspot ranking (Q3) |
| `idx_payment_status_date` | `PAYMENT(payment_status, payment_date)` | Monthly revenue aggregation (Q5) |

### Before vs. After `EXPLAIN` Summary
- **Without `idx_challan_status_due`**: `type = ALL` (full table scan on `CHALLAN`), `Extra = Using where; Using filesort`.
- **With `idx_challan_status_due`**: `type = range`, `key = idx_challan_status_due`, `Extra = Using index condition; Using filesort` — eliminates scanning `PAID` and `WAIVED` rows.
- **With `idx_violation_vehicle_ts`**: Enables `ref` / `range` index scan on `(vehicle_id, violation_timestamp)` instead of scanning all historical violations.
