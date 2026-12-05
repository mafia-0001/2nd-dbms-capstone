-- ============================================================================
-- PROJECT 2: Traffic Violation & Smart Challan Management System
-- File: sql/mysql/02a_seed_masters.sql
-- Description: Master Tables Seed Data (119 Records)
-- ============================================================================
USE traffic_challan_db;

-- 1. OWNER (20 rows)
INSERT INTO OWNER (full_name, phone, email, address, city, state) VALUES
('Aarav Sharma', '9811011001', 'aarav.sharma@email.in', '14 DLF Phase 2', 'Gurugram', 'Haryana'),
('Priya Nair', '9811011002', 'priya.nair@email.in', '22 Vasant Kunj', 'New Delhi', 'Delhi'),
('Rohan Verma', '9811011003', 'rohan.verma@email.in', '88 Sector 15', 'Noida', 'Uttar Pradesh'),
('Sneha Gupta', '9811011004', 'sneha.gupta@email.in', '7 Civil Lines', 'Gurugram', 'Haryana'),
('Vikram Singh', '9811011005', 'vikram.singh@email.in', '45 Sector 21C', 'Faridabad', 'Haryana'),
('Ananya Iyer', '9811011006', 'ananya.iyer@email.in', '19 Saket', 'New Delhi', 'Delhi'),
('Karan Malhotra', '9811011007', 'karan.malhotra@email.in', '102 Golf Course Rd', 'Gurugram', 'Haryana'),
('Meera Joshi', '9811011008', 'meera.joshi@email.in', '33 Indirapuram', 'Ghaziabad', 'Uttar Pradesh'),
('Siddharth Rao', '9811011009', 'siddharth.rao@email.in', '56 Dwarka Sec 10', 'New Delhi', 'Delhi'),
('Neha Kapoor', '9811011010', 'neha.kapoor@email.in', '12 Sushant Lok', 'Gurugram', 'Haryana'),
('Arjun Mehta', '9811011011', 'arjun.mehta@email.in', '90 Rohini Sec 7', 'New Delhi', 'Delhi'),
('Divya Bansal', '9811011012', 'divya.bansal@email.in', '41 Sector 62', 'Noida', 'Uttar Pradesh'),
('Rahul Chauhan', '9811011013', 'rahul.chauhan@email.in', '5 NIT 3', 'Faridabad', 'Haryana'),
('Pooja Yadav', '9811011014', 'pooja.yadav@email.in', '67 Sohna Road', 'Gurugram', 'Haryana'),
('Nikhil Khanna', '9811011015', 'nikhil.khanna@email.in', '28 Lajpat Nagar', 'New Delhi', 'Delhi'),
('Ishita Roy', '9811011016', 'ishita.roy@email.in', '11 Vaishali', 'Ghaziabad', 'Uttar Pradesh'),
('Manish Tiwari', '9811011017', 'manish.tiwari@email.in', '73 Sector 14', 'Gurugram', 'Haryana'),
('Kavita Deshmukh', '9811011018', 'kavita.d@email.in', '39 Janakpuri', 'New Delhi', 'Delhi'),
('Saurabh Jain', '9811011019', 'saurabh.jain@email.in', '82 Sector 18', 'Noida', 'Uttar Pradesh'),
('Ritu Bhatia', '9811011020', 'ritu.bhatia@email.in', '17 Palam Vihar', 'Gurugram', 'Haryana');

-- 2. VEHICLE (25 rows)
INSERT INTO VEHICLE (owner_id, registration_no, chassis_no, vehicle_type, make_model, manufacture_year, registration_state) VALUES
(1, 'HR26DK4821', 'MA3EW51S00110001', 'FOUR_WHEELER', 'Hyundai Creta', 2022, 'Haryana'),
(2, 'DL3CAB9012', 'MBHCZ03S00110002', 'FOUR_WHEELER', 'Maruti Swift', 2021, 'Delhi'),
(3, 'UP16AT3344', 'MBLHA10E00110003', 'TWO_WHEELER', 'Honda Activa 6G', 2023, 'Uttar Pradesh'),
(4, 'HR26EV1122', 'MAT6120000110004', 'EV', 'Tata Nexon EV', 2024, 'Haryana'),
(5, 'HR51BC7711', 'MA1TA2MK00110005', 'FOUR_WHEELER', 'Mahindra Thar', 2023, 'Haryana'),
(6, 'DL8CAF5509', 'MBHZM12K00110006', 'FOUR_WHEELER', 'Honda City', 2020, 'Delhi'),
(7, 'HR26EL9900', 'MAT7001100110007', 'FOUR_WHEELER', 'Kia Seltos', 2022, 'Haryana'),
(8, 'UP14DX4420', 'MBLKC11A00110008', 'TWO_WHEELER', 'Royal Enfield Classic', 2021, 'Uttar Pradesh'),
(9, 'DL10SA1204', 'MA3FB12S00110009', 'AUTO_RICKSHAW', 'Bajaj RE Compact', 2019, 'Delhi'),
(10, 'HR26FQ8832', 'MBHCN22D00110010', 'FOUR_WHEELER', 'Toyota Fortuner', 2023, 'Haryana'),
(11, 'DL4CNE6712', 'MAT5008800110011', 'FOUR_WHEELER', 'Tata Harrier', 2022, 'Delhi'),
(12, 'UP16BZ2290', 'MBLJA33T00110012', 'EV', 'MG ZS EV', 2024, 'Uttar Pradesh'),
(13, 'HR51AK1098', 'MA1XA44P00110013', 'HEAVY_VEHICLE', 'Ashok Leyland Dost', 2020, 'Haryana'),
(14, 'HR26GH3001', 'MBHDR55L00110014', 'TWO_WHEELER', 'TVS Apache RTR', 2022, 'Haryana'),
(15, 'DL2CAU7845', 'MA3GT66N00110015', 'FOUR_WHEELER', 'Volkswagen Virtus', 2023, 'Delhi'),
(16, 'UP14ER6123', 'MAT9012300110016', 'TWO_WHEELER', 'Yamaha R15', 2021, 'Uttar Pradesh'),
(17, 'HR26JK5510', 'MBLPL77M00110017', 'FOUR_WHEELER', 'Maruti Brezza', 2022, 'Haryana'),
(18, 'DL9SBD4002', 'MBHQR88V00110018', 'TWO_WHEELER', 'Suzuki Access 125', 2020, 'Delhi'),
(19, 'UP16CD9182', 'MA1ST99W00110019', 'HEAVY_VEHICLE', 'Tata Prima Truck', 2019, 'Uttar Pradesh'),
(20, 'HR26LM7400', 'MAT3045600110020', 'FOUR_WHEELER', 'Skoda Kushaq', 2024, 'Haryana'),
(1, 'HR26DK9988', 'MA3EW51S00110021', 'TWO_WHEELER', 'Honda CB350', 2023, 'Haryana'),
(5, 'HR51BC8822', 'MA1TA2MK00110022', 'TWO_WHEELER', 'Bajaj Pulsar N250', 2022, 'Haryana'),
(7, 'HR26EL1100', 'MAT7001100110023', 'EV', 'Hyundai Ioniq 5', 2024, 'Haryana'),
(10, 'HR26FQ1010', 'MBHCN22D00110024', 'TWO_WHEELER', 'Vespa SXL', 2021, 'Haryana'),
(2, 'DL3CAB0077', 'MBHCZ03S00110025', 'EV', 'Tata Tiago EV', 2023, 'Delhi');

-- 3. DRIVER (22 rows)
INSERT INTO DRIVER (full_name, phone, dob, address) VALUES
('Aarav Sharma', '9811011001', '1992-04-12', '14 DLF Phase 2, Gurugram'),
('Priya Nair', '9811011002', '1995-08-21', '22 Vasant Kunj, New Delhi'),
('Rohan Verma', '9811011003', '1990-11-03', '88 Sector 15, Noida'),
('Sneha Gupta', '9811011004', '1996-02-17', '7 Civil Lines, Gurugram'),
('Vikram Singh', '9811011005', '1988-07-29', '45 Sector 21C, Faridabad'),
('Ananya Iyer', '9811011006', '1994-09-14', '19 Saket, New Delhi'),
('Karan Malhotra', '9811011007', '1991-12-05', '102 Golf Course Rd, Gurugram'),
('Meera Joshi', '9811011008', '1993-03-25', '33 Indirapuram, Ghaziabad'),
('Siddharth Rao', '9811011009', '1987-06-19', '56 Dwarka Sec 10, New Delhi'),
('Neha Kapoor', '9811011010', '1997-01-30', '12 Sushant Lok, Gurugram'),
('Arjun Mehta', '9811011011', '1989-10-08', '90 Rohini Sec 7, New Delhi'),
('Divya Bansal', '9811011012', '1995-05-11', '41 Sector 62, Noida'),
('Rahul Chauhan', '9811011013', '1985-08-22', '5 NIT 3, Faridabad'),
('Pooja Yadav', '9811011014', '1998-04-04', '67 Sohna Road, Gurugram'),
('Nikhil Khanna', '9811011015', '1991-07-16', '28 Lajpat Nagar, New Delhi'),
('Ishita Roy', '9811011016', '1996-11-27', '11 Vaishali, Ghaziabad'),
('Manish Tiwari', '9811011017', '1986-02-09', '73 Sector 14, Gurugram'),
('Kavita Deshmukh', '9811011018', '1993-12-18', '39 Janakpuri, New Delhi'),
('Saurabh Jain', '9811011019', '1984-09-02', '82 Sector 18, Noida'),
('Ritu Bhatia', '9811011020', '1997-06-15', '17 Palam Vihar, Gurugram'),
('Deepak Kumar', '9811099001', '1990-01-12', '10 Badshahpur, Gurugram'),
('Ramesh Yadav', '9811099002', '1983-05-20', '44 Ballabgarh, Faridabad');

-- 4. LICENSE (22 rows)
INSERT INTO LICENSE (driver_id, license_number, license_class, issue_date, expiry_date, status) VALUES
(1, 'HR262016000101', 'LMV', '2016-03-10', '2036-03-09', 'ACTIVE'),
(2, 'DL032017000102', 'LMV', '2017-03-10', '2037-03-09', 'ACTIVE'),
(3, 'UP162018000103', 'MCWG', '2018-03-10', '2038-03-09', 'ACTIVE'),
(4, 'HR262019000104', 'LMV', '2019-03-10', '2039-03-09', 'ACTIVE'),
(5, 'HR512015000105', 'LMV', '2015-03-10', '2035-03-09', 'SUSPENDED'),
(6, 'DL082016000106', 'LMV', '2016-03-10', '2036-03-09', 'ACTIVE'),
(7, 'HR262017000107', 'LMV', '2017-03-10', '2037-03-09', 'ACTIVE'),
(8, 'UP142018000108', 'MCWG', '2018-03-10', '2038-03-09', 'ACTIVE'),
(9, 'DL102019000109', 'TRANS', '2019-03-10', '2039-03-09', 'ACTIVE'),
(10, 'HR262020000110', 'LMV', '2020-03-10', '2040-03-09', 'ACTIVE'),
(11, 'DL042016000111', 'LMV', '2016-03-10', '2036-03-09', 'ACTIVE'),
(12, 'UP162017000112', 'LMV', '2017-03-10', '2037-03-09', 'ACTIVE'),
(13, 'HR512015000113', 'HMV', '2015-03-10', '2025-03-09', 'EXPIRED'),
(14, 'HR262019000114', 'MCWG', '2019-03-10', '2039-03-09', 'ACTIVE'),
(15, 'DL022020000115', 'LMV', '2020-03-10', '2040-03-09', 'ACTIVE'),
(16, 'UP142018000116', 'MCWG', '2018-03-10', '2038-03-09', 'ACTIVE'),
(17, 'HR262017000117', 'LMV', '2017-03-10', '2037-03-09', 'ACTIVE'),
(18, 'DL092016000118', 'MCWG', '2016-03-10', '2036-03-09', 'ACTIVE'),
(19, 'UP162015000119', 'HMV', '2015-03-10', '2035-03-09', 'ACTIVE'),
(20, 'HR262021000120', 'LMV', '2021-03-10', '2041-03-09', 'ACTIVE'),
(21, 'HR262018000121', 'LMV', '2018-03-10', '2038-03-09', 'ACTIVE'),
(22, 'HR512016000122', 'TRANS', '2016-03-10', '2036-03-09', 'ACTIVE');

-- 5. OFFICER (10 rows)
INSERT INTO OFFICER (badge_number, full_name, rank_title, station_zone, phone) VALUES
('TRF-101', 'Insp. Rajesh Hooda', 'INSPECTOR', 'Gurugram Central', '9899001001'),
('TRF-102', 'SI Sunita Kumari', 'SI', 'Gurugram CyberHub', '9899001002'),
('TRF-103', 'ASI Manoj Yadav', 'ASI', 'Gurugram Sohna', '9899001003'),
('TRF-104', 'HC Amit Panghal', 'HEAD_CONSTABLE', 'Delhi South', '9899001004'),
('TRF-105', 'SI Pradeep Negi', 'SI', 'Delhi Dwarka', '9899001005'),
('TRF-106', 'Insp. Kavita Gill', 'INSPECTOR', 'Noida Sec 18', '9899001006'),
('TRF-107', 'ASI Suresh Tomar', 'ASI', 'Faridabad NIT', '9899001007'),
('TRF-108', 'Const. Vikas Rana', 'CONSTABLE', 'Gurugram Central', '9899001008'),
('TRF-109', 'ACP Harshvardhan', 'ACP', 'HQ Appeals Cell', '9899001009'),
('TRF-110', 'SI Neha Malik', 'SI', 'HQ Appeals Cell', '9899001010');

-- 6. LOCATION (10 rows)
INSERT INTO LOCATION (junction_name, road_name, city, zone, latitude, longitude, speed_limit_kmph) VALUES
('IFFCO Chowk', 'NH-48 Expressway', 'Gurugram', 'Gurugram Central', 28.477300, 77.071800, 60),
('Rajiv Chowk', 'NH-48 / Sohna Rd', 'Gurugram', 'Gurugram Central', 28.445200, 77.032500, 50),
('Cyber Hub Junction', 'DLF Cyber City Rd', 'Gurugram', 'Gurugram CyberHub', 28.495000, 77.089500, 40),
('Dhaula Kuan', 'Ring Road / NH-48', 'New Delhi', 'Delhi South', 28.591900, 77.161700, 50),
('AIIMS Flyover', 'Aurobindo Marg', 'New Delhi', 'Delhi South', 28.567200, 77.210000, 50),
('Dwarka Mor', 'Najafgarh Rd', 'New Delhi', 'Delhi Dwarka', 28.619500, 77.033200, 40),
('Mahamaya Flyover', 'Noida-Greater Noida Exp', 'Noida', 'Noida Sec 18', 28.553500, 77.319500, 70),
('Atta Market Crossing', 'Sector 18 Main Rd', 'Noida', 'Noida Sec 18', 28.570800, 77.326000, 40),
('Bata Chowk', 'Mathura Rd NH-19', 'Faridabad', 'Faridabad NIT', 28.385200, 77.312500, 50),
('Subhash Chowk', 'Sohna Road', 'Gurugram', 'Gurugram Sohna', 28.427500, 77.037200, 50);

-- 7. VIOLATION_TYPE (10 rows)
INSERT INTO VIOLATION_TYPE (code, title, category, base_penalty, demerit_points) VALUES
('SPD-01', 'Over-Speeding (LMV)', 'MOVING_SPEED', 2000.00, 3),
('RED-02', 'Red Light Jumping', 'MOVING_SPEED', 1000.00, 3),
('HLM-03', 'Riding Without Helmet', 'DOCUMENT_SAFETY', 1000.00, 2),
('SBT-04', 'Driving Without Seatbelt', 'DOCUMENT_SAFETY', 1000.00, 1),
('WRG-05', 'Wrong-Side Driving', 'MOVING_SPEED', 5000.00, 4),
('DRK-06', 'Drunken Driving', 'MOVING_SPEED', 10000.00, 6),
('TRP-07', 'Triple Riding on Two-Wheeler', 'DOCUMENT_SAFETY', 1000.00, 2),
('PRK-08', 'No-Parking Zone Violation', 'PARKING_PERMIT', 500.00, 1),
('PUC-09', 'Expired PUC Certificate', 'DOCUMENT_SAFETY', 1000.00, 1),
('NLC-10', 'Driving Without Valid License', 'DOCUMENT_SAFETY', 5000.00, 4);
