# 02 – Entity-Relationship Diagram and Relationship Explanations

## Project: NestMate – Smart Roommate Matching Application

---

## ER Diagram (Text Notation)

The diagram below shows all 18 tables and how they connect. Primary keys are marked **PK** and foreign keys **FK**.

```
┌──────────────────────────────────────────────────────────────────────────────┐
│                         NESTMATE DATABASE – ER DIAGRAM                       │
└──────────────────────────────────────────────────────────────────────────────┘

┌─────────────────┐         ┌──────────────────────────┐
│     USERS        │ 1 ───── 1 │  ROOMMATE_PREFERENCES    │
│─────────────────│         │──────────────────────────│
│ id (PK)         │         │ user_id (PK, FK→users)   │
│ full_name       │         │ min_budget               │
│ email (UNIQUE)  │         │ max_budget               │
│ password_hash   │         │ preferred_area           │
│ account_status  │         │ sleep_schedule           │
│ occupation      │         │ food_habits              │
│ city            │         │ cleanliness              │
│ bio             │         │ smoking                  │
│ phone           │         │ drinking                 │
│ photo_path      │         │ pets                     │
│ created_at      │         └──────────────────────────┘
│ updated_at      │
└────────┬────────┘
         │ 1
         │                   ┌──────────────────────────┐
         │                   │  NOTIFICATION_PREFERENCES │
         ├─────── 1 ─────── 1│  user_id (PK, FK→users)  │
         │                   │  new_requests             │
         │                   │  messages                 │
         │                   │  push_notifications ...   │
         │                   └──────────────────────────┘
         │
         │                   ┌──────────────────────────┐
         ├─────── 1 ─────── 1│  PRIVACY_SETTINGS         │
         │                   │  user_id (PK, FK→users)  │
         │                   │  show_profile             │
         │                   │  show_phone               │
         │                   │  allow_requests ...       │
         │                   └──────────────────────────┘
         │
         │ 1                 ┌──────────────────────────┐
         ├────────────────── N│  ACCOMMODATIONS           │
         │                   │  id (PK)                  │
         │                   │  owner_id (FK→users)      │
         │                   │  title                    │
         │                   │  city                     │
         │                   │  preferred_area           │
         │                   │  type                     │
         │                   │  monthly_rent             │
         │                   │  security_deposit         │
         │                   │  available_rooms          │
         │                   │  available_from           │
         │                   │  status                   │
         │                   │  photo_urls (TEXT[])      │
         │                   │  has_virtual_tour         │
         │                   └────────┬─────────────────┘
         │                            │ 1
         │                            │
         │                            ├──── N ──── ACCOMMODATION_AMENITIES ──── N ──── AMENITIES
         │                            │             (accommodation_id FK)              id (PK)
         │                            │             (amenity_id FK)                   name
         │                            │                                               icon
         │                            │
         │                            ├──── N ──── VIRTUAL_TOUR_SCENES
         │                            │             id (PK)
         │                            │             accommodation_id (FK)
         │                            │             room_name
         │                            │             panorama_url
         │                            │             is_default
         │                            │             hotspots (JSONB)
         │                            │
         │                            ├──── N ──── BOOKING_REQUESTS
         │                            │             id (PK)
         │                            │             sender_id (FK→users)
         │                            │             owner_id (FK→users)
         │                            │             listing_id (FK→accommodations)
         │                            │             status
         │                            │             move_in_date
         │                            │             message
         │                            │
         │                            └──── N ──── SAVED_ACCOMMODATIONS
         │                                          user_id (FK→users)
         │                                          listing_id (FK→accommodations)
         │                                          created_at
         │
         │── N ──── REVIEWS (target_type = 'accommodation')
         │           id (PK)
         │           reviewer_id (FK→users)
         │           target_accommodation_id (FK→accommodations)
         │           rating (1–5)
         │           comment
         │
         │── N ──── REVIEWS (target_type = 'roommate')
         │           reviewer_id (FK→users)
         │           target_user_id (FK→users)
         │
         │── N ──── CONNECTION_REQUESTS
         │           id (PK)
         │           sender_id (FK→users)
         │           receiver_id (FK→users)
         │           status
         │
         │── N ──── SAVED_ROOMMATES
         │           user_id (FK→users)
         │           roommate_id (FK→users)
         │
         │── N ──── CONVERSATIONS ──── N ──── MESSAGES
         │           id (PK)                   id (PK)
         │           user1_id (FK→users)       conversation_id (FK)
         │           user2_id (FK→users)       sender_id (FK→users)
         │           UNIQUE(user1,user2)        receiver_id (FK→users)
         │                                      content
         │                                      is_read
         │
         │── N ──── NOTIFICATIONS
         │           id (PK)
         │           recipient_id (FK→users)
         │           type, title, body
         │           related_request_id
         │           is_read
         │
         │── N ──── USER_BLOCKS
         │           owner_id (FK→users)
         │           blocked_user_id (FK→users)
         │
         └── N ──── USER_REPORTS
                     id (PK)
                     reporter_id (FK→users)
                     reported_user_id (FK→users)
                     category, reason
```

---

## Relationship Descriptions

### 1. users ↔ roommate_preferences (One-to-One)

Each user has exactly one preferences record. `roommate_preferences.user_id` is both the primary key AND a foreign key to `users.id`. This is called a **1:1 relationship**.

**Why separate table?** Not every user immediately fills in preferences after registering. By keeping preferences in a separate table, the `users` table stays lean. Preferences can be inserted later without altering the user record.

---

### 2. users ↔ accommodations (One-to-Many)

One user (acting as owner/landlord) can post many property listings. Each accommodation has an `owner_id` foreign key pointing back to `users.id`. A single property belongs to only one owner.

**Example:** Priya (user-2) owns both `prop-1` (Koramangala 2BHK) and `prop-4` (Whitefield Penthouse).

---

### 3. accommodations ↔ amenities (Many-to-Many)

A property can offer many amenities (Wi-Fi, AC, Gym). The same amenity (e.g., "High-Speed Wi-Fi") appears in many properties. This requires a **junction table** called `accommodation_amenities` that holds pairs of `(accommodation_id, amenity_id)`.

**Why not store amenities as a TEXT array in accommodations?**
If amenities were stored as a list inside the accommodations row, you could not query "find all properties with a Gym" efficiently, and updating an amenity name would require touching every property row. The normalized junction table solves both problems.

---

### 4. accommodations ↔ virtual_tour_scenes (One-to-Many)

One accommodation can have multiple 360° panorama scenes (Living Room, Bedroom, Kitchen). Each scene belongs to exactly one accommodation through `accommodation_id` FK. The `is_default` flag marks which scene loads first.

---

### 5. users ↔ booking_requests (Two One-to-Many Relationships)

`booking_requests` links three entities:
- `sender_id` → the person requesting to move in (FK to users)
- `owner_id` → the property owner (FK to users)
- `listing_id` → the property being booked (FK to accommodations)

A CHECK constraint `CHECK (sender_id <> owner_id)` ensures a user cannot book their own property.

---

### 6. users ↔ connection_requests (Self-Referencing Many-to-Many)

Both `sender_id` and `receiver_id` are foreign keys to the same `users` table. This is a **self-referencing relationship** — a user sends match requests to other users.

A CHECK constraint `CHECK (sender_id <> receiver_id)` prevents a user from sending a request to themselves.

---

### 7. users ↔ conversations ↔ messages (Two-Level One-to-Many)

Two users share one conversation (enforced by `UNIQUE(user1_id, user2_id)`). The constraint `CHECK (user1_id < user2_id)` ensures the conversation is stored only once regardless of who initiated it.

Messages are linked to their conversation and also carry both `sender_id` and `receiver_id` for quick per-message queries.

---

### 8. reviews (Polymorphic One-to-Many)

A review can target either a **roommate** or an **accommodation**. The `target_type` column indicates which, and a CHECK constraint enforces that the correct nullable FK is populated:

```sql
CHECK (
  (target_type = 'roommate' AND target_user_id IS NOT NULL AND target_accommodation_id IS NULL)
  OR
  (target_type = 'accommodation' AND target_accommodation_id IS NOT NULL AND target_user_id IS NULL)
)
```

This is called a **polymorphic relationship** — one table links to two different parent tables depending on a discriminator column.

---

### 9. users ↔ notification_preferences / privacy_settings (One-to-One)

Similar to roommate_preferences, these two tables have `user_id` as their primary key and foreign key simultaneously. They store per-user settings that are logically separate from the core user identity.

---

### 10. users ↔ saved_accommodations / saved_roommates (Many-to-Many)

A user can bookmark many properties or profiles, and the same property/profile can be bookmarked by many users. Both tables use a **composite primary key** `(user_id, listing_id)` or `(user_id, roommate_id)` to prevent duplicate bookmarks.

---

## Cardinality Summary Table

| Relationship | Type | How Enforced |
|---|---|---|
| users → roommate_preferences | 1:1 | PK = FK in preferences table |
| users → accommodations | 1:N | FK owner_id in accommodations |
| accommodations → amenities | M:N | Junction table accommodation_amenities |
| accommodations → virtual_tour_scenes | 1:N | FK accommodation_id in scenes |
| users → booking_requests | 1:N (×2: sender + owner) | FK sender_id and owner_id |
| users → connection_requests | M:N (self-referencing) | FK sender_id and receiver_id |
| users → conversations → messages | 1:N → 1:N | FK conversation_id in messages |
| users → reviews | 1:N (polymorphic) | FK reviewer_id; target type check |
| users → saved_accommodations | M:N | Composite PK junction table |
| users → saved_roommates | M:N (self-referencing) | Composite PK junction table |
| users → notifications | 1:N | FK recipient_id |
| users → notification_preferences | 1:1 | PK = FK |
| users → privacy_settings | 1:1 | PK = FK |
| users → user_blocks | M:N (self-referencing) | Composite PK |
| users → user_reports | 1:N | FK reporter_id and reported_user_id |
