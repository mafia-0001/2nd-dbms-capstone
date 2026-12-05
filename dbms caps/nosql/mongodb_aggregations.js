// ============================================================================
// PROJECT 2: Traffic Violation & Smart Challan Management System
// File: nosql/mongodb_aggregations.js
// Purpose: MongoDB CRUD & Aggregation Pipelines for CO4 NoSQL Extension
// ============================================================================

// 1. CRUD: Read high-confidence ANPR detections
db.evidence_metadata.find(
  { evidence_type: "ANPR_IMAGE", "ai_detection.ocr_confidence": { $gte: 0.90 } },
  { violation_id: 1, "ai_detection.plate_detected": 1, "camera_info.junction": 1 }
);

// 2. CRUD: Update tags on an appealed evidence document
db.evidence_metadata.updateOne(
  { _id: "ev_mongo_002" },
  { $addToSet: { tags: "reviewed-by-hq" } }
);

// 3. Aggregation Pipeline 1: Evidence Count & Average AI OCR Confidence by Zone
db.evidence_metadata.aggregate([
  {
    $group: {
      _id: "$camera_info.location_zone",
      total_evidence_items: { $sum: 1 },
      avg_ocr_confidence: { $avg: "$ai_detection.ocr_confidence" },
      evidence_types: { $addToSet: "$evidence_type" }
    }
  },
  { $sort: { total_evidence_items: -1 } }
]);

// 4. Aggregation Pipeline 2: Tag Frequency Analysis (Unwind array tags)
db.evidence_metadata.aggregate([
  { $unwind: "$tags" },
  {
    $group: {
      _id: "$tags",
      occurrence_count: { $sum: 1 }
    }
  },
  { $sort: { occurrence_count: -1 } }
]);

// 5. Aggregation Pipeline 3: Lighting & Weather Impact on OCR Confidence
db.evidence_metadata.aggregate([
  { $match: { "ai_detection.ocr_confidence": { $exists: true } } },
  {
    $group: {
      _id: {
        lighting: "$environment.lighting",
        weather: "$environment.weather"
      },
      captures: { $sum: 1 },
      avg_confidence: { $avg: "$ai_detection.ocr_confidence" }
    }
  },
  { $sort: { avg_confidence: 1 } }
]);
