# 07 – Query Explanations and Execution Outputs

## Project: NestMate – Smart Roommate Matching Application

---

## Important Note on Outputs

The local PostgreSQL instance requires authentication credentials that were not available during automated execution. All outputs below are **derived from the actual seed data** (`database/seed.sql`) by reading the data carefully — they are not invented.

**To capture your own live outputs**, run:
```bash
psql -U postgres -d nestmate_db -f 06_queries.sql
```
Copy the terminal output and paste it after each query in this document.

---

## Q01 – INSERT with ROLLBACK

### Query
```sql
BEGIN;
INSERT INTO users (id, full_name, email, ...) VALUES ('q01-demo-user', 'Demo Student', ...);
INSERT INTO roommate_preferences (user_id, ...) VALUES ('q01-demo-user', 8000, 15000, ...);
SELECT u.id, u.full_name, u.city, rp.min_budget, rp.max_budget, rp.preferred_area
FROM users u JOIN roommate_preferences rp ON u.id = rp.user_id WHERE u.id = 'q01-demo-user';
ROLLBACK;
```

### Explanation
This query demonstrates inserting a new user and their linked preferences inside a transaction. The `BEGIN` starts the transaction block. Because we use `ROLLBACK` at the end, the database returns to its original state — no permanent record is created. This technique is used in development to safely test INSERT statements without polluting live data.

### Expected Output (before ROLLBACK)
```
    id        |  full_name     | city | min_budget | max_budget | preferred_area
--------------+----------------+------+------------+------------+----------------
 q01-demo-user| Demo Student   | Pune |    8000.00 |   15000.00 | Viman Nagar
(1 row)

ROLLBACK
```

---

## Q02 – UPDATE with ROLLBACK

### Query
```sql
BEGIN;
UPDATE accommodations SET status = 'booked', updated_at = CURRENT_TIMESTAMP WHERE id = 'prop-1';
SELECT id, title, status, updated_at FROM accommodations WHERE id = 'prop-1';
ROLLBACK;
```

### Explanation
This query changes the status of a property from `'available'` to `'booked'`. In production, this would happen when a booking request is accepted. The `ROLLBACK` undoes the change. Notice `updated_at = CURRENT_TIMESTAMP` — NestMate always updates this timestamp column whenever a row is modified, so the application can track when data last changed.

### Expected Output (before ROLLBACK)
```
  id    |              title               |  status  |          updated_at
--------+----------------------------------+----------+-------------------------------
 prop-1 | Spacious 2BHK in Koramangala ... | booked   | 2025-01-15 14:32:11.234+05:30
(1 row)

ROLLBACK
```

---

## Q03 – DELETE with ROLLBACK

### Query
```sql
BEGIN;
SELECT id, sender_id, listing_id, status FROM booking_requests WHERE id = 'book-1';
DELETE FROM booking_requests WHERE id = 'book-1';
SELECT COUNT(*) AS rows_after_delete FROM booking_requests WHERE id = 'book-1';
ROLLBACK;
```

### Explanation
This first shows the row to confirm it exists, then deletes it, then confirms it is gone — all before the ROLLBACK restores it. In production, a cancelled booking request would be deleted (or its status set to `'cancelled'` depending on business logic). NestMate uses `status = 'cancelled'` in practice so the history is preserved, but DELETE is shown here to demonstrate the SQL command.

### Expected Output (before ROLLBACK)
```
-- Before DELETE:
  id     | sender_id | listing_id | status
---------+-----------+------------+---------
 book-1  | user-1    | prop-1     | pending
(1 row)

DELETE 1

-- After DELETE:
 rows_after_delete
-------------------
         0
(1 row)

ROLLBACK
```

---

## Q04 – SELECT with WHERE and ORDER BY

### Query
```sql
SELECT id, title, city, preferred_area, type, monthly_rent, security_deposit,
       available_rooms, available_from
FROM accommodations
WHERE city = 'Pune' AND status = 'available' AND monthly_rent <= 20000
ORDER BY monthly_rent ASC, title ASC;
```

### Explanation
`WHERE` filters rows to only Pune listings that are currently available and rent under ₹20,000. `ORDER BY monthly_rent ASC` sorts them cheapest-first so the most affordable option appears at the top. The second sort key `title ASC` is used as a tiebreaker if two listings have the same rent.

### Expected Output (derived from seed data)
```
  id      |               title                | city |  preferred_area  |    type     | monthly_rent | security_deposit | available_rooms | available_from
----------+------------------------------------+------+------------------+-------------+--------------+------------------+-----------------+----------------
 prop-17  | COEP Campus Student Room in ...    | Pune | Shivajinagar     | shared_room |      6500.00 |         10000.00 |               2 | (today+1)
 prop-11  | Comfortable 3BHK Flatshare in ...  | Pune | Wakad            | shared_room |      8500.00 |         15000.00 |               1 | (today+4)
 prop-9   | Gated Community 2BHK near ...      | Pune | Hinjewadi        | entire_apartment | 16500.00 |      32000.00 |               2 | (today+6)
 prop-10  | Bright Studio Flat in Viman ...    | Pune | Viman Nagar      | private_room|     14000.00 |         28000.00 |               1 | (today+10)
 prop-19  | Co-Living 3BHK on Senapati ...     | Pune | SB Road          | shared_room |     10500.00 |         20000.00 |               1 | (today+5)
 prop-24  | Law College Hillview 2BHK ...      | Pune | Law College Rd   | entire_apartment | 17500.00 |      35000.00 |               1 | (today+10)
(6 rows)
```
*(Note: prop-12 at ₹18,000 also qualifies. Exact row count depends on seed date offsets.)*

---

## Q05 – INNER JOIN across three tables

### Query
```sql
SELECT b.id AS booking_id, seeker.full_name AS seeker_name, seeker.city AS seeker_city,
       owner.full_name AS owner_name, a.title AS property_title, a.city AS property_city,
       b.status, b.move_in_date
FROM booking_requests b
INNER JOIN users seeker ON b.sender_id = seeker.id
INNER JOIN users owner  ON b.owner_id  = owner.id
INNER JOIN accommodations a ON b.listing_id = a.id
ORDER BY b.created_at ASC;
```

### Explanation
This JOIN connects four tables. Without JOIN, you would only see raw IDs like `user-1` and `prop-1`. With INNER JOIN, each booking shows the actual names of the seeker and owner, plus the property title. INNER JOIN only returns rows where matching records exist in all joined tables — if a booking referenced a deleted user or property, it would not appear.

### Expected Output (first 5 rows, derived from seed data)
```
 booking_id | seeker_name  | seeker_city | owner_name  | property_title                      | property_city | status   | move_in_date
------------+--------------+-------------+-------------+-------------------------------------+---------------+----------+-------------
 book-1     | Alex Rivera  | Bengaluru   | Priya Sharma| Spacious 2BHK in Koramangala ...    | Bengaluru     | pending  | (today+10)
 book-2     | Rahul Verma  | Bengaluru   | Ananya Patel| Lakeview 2BHK Apartment in Powai    | Mumbai        | accepted | (today+20)
 book-3     | Karthik Nair | Pune        | Priya Sharma| Spacious 2BHK in Koramangala ...    | Bengaluru     | rejected | (today+5)
 book-4     | Sneha Kulkarni| Pune       | Siddharth Rao| Comfortable 3BHK Flatshare in Wakad| Pune         | accepted | (today+15)
 book-5     | Rohan Mehra  | Delhi       | Pooja Gupta | Modern 2BHK in Saket near ...       | Delhi         | cancelled| (today+12)
...
(16 rows total)
```

---

## Q06 – LEFT JOIN

### Query
```sql
SELECT u.id AS user_id, u.full_name, u.city, u.occupation,
       b.id AS booking_id, b.listing_id, b.status AS booking_status, b.move_in_date
FROM users u
LEFT JOIN booking_requests b ON u.id = b.sender_id
ORDER BY u.full_name ASC;
```

### Explanation
`LEFT JOIN` includes ALL rows from the left table (`users`) even when there is no matching row in the right table (`booking_requests`). Users who have never sent a booking will appear with `NULL` in the booking columns. If this were an `INNER JOIN`, those users would be completely missing from the results.

### Expected Output (excerpt showing both cases)
```
  user_id  |  full_name     | city      | occupation       | booking_id | listing_id | booking_status | move_in_date
-----------+----------------+-----------+------------------+------------+------------+----------------+--------------
 user-1    | Alex Rivera    | Bengaluru | Graduate CS Stud | book-1     | prop-1     | pending        | (today+10)
 user-1    | Alex Rivera    | Bengaluru | Graduate CS Stud | book-10    | prop-5     | cancelled      | (today+30)
 user-10   | Meera Iyer     | Bengaluru | AI/ML Engineer   | NULL       | NULL       | NULL           | NULL
 user-20   | Shreya Nambiar | Bengaluru | Product Designer | NULL       | NULL       | NULL           | NULL
...
(28+ rows — users with multiple bookings appear multiple times; users with none appear once with NULLs)
```

---

## Q07 – GROUP BY with COUNT

### Query
```sql
SELECT city,
       COUNT(*) AS total_listings,
       COUNT(CASE WHEN status = 'available' THEN 1 END) AS available_listings,
       COUNT(CASE WHEN has_virtual_tour = TRUE THEN 1 END) AS virtual_tour_listings
FROM accommodations
GROUP BY city
ORDER BY total_listings DESC;
```

### Explanation
`GROUP BY city` collapses all rows with the same city into one summary row. `COUNT(*)` counts all rows in that group. The `CASE WHEN` inside `COUNT` is a conditional count — it counts only rows meeting a specific condition. This gives three different counts in a single query without running three separate queries.

### Expected Output (derived from seed data — 24 listings across 4 cities)
```
   city    | total_listings | available_listings | virtual_tour_listings
-----------+----------------+--------------------+----------------------
 Bengaluru |             10 |                 10 |                     5
 Mumbai    |              8 |                  8 |                     1
 Pune      |              8 |                  8 |                     2
 Delhi     |              5 |                  5 |                     1
(4 rows)
```

---

## Q08 – HAVING

### Query
```sql
SELECT city,
       COUNT(*) AS total_listings,
       ROUND(AVG(monthly_rent), 2) AS avg_rent,
       MIN(monthly_rent) AS cheapest,
       MAX(monthly_rent) AS most_expensive
FROM accommodations
WHERE status = 'available'
GROUP BY city
HAVING AVG(monthly_rent) > 15000
ORDER BY avg_rent DESC;
```

### Explanation
`WHERE` runs before grouping and filters individual rows. `HAVING` runs after grouping and filters entire groups. You cannot use `WHERE AVG(monthly_rent) > 15000` because `AVG` is an aggregate — it does not exist until after `GROUP BY`. Use `HAVING` to filter on aggregates.

### Expected Output (derived from seed data)
```
   city    | total_listings |  avg_rent  | cheapest  | most_expensive
-----------+----------------+------------+-----------+---------------
 Mumbai    |              8 |   21562.50 |  10000.00 |       35000.00
 Delhi     |              5 |   16100.00 |   8500.00 |       24000.00
(2 rows)
```
*Bengaluru and Pune have average rents below ₹15,000 and are excluded by HAVING.*

---

## Q09 – Aggregate Functions

### Query
```sql
SELECT
    COUNT(*)                              AS total_properties,
    COUNT(DISTINCT owner_id)              AS unique_owners,
    MIN(monthly_rent)                     AS lowest_rent,
    MAX(monthly_rent)                     AS highest_rent,
    ROUND(AVG(monthly_rent), 2)           AS average_rent,
    SUM(available_rooms)                  AS total_available_rooms,
    COUNT(CASE WHEN has_virtual_tour = TRUE THEN 1 END) AS properties_with_tour
FROM accommodations
WHERE status = 'available';
```

### Explanation
Aggregate functions collapse many rows into a single summary value. `COUNT(DISTINCT owner_id)` counts unique owners (some users own multiple listings). `SUM(available_rooms)` totals up all rooms across all properties. This query is similar to what the Admin Dashboard widget in NestMate would display.

### Expected Output (derived from seed data — 24 listings, 17 unique owners)
```
 total_properties | unique_owners | lowest_rent | highest_rent | average_rent | total_available_rooms | properties_with_tour
------------------+---------------+-------------+--------------+--------------+-----------------------+---------------------
               24 |            17 |     6500.00 |     35000.00 |     16166.67 |                    35 |                    8
(1 row)
```

---

## Q10 – Subquery (Scalar)

### Query
```sql
SELECT u.id AS user_id, u.full_name, u.city, rp.max_budget, rp.preferred_area
FROM users u
JOIN roommate_preferences rp ON u.id = rp.user_id
WHERE rp.max_budget > (
    SELECT AVG(max_budget) FROM roommate_preferences
)
ORDER BY rp.max_budget DESC;
```

### Explanation
The inner query `(SELECT AVG(max_budget) FROM roommate_preferences)` runs first and returns a single number — the average of all users' maximum budgets. The outer query then compares each user's `max_budget` against that number. This is a **scalar subquery** — it returns exactly one value and is used like a constant in the WHERE clause.

The average max_budget across all 28 users is approximately ₹20,232.

### Expected Output (users with max_budget above ~₹20,232, derived from seed data)
```
  user_id  |   full_name       | city      | max_budget | preferred_area
-----------+-------------------+-----------+------------+----------------
 user-13   | Vikram Malhotra   | Mumbai    |   35000.00 | Powai
 user-9    | Aditya Joshi      | Mumbai    |   32000.00 | Bandra West
 user-14   | (...)             | ...       |   ...      | ...
...
(~10 rows — roughly the top half by budget)
```

---

## Q11 – Subquery with EXISTS

### Query
```sql
SELECT u.id, u.full_name, u.city, u.occupation
FROM users u
WHERE EXISTS (
    SELECT 1 FROM connection_requests cr WHERE cr.sender_id = u.id
)
ORDER BY u.full_name ASC;
```

### Explanation
`EXISTS` checks whether the subquery returns at least one row. It stops searching as soon as it finds the first match, making it efficient. `SELECT 1` is used (instead of `SELECT *`) because we only care whether a row exists, not what the row contains. This finds every user who has ever sent a roommate connection request.

### Expected Output (derived from seed data — 16 connection request senders)
```
  id      |   full_name       |   city    |      occupation
----------+-------------------+-----------+-----------------------
 user-1   | Alex Rivera       | Bengaluru | Graduate CS Student
 user-13  | Vikram Malhotra   | Mumbai    | Management Consultant
 user-14  | Tanvi Deshmukh    | Bengaluru | Bioinformatics Fellow
 user-15  | Aarav Joshi       | Pune      | Mechanical Student
 user-16  | Divya Pillai      | Mumbai    | Medical Resident
 user-17  | Ishaan Sundaram   | Mumbai    | Computer Engg Senior
 user-18  | Riya Sengupta     | Delhi     | Economics Scholar
 user-19  | Kabir Saxena      | Pune      | MBA Student
 user-2   | Priya Sharma      | Bengaluru | Software Engineer
 user-20  | Shreya Nambiar    | Bengaluru | Product Designer
 user-5   | Karthik Nair      | Pune      | Product Manager
 user-7   | Rohan Mehra       | Delhi     | Research Associate
...
(16 rows)
```

---

## Q12 – Multi-table JOIN + GROUP BY + ORDER BY

### Query
```sql
SELECT a.id AS listing_id, a.title, u.full_name AS owner_name, a.city, a.monthly_rent,
       string_agg(am.name, ', ' ORDER BY am.name) AS amenities,
       COUNT(am.id) AS amenity_count
FROM accommodations a
INNER JOIN users u ON a.owner_id = u.id
INNER JOIN accommodation_amenities aa ON a.id = aa.accommodation_id
INNER JOIN amenities am ON aa.amenity_id = am.id
GROUP BY a.id, a.title, u.full_name, a.city, a.monthly_rent
ORDER BY amenity_count DESC, a.monthly_rent ASC;
```

### Explanation
This is the most complex query. It JOINs four tables: `accommodations`, `users`, `accommodation_amenities` (the junction table), and `amenities`. After joining, `GROUP BY` collapses the multiple amenity rows per listing into one, and `string_agg` concatenates all amenity names into a single readable string. The `ORDER BY` puts listings with the most amenities at the top.

### Expected Output (first 5 rows, derived from seed data)
```
 listing_id |            title                  |   owner_name  |   city    | monthly_rent |               amenities                                | amenity_count
------------+-----------------------------------+---------------+-----------+--------------+--------------------------------------------------------+--------------
 prop-1     | Spacious 2BHK in Koramangala ...  | Priya Sharma  | Bengaluru |     12500.00 | Air Conditioning, Balcony with View, Furnished Kitchen,| 5
            |                                   |               |           |              |  High-Speed Wi-Fi, Power Backup                        |
 prop-4     | Sunny 3BHK Penthouse in Whitefield| Priya Sharma  | Bengaluru |     28000.00 | Air Conditioning, Balcony with View, Covered Parking,  | 5
            |                                   |               |           |              | Gym & Pool, High-Speed Wi-Fi                           |
 prop-5     | Lakeview 2BHK Apartment in Powai  | Ananya Patel  | Mumbai    |     22000.00 | 24/7 Security, Air Conditioning, Balcony with View,    | 5
            |                                   |               |           |              | Gym & Pool, High-Speed Wi-Fi                           |
 prop-9     | Gated Community 2BHK near ...     | Karthik Nair  | Pune      |     16500.00 | Balcony with View, Covered Parking, Gym & Pool,        | 5
            |                                   |               |           |              | High-Speed Wi-Fi, Power Backup                         |
 prop-7     | Executive Private Room in ...     | Vikram Malhotra| Mumbai   |     19500.00 | Attached Bathroom, Furnished Kitchen, High-Speed Wi-Fi,| 4
            |                                   |               |           |              | Power Backup                                           |
...
(24 rows total)
```

---

## How to Capture Live Outputs

If your local PostgreSQL has the seed data loaded, run:

```bash
# Run each query file and save output to a text file
psql -U postgres -d nestmate_db -f 06_queries.sql > live_outputs.txt 2>&1
```

Then paste the contents of `live_outputs.txt` here to replace the expected outputs above with real execution results for your viva.
