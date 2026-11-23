# NestMate normalization (PostgreSQL)

## Starting point and dependencies

A single unnormalized spreadsheet-like record for a listing and its applications might repeat host name/email, amenity names, scene data, and applicant details in every row. Representative functional dependencies in the final design are:

- `users.id -> full_name, email, password_hash, ...`; `users.email` is also a candidate key because it is `UNIQUE`.
- `roommate_preferences.user_id -> min_budget, max_budget, preferred_area, lifestyle fields, ...`.
- `accommodations.id -> owner_id, title, city, rent, rooms, ...`.
- `amenities.id -> name, icon`; amenity `name` is unique.
- `booking_requests.id -> sender_id, owner_id, listing_id, status, move_in_date, message`.
- `virtual_tour_scenes.id -> accommodation_id, room_name, panorama_url, orientation, hotspots`.
- For `accommodation_amenities`, `(accommodation_id, amenity_id)` is the key and determines no extra descriptive attributes.
- For saved property/profile records, the pair `(user_id, listing_id)` or `(user_id, roommate_id)` identifies the relationship.

## First Normal Form (1NF)

The original flat record can contain repeating amenity groups and multiple booking or scene details in one row. Split these into one row per entity/relationship: amenities are catalog rows, applications are `booking_requests`, and each tour room is one `virtual_tour_scenes` row. Scalar facts have one value per column. `photo_urls` is a PostgreSQL array for a list of media URLs; it is not used to store relational entities. The primary key of each table identifies each row.

## Second Normal Form (2NF)

After 1NF, move data that depends on only one component of a composite key out of junction rows. For example, an amenity name depends on `amenity_id`, not on `(accommodation_id, amenity_id)`, so it belongs in `amenities`. A saved user's name depends on `user_id`, not on the saved pair, so it stays in `users`. Junction tables contain their key columns and relationship-specific facts only.

## Third Normal Form (3NF)

Remove transitive dependencies from entity records. A booking stores `sender_id`, `owner_id`, and `listing_id`, not the sender/owner names or listing title/rent. Those facts are fetched by joining to `users` and `accommodations`. An accommodation stores `owner_id`, not the owner's email; a user stores its own email. Amenity descriptions are stored once in `amenities`. Thus non-key facts depend on the key, the whole key, and nothing but the key.

## Final design and integrity

The final schema is in [schema.sql](schema.sql): 18 tables. It models 1:1 preferences/settings, 1:N ownership/bookings/messages/scenes, and M:N amenities, saved properties, and saved roommates. Primary keys, foreign keys, unique constraints, checks, and indexes encode identity and business rules. The ER diagram is in [ER_DIAGRAM.md](ER_DIAGRAM.md).
