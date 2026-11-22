-- ============================================================================
-- NestMate DE Submission – 10 Meaningful SQL Queries
-- ============================================================================
-- All queries are read-only SELECT statements that run against the
-- seeded NestMate database (database/seed.sql must be loaded first).
--
-- To run all queries:
--   psql -U postgres -d nestmate_db -f 06_queries.sql
--
-- Concepts demonstrated:
--   Q01 – INSERT (inside transaction with ROLLBACK)
--   Q02 – UPDATE (inside transaction with ROLLBACK)
--   Q03 – DELETE (inside transaction with ROLLBACK)
--   Q04 – SELECT with WHERE and ORDER BY
--   Q05 – INNER JOIN across three tables
--   Q06 – LEFT JOIN (shows users with no bookings)
--   Q07 – GROUP BY with COUNT aggregate
--   Q08 – HAVING to filter groups
--   Q09 – Aggregate functions (MIN, MAX, AVG, SUM)
--   Q10 – Subquery (find users with above-average budget)
--   Q11 – Subquery with EXISTS (users who have sent connection requests)
--   Q12 – GROUP BY + JOIN + ORDER BY (amenities per city)
-- ============================================================================


-- ============================================================================
-- Q01 – INSERT  (Wrapped in transaction; ROLLBACK prevents permanent changes)
-- Goal: Register a new user and their roommate preferences.
-- ============================================================================
BEGIN;

INSERT INTO users (id, full_name, email, password_hash, account_status, auth_version,
                   occupation, city, bio, phone)
VALUES (
  'q01-demo-user',
  'Demo Student',
  'demo.q01@nestmate.test',
  '$2b$10$YsJHrdgZM63BTQgWuXfy3e0UeDfrclt/QBH./JVDSbvUJa0f7msOW',
  'active', 0,
  'Engineering Student', 'Pune',
  'Demo INSERT query for DE submission.',
  '+91 90000 99999'
);

INSERT INTO roommate_preferences (user_id, min_budget, max_budget, preferred_area,
                                   sleep_schedule, food_habits, cleanliness,
                                   smoking, drinking, pets)
VALUES (
  'q01-demo-user',
  8000, 15000, 'Viman Nagar', 'early', 'vegetarian', 'high', 'no', 'never', 'none'
);

-- Confirm insert
SELECT u.id, u.full_name, u.city, rp.min_budget, rp.max_budget, rp.preferred_area
FROM users u
JOIN roommate_preferences rp ON u.id = rp.user_id
WHERE u.id = 'q01-demo-user';

ROLLBACK;
-- ✓ User and preferences inserted, then rolled back. No permanent change.


-- ============================================================================
-- Q02 – UPDATE  (Wrapped in transaction; ROLLBACK prevents permanent changes)
-- Goal: Mark a property as booked after a request is accepted.
-- ============================================================================
BEGIN;

UPDATE accommodations
SET status = 'booked', updated_at = CURRENT_TIMESTAMP
WHERE id = 'prop-1';

-- Confirm before rollback
SELECT id, title, status, updated_at FROM accommodations WHERE id = 'prop-1';

ROLLBACK;
-- ✓ Status updated to 'booked', then restored to original. No permanent change.


-- ============================================================================
-- Q03 – DELETE  (Wrapped in transaction; ROLLBACK prevents permanent changes)
-- Goal: Cancel and remove a pending booking request.
-- ============================================================================
BEGIN;

-- First check what we are about to delete
SELECT id, sender_id, listing_id, status FROM booking_requests WHERE id = 'book-1';

DELETE FROM booking_requests WHERE id = 'book-1';

-- Confirm deletion
SELECT COUNT(*) AS rows_after_delete FROM booking_requests WHERE id = 'book-1';

ROLLBACK;
-- ✓ Row deleted and confirmed, then restored. No permanent change.


-- ============================================================================
-- Q04 – SELECT with WHERE and ORDER BY
-- Goal: Find all available accommodations in Pune under ₹20,000 rent,
--       sorted from cheapest to most expensive.
-- ============================================================================
SELECT
    id               AS listing_id,
    title,
    city,
    preferred_area,
    type,
    monthly_rent,
    security_deposit,
    available_rooms,
    available_from
FROM accommodations
WHERE city = 'Pune'
  AND status = 'available'
  AND monthly_rent <= 20000
ORDER BY monthly_rent ASC, title ASC;
-- Expected: Multiple Pune listings at ≤₹20k (e.g., prop-17 at ₹6,500 to prop-10 at ₹14,000)


-- ============================================================================
-- Q05 – INNER JOIN across three tables
-- Goal: Show each booking request with the seeker's name, owner's name,
--       and the property title.
-- ============================================================================
SELECT
    b.id               AS booking_id,
    seeker.full_name   AS seeker_name,
    seeker.city        AS seeker_city,
    owner.full_name    AS owner_name,
    a.title            AS property_title,
    a.city             AS property_city,
    b.status,
    b.move_in_date
FROM booking_requests b
INNER JOIN users   seeker ON b.sender_id  = seeker.id
INNER JOIN users   owner  ON b.owner_id   = owner.id
INNER JOIN accommodations a ON b.listing_id = a.id
ORDER BY b.created_at ASC;
-- Expected: 16 rows, each with human-readable names instead of raw IDs.


-- ============================================================================
-- Q06 – LEFT JOIN
-- Goal: Show all users and their most recent booking status.
--       Users who have never sent a booking should still appear (NULL values).
-- ============================================================================
SELECT
    u.id              AS user_id,
    u.full_name,
    u.city,
    u.occupation,
    b.id              AS booking_id,
    b.listing_id,
    b.status          AS booking_status,
    b.move_in_date
FROM users u
LEFT JOIN booking_requests b ON u.id = b.sender_id
ORDER BY u.full_name ASC;
-- Expected: All 28 users appear. Users with no bookings show NULL in booking columns.


-- ============================================================================
-- Q07 – GROUP BY with COUNT aggregate
-- Goal: Count how many accommodation listings exist per city.
-- ============================================================================
SELECT
    city,
    COUNT(*) AS total_listings,
    COUNT(CASE WHEN status = 'available' THEN 1 END) AS available_listings,
    COUNT(CASE WHEN has_virtual_tour = TRUE THEN 1 END) AS virtual_tour_listings
FROM accommodations
GROUP BY city
ORDER BY total_listings DESC;
-- Expected: 4-5 cities (Bengaluru, Mumbai, Pune, Delhi) with their listing counts.


-- ============================================================================
-- Q08 – HAVING (Filter groups, not individual rows)
-- Goal: Find cities where the average monthly rent is above ₹15,000.
--       HAVING filters the results after GROUP BY is applied.
-- ============================================================================
SELECT
    city,
    COUNT(*)                        AS total_listings,
    ROUND(AVG(monthly_rent), 2)     AS avg_rent,
    MIN(monthly_rent)               AS cheapest,
    MAX(monthly_rent)               AS most_expensive
FROM accommodations
WHERE status = 'available'
GROUP BY city
HAVING AVG(monthly_rent) > 15000
ORDER BY avg_rent DESC;
-- Expected: Cities like Mumbai and Delhi (high-rent markets) should appear.
-- Cities where average rent ≤ ₹15,000 are excluded by HAVING.


-- ============================================================================
-- Q09 – Aggregate Functions (MIN, MAX, AVG, SUM, COUNT)
-- Goal: Show overall statistics for the accommodation listings in NestMate.
-- ============================================================================
SELECT
    COUNT(*)                             AS total_properties,
    COUNT(DISTINCT owner_id)             AS unique_owners,
    MIN(monthly_rent)                    AS lowest_rent,
    MAX(monthly_rent)                    AS highest_rent,
    ROUND(AVG(monthly_rent), 2)          AS average_rent,
    SUM(available_rooms)                 AS total_available_rooms,
    COUNT(CASE WHEN has_virtual_tour = TRUE THEN 1 END) AS properties_with_tour
FROM accommodations
WHERE status = 'available';
-- Expected: Single summary row covering all 24 listings.


-- ============================================================================
-- Q10 – Subquery (Scalar Subquery in WHERE)
-- Goal: Find users whose maximum budget is above the average max_budget
--       of all users. These are the higher-spending seekers.
-- ============================================================================
SELECT
    u.id              AS user_id,
    u.full_name,
    u.city,
    rp.max_budget,
    rp.preferred_area
FROM users u
JOIN roommate_preferences rp ON u.id = rp.user_id
WHERE rp.max_budget > (
    SELECT AVG(max_budget)
    FROM roommate_preferences
)
ORDER BY rp.max_budget DESC;
-- The subquery calculates the average max_budget across all 28 users.
-- The outer query returns only those whose budget is above that average.
-- Expected: Users like Vikram (₹35k), Aditya (₹32k), Pooja (₹21k) etc.


-- ============================================================================
-- Q11 – Subquery with EXISTS
-- Goal: Find all users who have sent at least one connection (match) request.
-- ============================================================================
SELECT
    u.id,
    u.full_name,
    u.city,
    u.occupation
FROM users u
WHERE EXISTS (
    SELECT 1
    FROM connection_requests cr
    WHERE cr.sender_id = u.id
)
ORDER BY u.full_name ASC;
-- EXISTS returns TRUE as soon as it finds any matching row.
-- This is faster than COUNT(*) > 0 for large tables.
-- Expected: ~16 users who appear as senders in connection_requests.


-- ============================================================================
-- Q12 – Multi-table JOIN + GROUP BY + ORDER BY
-- Goal: For each accommodation, show the property title, owner, city,
--       rent, and a comma-separated list of its amenities.
-- ============================================================================
SELECT
    a.id                                               AS listing_id,
    a.title,
    u.full_name                                        AS owner_name,
    a.city,
    a.monthly_rent,
    string_agg(am.name, ', ' ORDER BY am.name)         AS amenities,
    COUNT(am.id)                                       AS amenity_count
FROM accommodations a
INNER JOIN users u ON a.owner_id = u.id
INNER JOIN accommodation_amenities aa ON a.id = aa.accommodation_id
INNER JOIN amenities am ON aa.amenity_id = am.id
GROUP BY a.id, a.title, u.full_name, a.city, a.monthly_rent
ORDER BY amenity_count DESC, a.monthly_rent ASC;
-- Expected: 24 rows. Properties with 5 amenities (like prop-1, prop-4, prop-5)
-- appear at the top. string_agg concatenates amenity names into one column.
