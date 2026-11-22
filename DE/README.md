# NestMate – Data Engineering Submission

**Student Submission | DBMS Integrated Project**
**Project:** NestMate – Smart Roommate Matching Application
**Technology Stack:** Node.js (Express), PostgreSQL, React Native (Expo)
**Repository:** https://github.com/Mauli-code/nestmate-roommate-matching-app

---

## What is NestMate?

NestMate is a mobile application that helps students and working professionals find compatible roommates and affordable accommodation in Indian metro cities. Users can browse listings, send roommate match requests, book properties, chat with potential flatmates, and leave reviews — all powered by a PostgreSQL relational database connected through an Express.js backend.

---

## Folder Structure

```
DE/
├── README.md                          ← You are here (project overview)
├── 01_database_selection.md           ← Why PostgreSQL was chosen
├── 02_er_diagram.md                   ← ER diagram and relationship explanations
├── 03_normalization.md                ← 1NF, 2NF, 3NF walkthrough
├── 04_schema.sql                      ← Final PostgreSQL table definitions
├── 05_sample_data.sql                 ← Demo INSERT statements (safe test data)
├── 06_queries.sql                     ← 10+ SQL queries with explanations
├── 07_query_outputs.md                ← Expected outputs and execution notes
└── 08_backend_integration.md          ← Express + PostgreSQL connection evidence
```

---

## Database Architecture at a Glance

NestMate uses **15 related tables** in PostgreSQL:

| Table | Purpose |
|---|---|
| `users` | All registered users (students, professionals, landlords) |
| `roommate_preferences` | Lifestyle preferences for matching (1-to-1 with users) |
| `accommodations` | Property listings posted by owners |
| `amenities` | Catalogue of property features (Wi-Fi, AC, Gym, etc.) |
| `accommodation_amenities` | Links properties to their amenities (many-to-many) |
| `virtual_tour_scenes` | 360° panorama scenes attached to a listing |
| `booking_requests` | Requests sent by seekers to property owners |
| `connection_requests` | Roommate match requests between users |
| `saved_accommodations` | A user's saved/bookmarked property listings |
| `saved_roommates` | A user's saved/bookmarked roommate profiles |
| `reviews` | Ratings for both roommates and accommodations |
| `conversations` | One chat thread between two users |
| `messages` | Individual chat messages inside a conversation |
| `notifications` | In-app notification records |
| `notification_preferences` | Per-user notification on/off settings |
| `privacy_settings` | Per-user profile visibility settings |
| `user_blocks` | Moderation: blocked user pairs |
| `user_reports` | Moderation: abuse reports |

---

## How to Run the Database Locally

### Prerequisites
- PostgreSQL 14 or higher installed
- Node.js 18 or higher installed

### Steps

```bash
# 1. Clone the repository
git clone https://github.com/Mauli-code/nestmate-roommate-matching-app.git
cd nestmate-roommate-matching-app

# 2. Create the database
psql -U postgres -c "CREATE DATABASE nestmate_db;"

# 3. Run the schema (creates all tables)
psql -U postgres -d nestmate_db -f database/schema.sql

# 4. Load sample data
psql -U postgres -d nestmate_db -f database/seed.sql

# 5. Configure the backend
cp .env.example .env
# Edit .env and set:
# DATABASE_URL=postgresql://postgres:your_password@localhost:5432/nestmate_db
# STORAGE_MODE=postgres

# 6. Start the backend
npm install
npm start
```

The API will be available at `http://localhost:3000`.

---

## Key Design Decisions

1. **PostgreSQL** was chosen over MySQL or MongoDB because NestMate has complex many-to-many relationships (amenities, saved items, connections) and needs strong referential integrity with CHECK constraints.

2. The schema is normalized to **3NF** – every column depends only on its table's primary key with no repeating groups or transitive dependencies.

3. **Partial unique indexes** prevent duplicate pending requests (a user cannot send two pending booking requests for the same listing) without blocking re-applications after a cancellation.

4. All **IDs are VARCHAR(64)** (UUID-compatible) instead of SERIAL integers, so the mobile app can generate IDs offline before syncing to the server.
