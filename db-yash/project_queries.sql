-- NestMate business operations. Run after schema.sql and sample_data.sql.
-- Q1-Q3 and Q10 are demonstrations: transaction rollback preserves the seed.

-- Q1 INSERT: create a demo seeker (returned row proves insert).
BEGIN;
INSERT INTO users (id, full_name, email, password_hash, occupation, city)
VALUES ('de-yash-demo', 'DE Demo User', 'de-yash-demo@example.test', 'demo-only-hash', 'Student', 'Pune')
RETURNING id, full_name, city;
-- Expected: 1 row: de-yash-demo | DE Demo User | Pune

-- Q2 UPDATE: edit that seeker's bio and show the changed value.
UPDATE users SET bio = 'Looking for a quiet shared flat.', updated_at = CURRENT_TIMESTAMP
WHERE id = 'de-yash-demo'
RETURNING id, bio;
-- Expected: 1 row with the updated bio.

-- Q3 DELETE: remove the temporary user (no other row references it).
DELETE FROM users WHERE id = 'de-yash-demo' RETURNING id;
-- Expected: 1 row: de-yash-demo
ROLLBACK;
-- Expected: the temporary insert/update/delete are all undone.

-- Q4 SELECT with filtering and sorting: affordable available Pune listings.
SELECT id, title, preferred_area, monthly_rent
FROM accommodations
WHERE city = 'Pune' AND status = 'available' AND monthly_rent <= 20000
ORDER BY monthly_rent, title
LIMIT 5;
-- Expected: up to 5 matching seeded listings, lowest rent first.

-- Q5 JOIN: listing owner and available room count for available places.
SELECT a.id, a.title, u.full_name AS host, a.available_rooms
FROM accommodations a JOIN users u ON u.id = a.owner_id
WHERE a.status = 'available'
ORDER BY a.city, a.monthly_rent
LIMIT 5;
-- Expected: up to 5 rows; each host name is resolved from users, not duplicated.

-- Q6 Aggregate: average and range of available rents by city.
SELECT city, COUNT(*) AS listings, MIN(monthly_rent) AS min_rent,
       ROUND(AVG(monthly_rent), 2) AS avg_rent, MAX(monthly_rent) AS max_rent
FROM accommodations WHERE status = 'available'
GROUP BY city ORDER BY listings DESC, city;
-- Expected: one row per city with available seeded listings.

-- Q7 GROUP BY + HAVING: cities with at least three available choices.
SELECT city, COUNT(*) AS listing_count
FROM accommodations WHERE status = 'available'
GROUP BY city HAVING COUNT(*) >= 3 ORDER BY listing_count DESC, city;
-- Expected: only cities whose available inventory is 3 or more.

-- Q8 Subquery: available properties whose rent is below the overall available average.
SELECT id, title, city, monthly_rent
FROM accommodations
WHERE status = 'available'
  AND monthly_rent < (SELECT AVG(monthly_rent) FROM accommodations WHERE status = 'available')
ORDER BY monthly_rent, city
LIMIT 10;
-- Expected: up to 10 below-average available properties.

-- Q9 Use-case report: show pending applications with listing and seeker names.
SELECT b.id AS booking_id, seeker.full_name AS seeker, a.title,
       b.move_in_date, b.status
FROM booking_requests b
JOIN users seeker ON seeker.id = b.sender_id
JOIN accommodations a ON a.id = b.listing_id
WHERE b.status = 'pending'
ORDER BY b.move_in_date, b.id
LIMIT 10;
-- Expected: up to 10 pending seeded applications with readable names/listings.

-- Q10 Transactional booking approval demonstration. Lock listing and request,
-- check availability, tentatively accept and decrement one room, then rollback.
BEGIN;
SELECT id, available_rooms, status FROM accommodations WHERE id = 'prop-1' FOR UPDATE;
SELECT id, status FROM booking_requests WHERE id = 'book-1' FOR UPDATE;
UPDATE booking_requests SET status = 'accepted', updated_at = CURRENT_TIMESTAMP
WHERE id = 'book-1' AND status = 'pending'
RETURNING id, status;
UPDATE accommodations SET available_rooms = available_rooms - 1,
       status = CASE WHEN available_rooms - 1 = 0 THEN 'booked' ELSE status END,
       updated_at = CURRENT_TIMESTAMP
WHERE id = 'prop-1' AND available_rooms > 0
RETURNING id, available_rooms, status;
ROLLBACK;
-- Expected: row locks acquired; booking status returns accepted and availability
-- decreases by one inside the transaction; final rollback restores both rows.
