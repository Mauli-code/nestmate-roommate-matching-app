# 03 – Normalization Documentation (1NF, 2NF, 3NF)

## Project: NestMate – Smart Roommate Matching Application

---

## What is Normalization?

Normalization is the process of organizing a database to reduce data duplication and prevent update anomalies. We follow three levels: First Normal Form (1NF), Second Normal Form (2NF), and Third Normal Form (3NF). Each level adds more restrictions on how data may be structured.

---

## Example: Designing the Roommate Matching Schema Step by Step

We will walk through how the main tables were designed by starting with a flat, un-normalized idea and progressively refining it.

---

## Stage 0: Un-Normalized (Before Any Rules)

Imagine we start with one giant table storing everything about a user, their preferences, and their listed properties:

```
UserListings (Hypothetical)
──────────────────────────────────────────────────────────────────────
user_id | user_name  | email          | city       | preferences              | prop_ids          | prop_titles               | prop_rents       | amenities_per_prop
──────────────────────────────────────────────────────────────────────
user-1  | Alex Rivera| alex@ex.com    | Bengaluru  | early,veg,high,no,never  | prop-1, prop-5    | Koramangala 2BHK, Powai   | 12500, 22000     | WiFi+AC, WiFi+Gym+Pool
user-2  | Priya Sharma| priya@ex.com  | Bengaluru  | early,veg,high,no,social | prop-2            | Indiranagar Studio        | 18500            | WiFi+AC+Kitchen
```

**Problems with this design:**
- `prop_ids`, `prop_titles`, `prop_rents`, and `amenities_per_prop` are multi-valued (comma-separated lists in one cell). Querying a single property's rent is impossible without string parsing.
- If Priya's email changes, it must be updated in every row where she appears.
- Deleting a property also risks losing user data.

---

## First Normal Form (1NF)

**Rule:** Every cell must contain a single, atomic (indivisible) value. No repeating groups or arrays of values in one column.

### Violation Found: Multiple property IDs in one column

The `prop_ids` column holds multiple values: `"prop-1, prop-5"`. This violates 1NF.

### Fix: Split into separate rows

```
UserListings (After 1NF)
──────────────────────────────────────────────────────────────────
user_id | user_name   | email         | prop_id | prop_title       | prop_rent | amenities
──────────────────────────────────────────────────────────────────
user-1  | Alex Rivera | alex@ex.com   | prop-1  | Koramangala 2BHK | 12500     | WiFi, AC
user-1  | Alex Rivera | alex@ex.com   | prop-5  | Powai Lakeview   | 22000     | WiFi, Gym
user-2  | Priya Sharma| priya@ex.com  | prop-2  | Indiranagar Std  | 18500     | WiFi, AC, Kitchen
```

Now each row has atomic values. The amenities column still has a comma list — we will address that in 2NF.

**In NestMate's actual schema**, the `photo_urls TEXT[]` column technically stores an array. This is an accepted PostgreSQL feature used here because photo URLs are always retrieved and displayed together as a unit, never individually filtered. The column is not queried column-by-column, so it does not cause the typical 1NF problems. All other columns are fully atomic.

---

## Second Normal Form (2NF)

**Rule:** The table must be in 1NF, AND every non-key column must depend on the **whole** primary key — not just part of it. This rule only applies when the primary key has more than one column (a composite key).

### Violation Found: Partial dependency in UserListings

In the table above after 1NF, the composite primary key is `(user_id, prop_id)`.

- `prop_title` and `prop_rent` depend only on `prop_id` — not on `user_id`.
- `user_name` and `email` depend only on `user_id` — not on `prop_id`.

This is a **partial dependency**, which violates 2NF.

### Fix: Split into separate tables

```
USERS table: (user_id PK) → user_name, email, city
ACCOMMODATIONS table: (prop_id PK) → owner_id FK, prop_title, prop_rent
```

Now `users` holds only user data and `accommodations` holds only property data. The `owner_id` FK in accommodations links back to the user who owns it.

**In NestMate's actual schema**, this is exactly what was done. The `users` table has user fields only. The `accommodations` table has property fields only, plus `owner_id` as a foreign key.

---

### Another 2NF Example: accommodation_amenities (Junction Table)

The junction table has a composite PK: `(accommodation_id, amenity_id)`.

The only columns are `accommodation_id` and `amenity_id` — there are no other non-key columns. So there is no possibility of a partial dependency. This table is in 2NF by definition.

The amenity's `name` and `icon` are stored in the separate `amenities` table under the `amenity_id` PK — not repeated in the junction table.

---

## Third Normal Form (3NF)

**Rule:** The table must be in 2NF, AND no non-key column should depend on another non-key column. In other words, there should be no **transitive dependencies**.

### Potential Violation: Storing city name and area together

Consider storing location details like this in a hypothetical single table:

```
Hypothetical flat column:
prop_id | city       | preferred_area  | city_population
```

Here `city_population` depends on `city`, not directly on `prop_id`. This is a **transitive dependency**: `prop_id → city → city_population`.

### Fix in NestMate

NestMate avoids this by storing only `city` (a plain name) and `preferred_area` directly in both `users` and `accommodations`. There is no derived or city-level metadata stored in the property table that would create a transitive chain.

---

### 3NF Check: roommate_preferences Table

```
roommate_preferences
─────────────────────────────────────────────────────────
user_id (PK, FK) | min_budget | max_budget | preferred_area | sleep_schedule | food_habits | cleanliness | smoking | drinking | pets
```

- `user_id` is the PK.
- Every column (`min_budget`, `max_budget`, `sleep_schedule`, etc.) depends **directly** on `user_id`.
- No column depends on another non-key column (e.g., `food_habits` does not determine `smoking`).

**Result: This table is in 3NF. ✓**

---

### 3NF Check: booking_requests Table

```
booking_requests
─────────────────────────────────────────────────────────
id (PK) | sender_id (FK) | owner_id (FK) | listing_id (FK) | status | move_in_date | message | created_at | updated_at
```

- `id` is the PK.
- `sender_id`, `owner_id`, `listing_id` are FKs referencing other tables — the actual names and details of users and properties live in their own tables.
- No column here depends on another non-key column.

**Result: This table is in 3NF. ✓**

---

### Why the Schema Avoids 3NF Violations

A common 3NF violation would be storing the owner's name inside `booking_requests`:

```
-- WRONG (violates 3NF):
booking_requests: id | sender_id | owner_name | listing_id | ...
                                   ↑
                           owner_name depends on owner_id (not on booking id)
```

NestMate never stores redundant denormalized columns like this. Names, emails, and other details are always retrieved via JOIN from the `users` table when needed. This keeps updates simple: changing a user's name only requires updating one row in `users`.

---

## Normalization Summary

| Table | 1NF | 2NF | 3NF | Reason |
|---|---|---|---|---|
| users | ✓ | ✓ | ✓ | Single PK, all columns depend only on id |
| roommate_preferences | ✓ | ✓ | ✓ | Single PK (user_id), no transitive deps |
| accommodations | ✓ | ✓ | ✓ | Single PK, owner details not embedded |
| amenities | ✓ | ✓ | ✓ | Catalog table, single PK |
| accommodation_amenities | ✓ | ✓ | ✓ | Junction table, no non-key columns |
| virtual_tour_scenes | ✓ | ✓ | ✓ | Single PK, accommodation details not duplicated |
| booking_requests | ✓ | ✓ | ✓ | Single PK, all FKs point to separate tables |
| connection_requests | ✓ | ✓ | ✓ | Single PK, self-referencing FKs |
| saved_accommodations | ✓ | ✓ | ✓ | Composite PK, no non-key columns |
| saved_roommates | ✓ | ✓ | ✓ | Composite PK, no non-key columns |
| reviews | ✓ | ✓ | ✓ | Single PK, polymorphic FK is discriminated by CHECK |
| conversations | ✓ | ✓ | ✓ | Single PK, only user FKs stored |
| messages | ✓ | ✓ | ✓ | Single PK, all columns depend on message id |
| notifications | ✓ | ✓ | ✓ | Single PK, recipient FK only |
| notification_preferences | ✓ | ✓ | ✓ | Single PK (user_id), boolean flags only |
| privacy_settings | ✓ | ✓ | ✓ | Single PK (user_id), boolean flags only |
| user_blocks | ✓ | ✓ | ✓ | Composite PK, no non-key columns |
| user_reports | ✓ | ✓ | ✓ | Single PK, reason is an atomic text field |

**All 18 tables in NestMate's schema are in Third Normal Form (3NF).**
