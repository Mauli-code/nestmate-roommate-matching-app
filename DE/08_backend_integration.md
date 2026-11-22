# 08 – Express Backend and PostgreSQL Integration Evidence

## Project: NestMate – Smart Roommate Matching Application

---

## Overview

NestMate's backend is built with **Express.js** (Node.js web framework) and communicates with **PostgreSQL** using the **`pg`** npm package (node-postgres). This document shows the actual code that connects them, with explanations.

---

## 1. The Database Connection Module

**File:** `src/database/connection.js`

This module is the central point where the application connects to PostgreSQL.

```javascript
const { Pool } = require('pg');

let pool = null;

// Reads STORAGE_MODE from environment variables.
// In production: STORAGE_MODE=postgres
// In tests: STORAGE_MODE=memory (uses in-memory mock instead)
function getStorageMode() {
  if (process.env.STORAGE_MODE) {
    return process.env.STORAGE_MODE.toLowerCase();
  }
  if (process.env.NODE_ENV === 'test') {
    return 'memory';
  }
  return process.env.DATABASE_URL ? 'postgres' : 'memory';
}

// Returns the database URL from environment variable
function getDatabaseUrl() {
  if (process.env.NODE_ENV === 'test' && process.env.TEST_DATABASE_URL) {
    return process.env.TEST_DATABASE_URL;
  }
  return (
    process.env.DATABASE_URL ||
    'postgresql://postgres:postgres@localhost:5432/nestmate_db'
  );
}

// Creates one shared connection pool (singleton pattern)
function getPool() {
  if (!pool) {
    const connectionString = getDatabaseUrl();
    pool = new Pool({
      connectionString,
      max: 20,                        // Maximum 20 simultaneous connections
      idleTimeoutMillis: 30000,       // Close idle connections after 30 seconds
      connectionTimeoutMillis: 5000,  // Give up connecting after 5 seconds
    });

    pool.on('error', (err) => {
      console.error('Unexpected error on idle PostgreSQL client:', err.message);
    });
  }
  return pool;
}

// The main query function used by all repository files
async function query(text, params) {
  const mode = getStorageMode();
  if (mode !== 'postgres') {
    throw new Error(
      `Cannot execute PostgreSQL query in '${mode}' mode. Set STORAGE_MODE=postgres.`
    );
  }

  const start = Date.now();
  try {
    const p = getPool();
    const result = await p.query(text, params);
    const duration = Date.now() - start;
    if (process.env.DEBUG_SQL === 'true') {
      console.log('Executed query', { text, duration: `${duration}ms`, rows: result.rowCount });
    }
    return result;
  } catch (error) {
    error.message = `[PostgreSQL Query Error] ${error.message}`;
    throw error;
  }
}
```

**Key design choices:**
- **Connection Pool:** Instead of creating a new database connection for every API request (which is slow), a pool maintains up to 20 open connections and lends them out as needed.
- **Parameterized queries:** `query(text, params)` uses `$1, $2, ...` placeholders instead of string concatenation. This prevents **SQL injection attacks**.
- **Environment variables:** The database URL is never hard-coded in source files. It is loaded from `.env` via `DATABASE_URL`.

---

## 2. Environment Configuration

**File:** `.env.example` (copy to `.env` and fill in your values)

```env
DATABASE_URL=postgresql://postgres:your_password@localhost:5432/nestmate_db
STORAGE_MODE=postgres
PORT=3000
JWT_SECRET=your_jwt_secret_here
DEBUG_SQL=false
```

The `.env` file is listed in `.gitignore` so passwords are never committed to the repository.

---

## 3. How a Repository Uses the Connection

**File:** `src/accommodations/accommodations.repository.js` (excerpt)

```javascript
const { isPostgres, query } = require('../database/connection');

async function create(listing) {
  if (isPostgres()) {
    const res = await query(
      `INSERT INTO accommodations (
         id, owner_id, title, description, city, preferred_area, type,
         monthly_rent, security_deposit, available_rooms, available_from,
         status, photo_urls, has_virtual_tour, created_at, updated_at
       ) VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, $13, $14,
                 COALESCE($15, CURRENT_TIMESTAMP), CURRENT_TIMESTAMP)
       RETURNING *;`,
      [
        listing.id,
        listing.ownerId,
        listing.title,
        listing.description,
        listing.city,
        listing.preferredArea,
        listing.type,
        listing.monthlyRent,
        listing.securityDeposit || 0,
        listing.availableRooms || 1,
        listing.availableFrom,
        listing.status || 'available',
        listing.photoUrls || [],
        Boolean(listing.hasVirtualTour),
        listing.createdAt || null,
      ]
    );
    return mapAccommodationRow(res.rows[0]);
  }
  // Falls back to in-memory storage if STORAGE_MODE != postgres
}
```

**What this shows:**
- The `query()` function from `connection.js` is imported and used.
- The SQL uses `$1, $2, ...` placeholders for every value.
- `RETURNING *` makes PostgreSQL return the full inserted row, so the backend can respond with the saved data including the generated `created_at` timestamp.

---

## 4. The Express API Routes

**File:** `src/main.js` (excerpt — route registrations)

```javascript
const express = require('express');
const app = express();

app.use(express.json());
app.use(express.urlencoded({ extended: true }));

// CORS middleware — allows the mobile app to call the API
app.use((req, res, next) => {
  res.setHeader('Access-Control-Allow-Origin', '*');
  res.setHeader('Access-Control-Allow-Methods', 'GET,HEAD,PUT,PATCH,POST,DELETE,OPTIONS');
  res.setHeader('Access-Control-Allow-Headers', 'Content-Type, Authorization');
  if (req.method === 'OPTIONS') return res.sendStatus(204);
  next();
});

// API route registrations
app.use('/api/health',              createHealthRouter());
app.use('/api/auth',                createAuthRouter(authService));
app.use('/api/matching',            createMatchingRouter(matchingService, authService));
app.use('/api/accommodations',      createAccommodationsRouter(accommodationsService, authService));
app.use('/api/favorites',           createFavoritesRouter(favoritesService, authService));
app.use('/api/connection-requests', createConnectionRequestsRouter(...));
app.use('/api/booking-requests',    createBookingRequestsRouter(bookingRequestsService, authService));
app.use('/api/chat',                createChatRouter(chatService, authService));
app.use('/api/notifications',       createNotificationsRouter(...));
app.use('/api/reviews',             createReviewsRouter(reviewsService, authService));
app.use('/api/dashboard',           createDashboardRouter(dashboardService, authService));
app.use('/api/search',              createSearchRouter(searchService, authService));
app.use('/api/privacy',             createPrivacyRouter(privacyService, authService));
app.use('/api/moderation',          createModerationRouter(moderationService, authService));
```

---

## 5. The Architecture: Request to Database Flow

```
Mobile App (React Native)
         │
         │  HTTP Request  (e.g., GET /api/accommodations?city=Pune)
         ▼
   Express Router  (src/accommodations/accommodations.controller.js)
         │
         │  Calls service method
         ▼
   Service Layer  (src/accommodations/accommodations.service.js)
         │
         │  Calls repository method
         ▼
   Repository     (src/accommodations/accommodations.repository.js)
         │
         │  Calls query('SELECT ... FROM accommodations WHERE city = $1', ['Pune'])
         ▼
   connection.js  (getPool().query(...))
         │
         │  TCP Connection
         ▼
   PostgreSQL Database (nestmate_db)
         │
         │  Returns rows
         ▼
   (Back up the chain → JSON response to mobile app)
```

---

## 6. npm Dependencies

**File:** `package.json`

```json
{
  "name": "nestmate-matching-backend",
  "version": "0.1.0",
  "dependencies": {
    "bcryptjs": "^3.0.3",    ← Password hashing
    "express": "^4.21.2",    ← Web framework
    "jsonwebtoken": "^9.0.3",← JWT authentication tokens
    "multer": "^2.0.0",      ← File/photo upload handling
    "pg": "^8.23.1"          ← PostgreSQL client (node-postgres)
  }
}
```

Only 5 production dependencies. The `pg` package is the official Node.js PostgreSQL driver. No ORM (like Sequelize or Prisma) is used — all SQL queries are written directly, giving full control over the database interactions.

---

## 7. Health Check Endpoint (Live Connection Verification)

**File:** `src/health/health.controller.js` — NestMate provides a health check endpoint at `/api/health` that runs `SELECT version(), current_database(), current_user` to confirm the PostgreSQL connection is live.

You can test it after starting the server:
```bash
curl http://localhost:3000/api/health
```

Expected response when PostgreSQL is connected:
```json
{
  "status": "ok",
  "database": {
    "connected": true,
    "database": "nestmate_db",
    "user": "postgres",
    "version": "PostgreSQL 14.x on ..."
  }
}
```

---

## 8. Database Schema Migration

**File:** `src/database/migrate.js`

The backend includes a migration script that runs `database/schema.sql` automatically:

```bash
npm run db:migrate    # Creates all 18 tables
npm run db:seed       # Loads 28 demo users, 24 listings, and all related data
```

These scripts are defined in `package.json`:
```json
"scripts": {
  "start":      "node src/main.js",
  "db:migrate": "node --env-file=.env src/database/migrate.js",
  "db:seed":    "node --env-file=.env src/database/seed.js"
}
```

---

## Summary

| Component | File | Role |
|---|---|---|
| PostgreSQL client | `pg` npm package | Sends SQL queries to the database |
| Connection pool | `src/database/connection.js` | Manages 20 reusable connections |
| Repository layer | `src/*/  *.repository.js` | Contains all SQL queries for each feature |
| Service layer | `src/*/*.service.js` | Business logic (validation, coordination) |
| Controller layer | `src/*/*.controller.js` | Defines HTTP routes, calls services |
| Entry point | `src/main.js` | Mounts all routers on the Express app |
| Environment | `.env` | Stores `DATABASE_URL` and other secrets |
| Schema | `database/schema.sql` | Defines all 18 tables |
| Seed data | `database/seed.sql` | Loads 28 demo users and 24 listings |
