-- Seed test data for Securis Smart Society (matches actual schema columns)

-- 1. Society
INSERT INTO tbl_society (id, name, address, city, state, pincode, total_blocks, total_flats, status, created_at)
VALUES (1, 'Green Valley Residency', '123 MG Road, Sector 5', 'Pune', 'Maharashtra', '411001', 3, 30, 'active', NOW())
ON DUPLICATE KEY UPDATE name=name;

-- 2. Towers
INSERT INTO tbl_tower (id, society_id, name, total_floors, total_flats, created_at) VALUES
(1, 1, 'Tower A', 5, 20, NOW()),
(2, 1, 'Tower B', 5, 20, NOW()),
(3, 1, 'Tower C', 3, 6, NOW())
ON DUPLICATE KEY UPDATE name=name;

-- 3. Flats
INSERT INTO tbl_flat (id, tower_id, flat_number, floor, type, area_sqft, status, created_at) VALUES
(1, 1, 'A-101', 1, '2BHK', 1000, 'occupied', NOW()),
(2, 1, 'A-102', 1, '2BHK', 1000, 'occupied', NOW()),
(3, 1, 'A-201', 2, '3BHK', 1400, 'occupied', NOW()),
(4, 2, 'B-101', 1, '2BHK', 1100, 'occupied', NOW()),
(5, 2, 'B-102', 1, '1BHK', 700, 'vacant', NOW())
ON DUPLICATE KEY UPDATE flat_number=flat_number;

-- 4. Users
INSERT INTO tbl_user (id, phone, name, email, firebase_uid, auth_token, token_expires_at, status, created_at) VALUES
(1, '9876543210', 'Rahul Sharma', 'rahul@test.com', 'dev_9876543210', 'test_token_resident_001', DATE_ADD(NOW(), INTERVAL 30 DAY), 'active', NOW()),
(2, '9876543211', 'Priya Patel', 'priya@test.com', 'dev_9876543211', 'test_token_resident_002', DATE_ADD(NOW(), INTERVAL 30 DAY), 'active', NOW()),
(3, '9876543212', 'Raju Security', 'raju@test.com', 'dev_9876543212', 'test_token_guard_001', DATE_ADD(NOW(), INTERVAL 30 DAY), 'active', NOW()),
(4, '9876543213', 'Amit Committee', 'amit@test.com', 'dev_9876543213', 'test_token_committee_001', DATE_ADD(NOW(), INTERVAL 30 DAY), 'active', NOW()),
(5, '9876543214', 'Sunita Resident', 'sunita@test.com', 'dev_9876543214', 'test_token_resident_003', DATE_ADD(NOW(), INTERVAL 30 DAY), 'active', NOW())
ON DUPLICATE KEY UPDATE auth_token=VALUES(auth_token), token_expires_at=VALUES(token_expires_at);

-- 5. Residents
INSERT INTO tbl_resident (id, user_id, society_id, flat_id, is_primary, is_guard, resident_type, status, created_at) VALUES
(1, 1, 1, 1, 1, 0, 'owner', 'approved', NOW()),
(2, 2, 1, 2, 1, 0, 'owner', 'approved', NOW()),
(3, 3, 1, 1, 0, 1, 'owner', 'approved', NOW()),
(4, 4, 1, 3, 1, 0, 'owner', 'approved', NOW()),
(5, 5, 1, 4, 1, 0, 'tenant', 'approved', NOW())
ON DUPLICATE KEY UPDATE status=status;

-- 6. Committee members
INSERT INTO tbl_committee_member (id, society_id, user_id, designation, tenure_start, tenure_end, is_active, created_at) VALUES
(1, 1, 4, 'Chairman', '2025-01-01', '2026-12-31', 1, NOW()),
(2, 1, 1, 'Secretary', '2025-01-01', '2026-12-31', 1, NOW())
ON DUPLICATE KEY UPDATE designation=designation;

-- 7. Notices
INSERT INTO tbl_notice (id, society_id, title, content, type, posted_by, is_active, created_at) VALUES
(1, 1, 'Monthly Maintenance Due', 'Please pay your maintenance dues by 10th of this month. Late payment will attract penalty of Rs.500.', 'general', 4, 1, NOW()),
(2, 1, 'Water Tank Cleaning', 'Water tank cleaning scheduled for this Saturday 8AM-12PM. Water supply will be affected.', 'maintenance', 4, 1, NOW()),
(3, 1, 'Annual General Meeting', 'AGM will be held on 15th April at the clubhouse. All members are requested to attend.', 'event', 4, 1, NOW())
ON DUPLICATE KEY UPDATE title=title;

-- 8. Visitors
INSERT INTO tbl_visitor (id, society_id, flat_id, name, phone, purpose, visitor_type, vehicle_number, pre_registered, status, qr_code, pin_code, created_by, created_at) VALUES
(1, 1, 1, 'Delivery Person', '9988776655', 'Package delivery from Amazon', 'delivery', NULL, 1, 'expected', 'XRDA3-TEST001', '123456', 1, NOW()),
(2, 1, 1, 'Plumber Ravi', '9988776656', 'Bathroom pipe repair', 'vendor', NULL, 1, 'expected', 'XRDA3-TEST002', '234567', 1, NOW()),
(3, 1, 2, 'Sanjay Kumar', '9988776657', 'Personal visit - Family friend', 'guest', 'MH12AB1234', 1, 'expected', 'XRDA3-TEST003', '345678', 2, NOW()),
(4, 1, 3, 'Electrician', '9988776658', 'AC repair', 'vendor', NULL, 1, 'approved', 'XRDA3-TEST004', '456789', 4, NOW())
ON DUPLICATE KEY UPDATE name=name;

-- 9. Feature toggles
INSERT INTO tbl_feature_toggle (id, society_id, feature_key, is_enabled) VALUES
(1, NULL, 'fcm_enabled', 0),
(2, NULL, 'razorpay_enabled', 0),
(3, NULL, 'agora_enabled', 0),
(4, NULL, 'whatsapp_enabled', 0),
(5, NULL, 'dark_mode_enabled', 1),
(6, NULL, 'multi_language', 1),
(7, NULL, 'intercom_enabled', 0),
(8, NULL, 'auto_billing', 0),
(9, NULL, 'visitor_analytics', 1),
(10, NULL, 'guard_shifts', 1)
ON DUPLICATE KEY UPDATE feature_key=feature_key;

-- 10. Maintenance heads
INSERT INTO tbl_maintenance_head (id, society_id, name, amount, frequency, is_active, created_at) VALUES
(1, 1, 'Building Maintenance', 2000.00, 'monthly', 1, NOW()),
(2, 1, 'Water Charges', 500.00, 'monthly', 1, NOW()),
(3, 1, 'Sinking Fund', 1000.00, 'monthly', 1, NOW()),
(4, 1, 'Parking Charges', 300.00, 'monthly', 1, NOW())
ON DUPLICATE KEY UPDATE name=name;

-- 11. Maintenance bills
INSERT INTO tbl_maintenance_bill (id, society_id, flat_id, month, year, total_amount, due_date, penalty_amount, status, generated_at) VALUES
(1, 1, 1, 3, 2026, 3800.00, '2026-03-10', 0.00, 'pending', NOW()),
(2, 1, 2, 3, 2026, 3800.00, '2026-03-10', 0.00, 'paid', NOW()),
(3, 1, 3, 3, 2026, 3800.00, '2026-03-10', 0.00, 'partially_paid', NOW()),
(4, 1, 4, 3, 2026, 3500.00, '2026-03-10', 0.00, 'pending', NOW())
ON DUPLICATE KEY UPDATE status=status;

-- 12. Bill items
INSERT INTO tbl_bill_item (id, bill_id, head_id, amount) VALUES
(1, 1, 1, 2000.00),
(2, 1, 2, 500.00),
(3, 1, 3, 1000.00),
(4, 1, 4, 300.00),
(5, 2, 1, 2000.00),
(6, 2, 2, 500.00),
(7, 2, 3, 1000.00),
(8, 2, 4, 300.00)
ON DUPLICATE KEY UPDATE amount=amount;

-- 13. Complaint categories
INSERT INTO tbl_complaint_category (id, society_id, name, default_sla_hours, is_active) VALUES
(1, 1, 'Plumbing', 24, 1),
(2, 1, 'Electrical', 12, 1),
(3, 1, 'Lift/Elevator', 4, 1),
(4, 1, 'Housekeeping', 48, 1),
(5, 1, 'Security', 2, 1)
ON DUPLICATE KEY UPDATE name=name;

-- 14. Complaints
INSERT INTO tbl_complaint (id, society_id, flat_id, raised_by, category_id, title, description, priority, status, created_at) VALUES
(1, 1, 1, 1, 1, 'Water leaking from bathroom', 'Water is leaking from the bathroom ceiling. Seems like pipe issue from flat above.', 'high', 'open', NOW()),
(2, 1, 2, 2, 2, 'Corridor light not working', 'The corridor light on 1st floor Tower A has been off for 3 days.', 'medium', 'in_progress', NOW()),
(3, 1, 3, 4, 3, 'Lift making noise', 'Tower A lift making grinding noise during operation.', 'urgent', 'open', NOW())
ON DUPLICATE KEY UPDATE title=title;

-- 15. Guard shifts
INSERT INTO tbl_guard_shift (id, society_id, guard_id, shift_type, start_time, end_time, date, status, created_at) VALUES
(1, 1, 3, 'morning', '06:00:00', '14:00:00', CURDATE(), 'active', NOW()),
(2, 1, 3, 'afternoon', '14:00:00', '22:00:00', DATE_ADD(CURDATE(), INTERVAL 1 DAY), 'scheduled', NOW())
ON DUPLICATE KEY UPDATE status=status;

-- 16. Facilities
INSERT INTO tbl_facility (id, society_id, name, description, capacity, is_active, created_at) VALUES
(1, 1, 'Clubhouse', 'Community clubhouse with AC and projector', 50, 1, NOW()),
(2, 1, 'Swimming Pool', 'Outdoor swimming pool with changing rooms', 20, 1, NOW()),
(3, 1, 'Gym', 'Fitness center with modern equipment', 15, 1, NOW()),
(4, 1, 'Party Hall', 'Large party hall for events', 100, 1, NOW())
ON DUPLICATE KEY UPDATE name=name;

-- 17. Parking slots
INSERT INTO tbl_parking_slot (id, society_id, slot_number, slot_type, status, assigned_flat_id, created_at) VALUES
(1, 1, 'P-001', 'covered', 'assigned', 1, NOW()),
(2, 1, 'P-002', 'covered', 'assigned', 2, NOW()),
(3, 1, 'P-003', 'covered', 'available', NULL, NOW()),
(4, 1, 'P-004', 'open', 'available', NULL, NOW()),
(5, 1, 'P-005', 'basement', 'assigned', 3, NOW()),
(6, 1, 'P-006', 'visitor', 'available', NULL, NOW())
ON DUPLICATE KEY UPDATE slot_number=slot_number;

-- 18. Events
INSERT INTO tbl_event (id, society_id, title, description, event_type, venue, start_datetime, end_datetime, max_participants, is_rsvp_required, created_by, status, created_at) VALUES
(1, 1, 'Holi Celebration', 'Annual Holi celebration with colors, music and food.', 'festival', 'Clubhouse Ground', DATE_ADD(CURDATE(), INTERVAL 7 DAY), DATE_ADD(CURDATE(), INTERVAL 7 DAY), 200, 1, 4, 'upcoming', NOW()),
(2, 1, 'Yoga Morning', 'Free yoga session for all residents.', 'sports', 'Terrace Garden', DATE_ADD(CURDATE(), INTERVAL 3 DAY), DATE_ADD(CURDATE(), INTERVAL 3 DAY), 30, 1, 4, 'upcoming', NOW())
ON DUPLICATE KEY UPDATE title=title;

-- 19. Domestic staff
INSERT INTO tbl_domestic_staff (id, society_id, name, phone, staff_type, status, created_at) VALUES
(1, 1, 'Lakshmi Bai', '9900112233', 'maid', 'active', NOW()),
(2, 1, 'Ram Kumar', '9900112234', 'driver', 'active', NOW()),
(3, 1, 'Suresh', '9900112235', 'cook', 'active', NOW())
ON DUPLICATE KEY UPDATE name=name;

-- 20. Staff assignments
INSERT INTO tbl_staff_assignment (id, staff_id, flat_id, is_active, created_at) VALUES
(1, 1, 1, 1, NOW()),
(2, 1, 2, 1, NOW()),
(3, 2, 1, 1, NOW()),
(4, 3, 3, 1, NOW())
ON DUPLICATE KEY UPDATE is_active=is_active;

-- 21. Access points (gates)
INSERT INTO tbl_access_point (id, society_id, name, type, location, status, created_at) VALUES
(1, 1, 'Main Gate', 'main_gate', 'Front entrance on MG Road', 'active', NOW()),
(2, 1, 'Tower A Gate', 'tower_gate', 'Tower A lobby entrance', 'active', NOW()),
(3, 1, 'Parking Gate', 'parking_gate', 'Basement parking entrance', 'active', NOW())
ON DUPLICATE KEY UPDATE name=name;

-- 22. Emergency contacts
INSERT INTO tbl_emergency_contact (id, society_id, name, phone, type, is_active, created_at) VALUES
(1, 1, 'Police Control Room', '100', 'police', 1, NOW()),
(2, 1, 'Fire Brigade', '101', 'fire', 1, NOW()),
(3, 1, 'Ambulance', '102', 'ambulance', 1, NOW()),
(4, 1, 'Society Security Office', '9876543212', 'society_security', 1, NOW())
ON DUPLICATE KEY UPDATE name=name;

-- 23. Chat groups
INSERT INTO tbl_chat_group (id, society_id, name, type, created_by, is_active, created_at) VALUES
(1, 1, 'Green Valley General', 'society', 4, 1, NOW()),
(2, 1, 'Tower A Residents', 'tower', 1, 1, NOW())
ON DUPLICATE KEY UPDATE name=name;

-- 24. Chat members
INSERT INTO tbl_chat_member (id, group_id, user_id, role, joined_at) VALUES
(1, 1, 1, 'member', NOW()),
(2, 1, 2, 'member', NOW()),
(3, 1, 4, 'admin', NOW()),
(4, 2, 1, 'admin', NOW()),
(5, 2, 2, 'member', NOW())
ON DUPLICATE KEY UPDATE role=role;

-- 25. Polls
INSERT INTO tbl_poll (id, society_id, question, options_json, end_date, created_by, is_active, created_at) VALUES
(1, 1, 'Should we install CCTV cameras in parking area?', '["Yes, definitely","No, not needed","Need more information"]', DATE_ADD(NOW(), INTERVAL 7 DAY), 4, 1, NOW()),
(2, 1, 'Preferred time for Sunday yoga?', '["6:00 AM","7:00 AM","8:00 AM"]', DATE_ADD(NOW(), INTERVAL 5 DAY), 4, 1, NOW())
ON DUPLICATE KEY UPDATE question=question;

-- 26. Meetings
INSERT INTO tbl_meeting (id, society_id, title, meeting_type, meeting_date, venue, agenda, status, created_by, created_at) VALUES
(1, 1, 'Annual General Meeting 2026', 'agm', DATE_ADD(NOW(), INTERVAL 20 DAY), 'Clubhouse', 'Annual budget review, committee elections, maintenance discussion', 'scheduled', 4, NOW()),
(2, 1, 'Emergency: Water Supply Issue', 'emergency', DATE_ADD(NOW(), INTERVAL 2 DAY), 'Committee Room', 'Discuss alternative water supply arrangements', 'scheduled', 4, NOW())
ON DUPLICATE KEY UPDATE title=title;

-- 27. Packages
INSERT INTO tbl_package (id, society_id, flat_id, courier_name, tracking_number, description, received_by_guard, status, received_at) VALUES
(1, 1, 1, 'Amazon', 'AMZ12345678', 'Small parcel - Electronics', 3, 'received', NOW()),
(2, 1, 2, 'Flipkart', 'FLP98765432', 'Large box - Furniture', 3, 'received', NOW()),
(3, 1, 3, 'Delhivery', 'DEL55667788', 'Documents envelope', 3, 'collected', NOW())
ON DUPLICATE KEY UPDATE courier_name=courier_name;

-- 28. Pets
INSERT INTO tbl_pet (id, resident_id, name, species, breed, age_years, color, created_at) VALUES
(1, 1, 'Bruno', 'dog', 'Labrador', 3, 'Golden', NOW()),
(2, 2, 'Whiskers', 'cat', 'Persian', 2, 'White', NOW())
ON DUPLICATE KEY UPDATE name=name;

-- 29. Vendors
INSERT INTO tbl_vendor (id, society_id, name, company_name, phone, email, service_type, status, created_at) VALUES
(1, 1, 'Rajesh Pandey', 'Quick Fix Plumbing', '9123456780', 'quickfix@email.com', 'plumbing', 'active', NOW()),
(2, 1, 'Vikram Singh', 'Bright Electricals', '9123456781', 'bright@email.com', 'electrical', 'active', NOW()),
(3, 1, 'Meera Devi', 'Green Clean Services', '9123456782', 'greenclean@email.com', 'housekeeping', 'active', NOW())
ON DUPLICATE KEY UPDATE name=name;

-- 30. Expenses
INSERT INTO tbl_expense (id, society_id, category, title, amount, payment_mode, vendor_name, expense_date, recorded_by, created_at) VALUES
(1, 1, 'Maintenance', 'Lift Maintenance - March', 15000.00, 'bank_transfer', 'Otis Elevators', CURDATE(), 4, NOW()),
(2, 1, 'Landscaping', 'Garden Landscaping', 8000.00, 'cash', 'Green Thumb Services', DATE_SUB(CURDATE(), INTERVAL 5 DAY), 4, NOW()),
(3, 1, 'Security', 'Security Uniforms', 5000.00, 'upi', 'Uniform World', DATE_SUB(CURDATE(), INTERVAL 10 DAY), 4, NOW())
ON DUPLICATE KEY UPDATE title=title;

-- 31. Society documents
INSERT INTO tbl_society_document (id, society_id, title, category, file_path, uploaded_by, created_at) VALUES
(1, 1, 'Society Bylaws 2025', 'bylaws', '/uploads/documents/bylaws_2025.pdf', 4, NOW()),
(2, 1, 'Maintenance Rules', 'rules', '/uploads/documents/maint_rules.pdf', 4, NOW()),
(3, 1, 'AGM Minutes - Jan 2026', 'minutes', '/uploads/documents/agm_jan2026.pdf', 4, NOW())
ON DUPLICATE KEY UPDATE title=title;

-- 32. Family members
INSERT INTO tbl_family_member (id, resident_id, name, phone, relation, age, created_at) VALUES
(1, 1, 'Sneha Sharma', '9876543220', 'wife', 30, NOW()),
(2, 1, 'Arjun Sharma', NULL, 'son', 5, NOW()),
(3, 2, 'Rohan Patel', '9876543221', 'husband', 35, NOW())
ON DUPLICATE KEY UPDATE name=name;

-- 33. Vehicles
INSERT INTO tbl_vehicle (id, resident_id, vehicle_type, vehicle_number, model, color, created_at) VALUES
(1, 1, 'car', 'MH12AB1234', 'Hyundai Creta', 'White', NOW()),
(2, 1, 'bike', 'MH12CD5678', 'Honda Activa', 'Black', NOW()),
(3, 2, 'car', 'MH12EF9012', 'Maruti Swift', 'Red', NOW())
ON DUPLICATE KEY UPDATE vehicle_number=vehicle_number;

SELECT 'All seed data inserted successfully!' AS result;
