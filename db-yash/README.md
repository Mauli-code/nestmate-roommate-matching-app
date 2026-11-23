# Data Engineering — NestMate (db-yash)

**Project:** NestMate roommate matching and accommodation discovery  
**Database:** PostgreSQL 14+ (project documentation targets PostgreSQL 18)  
**Folder owner:** Yash

## 1. Selection and justification

NestMate's core data has strong relationships and integrity requirements: users own properties, send booking requests, maintain lifestyle preferences, save listings, message each other, and review properties or roommates. PostgreSQL is a good fit because foreign keys and constraints prevent orphaned records and invalid values, joins support matching and listing screens, and transactions with row locks protect the last available room from competing booking approvals. `JSONB` is reserved for flexible virtual-tour hotspot metadata; the core entities remain relational. The application uses PostgreSQL through the Node `pg` driver and parameterized SQL.

## 2. Model and normalization

See [ER_DIAGRAM.md](ER_DIAGRAM.md) for entities, attributes, keys, relationship cardinalities, and the Mermaid ER diagram. See [NORMALIZATION.md](NORMALIZATION.md) for functional dependencies and the 1NF → 2NF → 3NF decomposition. The final DDL is [schema.sql](schema.sql), with 18 tables, primary/foreign keys, checks, uniqueness rules, and indexes.

Key relationships include:

- `users` to `roommate_preferences`, `notification_preferences`, and `privacy_settings`: 1:1.
- `users` to `accommodations`, `booking_requests`, `messages`, and tour-related records: 1:N.
- `accommodations` to `amenities`: M:N through `accommodation_amenities`.
- Users to saved listings and saved roommate profiles: M:N through composite-key junction tables.

## 3. Sample data and implementation

[sample_data.sql](sample_data.sql) is the project's repeatable sample seed: fictional users and preferences, accommodation listings, amenities and links, virtual tour scenes, bookings, roommate connections, saves, reviews, conversations, messages, and notification/settings records. It uses `ON CONFLICT` to make reruns safe. Passwords in sample accounts are demo-only; do not reuse them.

From the repository root, configure `.env` with `STORAGE_MODE=postgres` and a local `DATABASE_URL`, create the database, then run:

```sh
npm run db:migrate
npm run db:seed
```

The schema/seed files in this folder are copies for the assignment hand-in; the commands above use the canonical `database/` files.

## 4. Ten business queries / operations

[project_queries.sql](project_queries.sql) contains ten numbered operations, with explanations and expected result notes alongside each. It covers INSERT, UPDATE, DELETE, filtering/sorting, aggregation, GROUP BY/HAVING, joins, subquery, and a transactional booking acceptance example. The mutation demonstration is wrapped in a transaction and rolled back so it does not alter the sample database.

Run after migration and seeding:

```sh
psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f db-yash/project_queries.sql
```

**Execution evidence:** PostgreSQL is not running at `localhost:5432` in the current workspace, so no live execution transcript can be claimed here. The SQL is reproducible using the command above. Result notes in the script state expected output from the supplied seed data; dates are relative to seed execution and therefore vary.

## 5. Backend integration evidence

- `src/database/connection.js` chooses storage mode, creates a `pg.Pool`, caps the pool using `PG_POOL_MAX` (default 20), reads `DATABASE_URL`, and exposes parameterized `query()` and transaction client access. PostgreSQL mode is selected explicitly with `STORAGE_MODE=postgres` (or implicitly when `DATABASE_URL` exists).
- `src/database/migrate.js` reads `database/schema.sql`, applies it inside `BEGIN`/`COMMIT`, and checks the created tables.
- `src/database/seed.js` loads the canonical sample data.
- `src/auth/user-repository.js` demonstrates actual backend integration: `findByEmail` and `findById` execute parameterized SELECTs; `save` performs an INSERT/UPSERT and maps PostgreSQL rows back to application objects. Other domain repositories use the same connection module.
- The booking repository uses a database transaction and `SELECT ... FOR UPDATE` to lock the booking-request row while its status changes. The separate Q10 SQL example demonstrates locking both request and listing rows for a room-count update; that full room-decrement flow is a database demonstration, not a claim about the current endpoint implementation.

Thus application registration/profile reads and writes, accommodation discovery, matching, bookmarks, messages, and booking workflows persist through the repositories when PostgreSQL mode is enabled. The mobile client calls the backend over HTTP; it does not connect directly to the database.

## 6. Validation, indexing, and growth

The DDL validates required values, positive rents, nonnegative deposits/budgets, budget ranges, status/category domains, ratings, and prohibited self-actions. Primary/unique keys reject duplicates, foreign keys prevent dangling relationships, and repository queries use bound parameters to avoid SQL injection. Indexes support common city/rent/status searches, foreign-key lookups, pending bookings, and conversation history. PostgreSQL can scale this design with connection pooling, query plans and targeted indexes, and read replicas; if media volume grows, keep media objects in object storage and retain URLs in the database.

## Files

- [schema.sql](schema.sql) — schema implementation.
- [sample_data.sql](sample_data.sql) — seeded sample records.
- [project_queries.sql](project_queries.sql) — ten explained operations.
- [ER_DIAGRAM.md](ER_DIAGRAM.md) — relationship diagram.
- [NORMALIZATION.md](NORMALIZATION.md) — 1NF/2NF/3NF analysis.
