# 01 – Database Selection and Justification

## Project: NestMate – Smart Roommate Matching Application

---

## Which Database Was Chosen?

**PostgreSQL 14+** (Relational / SQL Database)

The backend connects using the **`pg`** npm package (node-postgres) through a connection pool managed in `src/database/connection.js`.

---

## Why PostgreSQL?

### 1. The Data is Naturally Relational

NestMate revolves around relationships between entities:
- A **user** has one set of **preferences**.
- A **user** can own many **accommodations**.
- An **accommodation** can have many **amenities**, and one amenity appears in many accommodations.
- A **booking request** links a seeker, a property, and an owner.

A relational database models all of this cleanly using foreign keys. A document database like MongoDB would require embedding or manual reference management, making queries for matched pairs awkward.

### 2. ACID Transactions Are Required

When a booking request is accepted, the system must:
1. Update the booking status.
2. Mark other pending requests for the same listing as rejected.
3. Send a notification.

These steps must all succeed or all fail together. PostgreSQL's ACID transactions guarantee this. MongoDB does support transactions, but they are more complex to configure and have higher overhead for simple relational operations.

### 3. CHECK Constraints and Domain Validation at the Database Level

NestMate uses database-level CHECK constraints to enforce valid values:
```sql
CHECK (sleep_schedule IN ('early', 'night', 'flexible', 'early-bird', 'night-owl', 'late'))
CHECK (sender_id <> owner_id)   -- a user cannot book their own property
CHECK (user1_id < user2_id)     -- prevents duplicate conversation pairs
```
These constraints catch bugs even if the application code has an error. MongoDB has no equivalent enforcement.

### 4. Complex Queries Are Needed

The roommate matching feature scores compatibility between two users by comparing multiple lifestyle preferences. The admin dashboard shows aggregate statistics. These require JOINs, GROUP BY, and aggregate functions — all first-class SQL features.

### 5. Partial Unique Indexes (Advanced PostgreSQL Feature)

NestMate uses a PostgreSQL-specific partial index to prevent duplicate pending requests:
```sql
CREATE UNIQUE INDEX idx_uniq_pending_booking
  ON booking_requests (sender_id, listing_id)
  WHERE status = 'pending';
```
This allows a user to re-apply after their previous request was cancelled, but blocks sending two simultaneous pending requests for the same listing.

---

## Comparison with Alternatives

| Criterion | PostgreSQL ✅ | MySQL | MongoDB |
|---|---|---|---|
| ACID transactions | Full support | Full support | Multi-doc requires replica set |
| Complex JOINs | Excellent | Good | Not native (use `$lookup`) |
| CHECK constraints | Full support | Limited enforcement | None |
| Partial unique indexes | Yes | No | No (partial indexes exist but different) |
| Array columns (photo_urls) | Native `TEXT[]` type | JSON workaround needed | Native arrays |
| JSONB for flexible data (hotspots) | Native JSONB | JSON text only | Native |
| Free & open source | Yes | Yes (GPL) | Yes (SSPL, more restricted) |

---

## How the Application Connects

File: `src/database/connection.js`

```javascript
const { Pool } = require('pg');

const pool = new Pool({
  connectionString: process.env.DATABASE_URL,
  max: 20,
  idleTimeoutMillis: 30000,
  connectionTimeoutMillis: 5000,
});
```

The app uses a **connection pool** (up to 20 simultaneous connections). Instead of opening and closing a database connection for every API request, the pool keeps connections warm and reuses them, which is much faster under load.

The environment variable `STORAGE_MODE=postgres` switches the app from an in-memory mock (used in tests) to real PostgreSQL queries. This is set in the `.env` file before running locally.

---

## Summary

PostgreSQL was the right choice because NestMate's data is inherently relational, the app needs referential integrity (you cannot book a property that does not exist), and the matching and reporting features rely on complex SQL queries that are difficult to replicate cleanly in a document store.
