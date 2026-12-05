# Phase 6: CO4 Extension — NoSQL (MongoDB), Data Warehouse & App Integration

## 1. MongoDB Document Extension (`nosql/`)
While core transactional records (`OWNER`, `VEHICLE`, `CHALLAN`, `PAYMENT`) require strict ACID guarantees and relational integrity, **traffic evidence metadata** varies widely across capture devices:
- **Speed Radar** captures Doppler speed, lane number, and speed limit.
- **ANPR Cameras** capture OCR bounding boxes, confidence scores, and helmet detection booleans.
- **Bodycams** capture officer badge notes, audio transcript flags, and breathalyzer BAC readings.

Storing these heterogeneous, nested JSON payloads in **MongoDB (`evidence_metadata` collection)** avoids sparse NULL-filled relational columns and schema migrations whenever new AI/IoT sensors are deployed.

### SQL vs. NoSQL Justification
| Dimension | Relational (MySQL / SQLite) | NoSQL (MongoDB) |
| :--- | :--- | :--- |
| **Use Case** | Challans, Payments, Appeals, Ownership | Camera telemetry, AI OCR metadata, tags |
| **Schema** | Strict BCNF (`CHECK`, `FK`, `UNIQUE`) | Flexible `$jsonSchema` with device-specific subdocuments |
| **Consistency** | Strong ACID (`FOR UPDATE`, `COMMIT`/`ROLLBACK`) | Document-level atomicity, fast horizontal reads |
| **Integration** | `EVIDENCE.mongo_doc_id` stores the MongoDB `_id` | `violation_id` references the relational `VIOLATION.violation_id` |

### Implemented MongoDB Pipelines (`nosql/mongodb_aggregations.js`)
1. Zone-wise evidence count and average AI OCR confidence (`$group`, `$avg`, `$addToSet`).
2. Violation tag frequency analysis (`$unwind`, `$group`, `$sort`).
3. Lighting & weather impact on ANPR OCR accuracy (`$match`, `$group`).

---

## 2. Data Warehouse Star Schema & ETL (`analytics/star_schema_etl.sql`)
- **Dimensions:** `dim_date`, `dim_location`, `dim_vehicle`, `dim_violation_type`
- **Fact Table:** `fact_challan_events` (`fine_amount`, `late_fee`, `collected_amount`, `is_paid`, `is_appealed`)
- **ETL Pipeline:** Extracts from `traffic_challan_db`, transforms dates into `YYYYMMDD` keys and status flags, and loads into `traffic_analytics_dw` for city-by-month OLAP roll-up queries.
