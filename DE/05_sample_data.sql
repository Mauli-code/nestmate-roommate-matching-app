-- ============================================================================
-- NestMate DE Submission – Sample Data (Safe Demo Records)
-- ============================================================================
-- These INSERT statements use safe fictional demo records with clearly
-- labelled test IDs (prefix 'de-'). They are wrapped in a transaction
-- with ROLLBACK so they do NOT permanently modify your database.
--
-- To run against your local database:
--   psql -U postgres -d nestmate_db -f 05_sample_data.sql
--
-- The script will show the inserted rows, then ROLLBACK all changes.
-- Your actual data will not be touched.
-- ============================================================================

BEGIN;

-- ─────────────────────────────────────────────────────────────────────────────
-- STEP 1: Insert 4 demo users
-- Password for all demo users is 'demo1234' (bcrypt hash below)
-- ─────────────────────────────────────────────────────────────────────────────
INSERT INTO users (id, full_name, email, password_hash, account_status, auth_version, occupation, city, bio, phone)
VALUES
  ('de-user-1', 'Aryan Mehta',   'aryan.demo@nestmate.test',  '$2b$10$YsJHrdgZM63BTQgWuXfy3e0UeDfrclt/QBH./JVDSbvUJa0f7msOW', 'active', 0, 'Software Engineer',   'Pune',      'Demo user for DE submission. Final year BE Computer Science.', '+91 90000 00001'),
  ('de-user-2', 'Riya Desai',    'riya.demo@nestmate.test',   '$2b$10$YsJHrdgZM63BTQgWuXfy3e0UeDfrclt/QBH./JVDSbvUJa0f7msOW', 'active', 0, 'MBA Student',         'Pune',      'Demo user for DE submission. SIBM first year MBA.',           '+91 90000 00002'),
  ('de-user-3', 'Kunal Bhosale', 'kunal.demo@nestmate.test',  '$2b$10$YsJHrdgZM63BTQgWuXfy3e0UeDfrclt/QBH./JVDSbvUJa0f7msOW', 'active', 0, 'Data Science Intern', 'Mumbai',    'Demo user for DE submission. VJTI final year.',               '+91 90000 00003'),
  ('de-user-4', 'Sneha Patil',   'sneha.demo@nestmate.test',  '$2b$10$YsJHrdgZM63BTQgWuXfy3e0UeDfrclt/QBH./JVDSbvUJa0f7msOW', 'active', 0, 'UI Designer',         'Bengaluru', 'Demo user for DE submission. IIIT-B postgraduate.',           '+91 90000 00004');

-- Verify users were inserted
SELECT id, full_name, email, city, occupation FROM users WHERE id LIKE 'de-%';

-- ─────────────────────────────────────────────────────────────────────────────
-- STEP 2: Insert roommate preferences for each demo user
-- ─────────────────────────────────────────────────────────────────────────────
INSERT INTO roommate_preferences (user_id, min_budget, max_budget, preferred_area, sleep_schedule, food_habits, cleanliness, smoking, drinking, pets)
VALUES
  ('de-user-1', 8000,  16000, 'Viman Nagar', 'early',    'vegetarian',     'high',     'no',    'never',    'none'),
  ('de-user-2', 10000, 20000, 'SB Road',     'flexible', 'any',            'moderate', 'no',    'socially', 'none'),
  ('de-user-3', 12000, 22000, 'Powai',       'night',    'non-vegetarian', 'moderate', 'no',    'socially', 'none'),
  ('de-user-4', 9000,  17000, 'Koramangala', 'early',    'vegetarian',     'high',     'never', 'never',    'cat');

-- Verify preferences
SELECT rp.user_id, u.full_name, rp.min_budget, rp.max_budget, rp.preferred_area, rp.sleep_schedule
FROM roommate_preferences rp
JOIN users u ON rp.user_id = u.id
WHERE rp.user_id LIKE 'de-%';

-- ─────────────────────────────────────────────────────────────────────────────
-- STEP 3: Insert 2 demo accommodation listings
-- ─────────────────────────────────────────────────────────────────────────────
INSERT INTO accommodations (id, owner_id, title, description, city, preferred_area, type, monthly_rent, security_deposit, available_rooms, available_from, status, photo_urls, has_virtual_tour)
VALUES
  ('de-prop-1', 'de-user-1', 'Demo 2BHK near Viman Nagar',
   'Sample property for DE submission. Bright 2BHK with high-speed Wi-Fi, power backup, and modular kitchen.',
   'Pune', 'Viman Nagar', 'shared_room', 13000, 26000, 1, CURRENT_DATE + INTERVAL '7 days', 'available',
   ARRAY['https://images.unsplash.com/photo-1522708323590-d24dbb6b0267'], FALSE),

  ('de-prop-2', 'de-user-3', 'Demo PG Room in Powai',
   'Sample PG room for DE submission. Single occupancy with attached bathroom, 24/7 security.',
   'Mumbai', 'Powai', 'pg', 10000, 15000, 1, CURRENT_DATE + INTERVAL '5 days', 'available',
   ARRAY['https://images.unsplash.com/photo-1560448204-e02f11c3d0e2'], FALSE);

-- Verify listings
SELECT id, title, city, preferred_area, type, monthly_rent, status
FROM accommodations WHERE id LIKE 'de-%';

-- ─────────────────────────────────────────────────────────────────────────────
-- STEP 4: Link demo properties to existing amenities
-- ─────────────────────────────────────────────────────────────────────────────
INSERT INTO accommodation_amenities (accommodation_id, amenity_id)
SELECT 'de-prop-1', id FROM amenities WHERE name IN ('High-Speed Wi-Fi', 'Power Backup', 'Furnished Kitchen');

INSERT INTO accommodation_amenities (accommodation_id, amenity_id)
SELECT 'de-prop-2', id FROM amenities WHERE name IN ('High-Speed Wi-Fi', 'Attached Bathroom', '24/7 Security');

-- Verify amenity links
SELECT aa.accommodation_id, am.name AS amenity
FROM accommodation_amenities aa
JOIN amenities am ON aa.amenity_id = am.id
WHERE aa.accommodation_id LIKE 'de-%'
ORDER BY aa.accommodation_id, am.name;

-- ─────────────────────────────────────────────────────────────────────────────
-- STEP 5: Insert a booking request (de-user-2 books de-prop-1)
-- ─────────────────────────────────────────────────────────────────────────────
INSERT INTO booking_requests (id, sender_id, owner_id, listing_id, status, move_in_date, message)
VALUES (
  'de-book-1', 'de-user-2', 'de-user-1', 'de-prop-1', 'pending',
  CURRENT_DATE + INTERVAL '10 days',
  'Hi Aryan! I am interested in the Viman Nagar flat. Can we arrange a visit this weekend?'
);

-- Verify booking
SELECT b.id, u_s.full_name AS seeker, u_o.full_name AS owner, a.title, b.status, b.move_in_date
FROM booking_requests b
JOIN users u_s ON b.sender_id = u_s.id
JOIN users u_o ON b.owner_id = u_o.id
JOIN accommodations a ON b.listing_id = a.id
WHERE b.id LIKE 'de-%';

-- ─────────────────────────────────────────────────────────────────────────────
-- STEP 6: Insert a connection request (de-user-4 sends roommate request to de-user-2)
-- ─────────────────────────────────────────────────────────────────────────────
INSERT INTO connection_requests (id, sender_id, receiver_id, status)
VALUES ('de-conn-1', 'de-user-2', 'de-user-4', 'pending');

-- Verify connection
SELECT cr.id, u1.full_name AS sender, u2.full_name AS receiver, cr.status
FROM connection_requests cr
JOIN users u1 ON cr.sender_id = u1.id
JOIN users u2 ON cr.receiver_id = u2.id
WHERE cr.id LIKE 'de-%';

-- ─────────────────────────────────────────────────────────────────────────────
-- STEP 7: Demonstrate an UPDATE – Accept the booking request
-- ─────────────────────────────────────────────────────────────────────────────
UPDATE booking_requests
SET status = 'accepted', updated_at = CURRENT_TIMESTAMP
WHERE id = 'de-book-1';

-- Verify update
SELECT id, status, updated_at FROM booking_requests WHERE id = 'de-book-1';

-- ─────────────────────────────────────────────────────────────────────────────
-- STEP 8: Demonstrate a DELETE – Remove the demo connection request
-- ─────────────────────────────────────────────────────────────────────────────
DELETE FROM connection_requests WHERE id = 'de-conn-1';

-- Verify deletion (should return 0 rows)
SELECT COUNT(*) AS remaining FROM connection_requests WHERE id = 'de-conn-1';

-- ─────────────────────────────────────────────────────────────────────────────
-- ROLLBACK: Undo all demo inserts and modifications
-- ─────────────────────────────────────────────────────────────────────────────
-- This ensures zero permanent changes to the database.
ROLLBACK;

-- Confirm rollback: should return 0 rows
SELECT COUNT(*) AS demo_rows_removed FROM users WHERE id LIKE 'de-%';
