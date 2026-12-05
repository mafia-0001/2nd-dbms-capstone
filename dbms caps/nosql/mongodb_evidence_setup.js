// ============================================================================
// PROJECT 2: Traffic Violation & Smart Challan Management System
// File: nosql/mongodb_evidence_setup.js
// Target: MongoDB 6.0+ (CO4 NoSQL Document Extension)
// Purpose: Store semi-structured camera/sensor/AI evidence metadata
// ============================================================================

// Run with: mongosh traffic_evidence_db nosql/mongodb_evidence_setup.js

db.createCollection("evidence_metadata", {
  validator: {
    $jsonSchema: {
      bsonType: "object",
      required: ["_id", "violation_id", "evidence_type", "camera_info", "captured_at"],
      properties: {
        _id: { bsonType: "string" },
        violation_id: { bsonType: "int" },
        evidence_type: { enum: ["ANPR_IMAGE", "CCTV_VIDEO", "BODYCAM", "SPEED_RADAR", "MANUAL_PHOTO"] },
        camera_info: {
          bsonType: "object",
          required: ["camera_code", "location_zone"],
          properties: {
            camera_code: { bsonType: "string" },
            location_zone: { bsonType: "string" },
            resolution: { bsonType: "string" },
            sensor_vendor: { bsonType: "string" }
          }
        },
        ai_detection: {
          bsonType: "object",
          properties: {
            plate_detected: { bsonType: "string" },
            ocr_confidence: { bsonType: "double", minimum: 0, maximum: 1 },
            bounding_box: { bsonType: "array" },
            helmet_detected: { bsonType: "bool" }
          }
        },
        environment: {
          bsonType: "object",
          properties: {
            weather: { bsonType: "string" },
            lighting: { enum: ["DAYLIGHT", "NIGHT_IR", "DUSK", "DAWN"] },
            visibility_meters: { bsonType: "int" }
          }
        },
        tags: { bsonType: "array", items: { bsonType: "string" } },
        captured_at: { bsonType: "date" }
      }
    }
  }
});

// Indexes for fast evidence & hotspot lookups
db.evidence_metadata.createIndex({ violation_id: 1 });
db.evidence_metadata.createIndex({ "camera_info.location_zone": 1, captured_at: -1 });
db.evidence_metadata.createIndex({ tags: 1 });

// Sample Semi-Structured Documents (Varying schemas per evidence type)
db.evidence_metadata.insertMany([
  {
    _id: "ev_mongo_001",
    violation_id: 1,
    evidence_type: "SPEED_RADAR",
    camera_info: {
      camera_code: "CAM-LOC01-1",
      location_zone: "Gurugram Central",
      junction: "IFFCO Chowk",
      resolution: "4K-UHD",
      sensor_vendor: "Hikvision-Radar-X2"
    },
    radar_telemetry: {
      measured_speed_kmph: 88,
      speed_limit_kmph: 60,
      lane_number: 2,
      doppler_verified: true
    },
    ai_detection: {
      plate_detected: "HR26DK4821",
      ocr_confidence: 0.98,
      bounding_box: [412, 290, 560, 340]
    },
    environment: { weather: "CLEAR", lighting: "DAYLIGHT", visibility_meters: 1500 },
    tags: ["over-speeding", "anpr-verified", "nh48", "repeat-offender"],
    captured_at: ISODate("2026-06-18T09:15:00Z")
  },
  {
    _id: "ev_mongo_002",
    violation_id: 2,
    evidence_type: "ANPR_IMAGE",
    camera_info: {
      camera_code: "CAM-LOC01-2",
      location_zone: "Gurugram Central",
      junction: "IFFCO Chowk",
      resolution: "1080p",
      sensor_vendor: "Axis-ANPR-Pro"
    },
    signal_phase: {
      light_state: "RED",
      seconds_into_red: 4.2
    },
    ai_detection: {
      plate_detected: "HR26DK4821",
      ocr_confidence: 0.95,
      bounding_box: [380, 260, 510, 310]
    },
    environment: { weather: "HAZY", lighting: "DUSK", visibility_meters: 800 },
    tags: ["red-light-jump", "anpr-verified", "nh48"],
    captured_at: ISODate("2026-07-05T18:22:00Z")
  },
  {
    _id: "ev_mongo_004",
    violation_id: 4,
    evidence_type: "BODYCAM",
    camera_info: {
      camera_code: "CAM-LOC03-1",
      location_zone: "Gurugram CyberHub",
      junction: "Cyber Hub Junction",
      resolution: "1080p-60fps",
      sensor_vendor: "Axon-Body-3"
    },
    officer_notes: {
      badge: "TRF-103",
      driver_cooperative: true,
      audio_transcript_available: true
    },
    environment: { weather: "CLEAR", lighting: "DAYLIGHT", visibility_meters: 1200 },
    tags: ["no-seatbelt", "bodycam", "field-stop"],
    captured_at: ISODate("2026-09-02T17:10:00Z")
  },
  {
    _id: "ev_mongo_020",
    violation_id: 20,
    evidence_type: "ANPR_IMAGE",
    camera_info: {
      camera_code: "CAM-LOC07-1",
      location_zone: "Noida Sec 18",
      junction: "Mahamaya Flyover",
      resolution: "4K-UHD",
      sensor_vendor: "Dahua-AI-Cam"
    },
    ai_detection: {
      plate_detected: "UP16AT3344",
      ocr_confidence: 0.92,
      helmet_detected: false,
      rider_count: 1
    },
    environment: { weather: "CLEAR", lighting: "DAYLIGHT", visibility_meters: 1400 },
    tags: ["no-helmet", "two-wheeler", "ai-vision"],
    captured_at: ISODate("2026-06-28T09:10:00Z")
  },
  {
    _id: "ev_mongo_028",
    violation_id: 28,
    evidence_type: "BODYCAM",
    camera_info: {
      camera_code: "CAM-LOC02-1",
      location_zone: "Gurugram Central",
      junction: "Rajiv Chowk",
      resolution: "1080p",
      sensor_vendor: "Axon-Body-3"
    },
    breathalyzer_reading: {
      bac_mg_per_100ml: 84,
      legal_limit_mg: 30,
      device_serial: "ALC-2026-884"
    },
    environment: { weather: "CLEAR", lighting: "NIGHT_IR", visibility_meters: 500 },
    tags: ["drunken-driving", "night-drive", "high-severity"],
    captured_at: ISODate("2026-11-15T22:45:00Z")
  }
]);
