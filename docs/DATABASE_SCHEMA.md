# 📊 StAIlist Database Schema

> Complete database architecture documentation for the StAIlist AI-powered wardrobe application

## 🏗️ Overview

StAIlist uses **Supabase** (PostgreSQL) as its primary database with the following design principles:

- **Row Level Security (RLS)**: All tables enforce user-based access control
- **UUID Primary Keys**: Ensures globally unique identifiers
- **JSONB Fields**: Flexible storage for AI-generated metadata and nested data
- **Timestamps**: Automatic tracking of creation and modification times
- **Foreign Key Constraints**: Maintains referential integrity

---

## 📋 Core Tables

### 1. `profiles`

Stores user account information and preferences synced with Supabase Auth.

| Column | Type | Constraints | Description |
|--------|------|-------------|-------------|
| `id` | UUID | PRIMARY KEY | Unique user identifier (references `auth.users`) |
| `email` | TEXT | | User's email address |
| `display_name` | TEXT | | User's display name |
| `avatar_url` | TEXT | | User's avatar image URL |
| `preferences` | JSONB | | User styling preferences and settings |

**Preferences JSON Structure:**
```json
{
  "default_style": "casual",
  "favorite_colors": ["blue", "black", "white"],
  "preferred_occasions": ["casual", "business"],
  "location": "Barcelona, Spain"
}
```

**Foreign Keys:**
- `id` → `auth.users(id)` ON DELETE CASCADE

---

### 2. `clothing_items`

Central inventory of all user clothing with AI-extracted attributes.

| Column | Type | Constraints | Description |
|--------|------|-------------|-------------|
| `id` | UUID | PRIMARY KEY | Unique clothing item identifier |
| `user_id` | UUID | FOREIGN KEY → `auth.users(id)`, NOT NULL | Owner of the item |
| `image_url` | TEXT | NOT NULL | Path to processed image in Supabase Storage |
| `type` | TEXT | NOT NULL | Category (e.g., shirt, pants, dress, jacket) |
| `color` | TEXT | NOT NULL | Primary color |
| `material` | TEXT | NOT NULL | Fabric type |
| `season` | ENUM | NOT NULL | Seasonality: summer, winter, spring, autumn, all_season |
| `ai_attributes` | JSONB | NOT NULL | AI-extracted metadata (see structure below) |
| `created_at` | TIMESTAMP | DEFAULT NOW() | Item upload timestamp |

**AI Attributes JSON Structure:**
```json
{
  "style": "casual",           // casual, formal, sporty, bohemian, minimalist, elegant, vintage
  "fit": "regular",            // slim, regular, oversized, loose
  "formality": "low",          // low, medium, high
  "pattern": "solid",          // solid, striped, polka_dot, floral, checked, graphic
  "confidence_score": 0.95     // AI classification confidence (0.0-1.0)
}
```

**Constraints:**
- `confidence_score_range`: Confidence score must be between 0.0 and 1.0

**Foreign Keys:**
- `user_id` → `auth.users(id)` ON DELETE CASCADE

**Indexes:**
- Primary key on `id`

**RLS Policy:**
- Users can only access their own clothing items

---

### 3. `outfit_folders`

User-created collections for organizing outfits.

| Column | Type | Constraints | Description |
|--------|------|-------------|-------------|
| `id` | UUID | PRIMARY KEY | Unique folder identifier |
| `user_id` | UUID | FOREIGN KEY → `profiles(id)`, NOT NULL | Folder owner |
| `name` | TEXT | NOT NULL | Folder name |
| `is_favorites` | BOOLEAN | DEFAULT FALSE | Special flag for favorites folder |
| `created_at` | TIMESTAMP | DEFAULT NOW() | Folder creation timestamp |

**Foreign Keys:**
- `user_id` → `profiles(id)` ON DELETE CASCADE

**Notes:**
- `is_favorites` allows for a special "Favorites" folder per user
- Simple structure optimized for quick folder organization

---

### 4. `outfits`

Generated outfit combinations with AI try-on visualizations.

| Column | Type | Constraints | Description |
|--------|------|-------------|-------------|
| `id` | UUID | PRIMARY KEY | Unique outfit identifier |
| `user_id` | UUID | FOREIGN KEY → `profiles(id)`, NOT NULL | Creator of the outfit |
| `occasion` | TEXT | NOT NULL | Context: casual, formal, business, party, workout, etc. |
| `weather_context` | TEXT | NULLABLE | Conditions: sunny, rainy, snowy, windy, cold, hot, mild |
| `created_at` | TIMESTAMP | DEFAULT NOW() | Outfit creation timestamp |
| `image_url` | TEXT | NULLABLE | Generated outfit visualization (AI try-on image) |
| `clothing_items` | JSONB | DEFAULT '[]' | Array of clothing item references |
| `title` | TEXT | NULLABLE | User-defined outfit name |
| `folder_id` | UUID | FOREIGN KEY → `outfit_folders(id)`, NULLABLE | Optional organization folder |
| `is_favorite` | BOOLEAN | DEFAULT FALSE | Quick access flag |

**Clothing Items JSON Structure:**
```json
[
  {
    "id": "550e8400-e29b-41d4-a716-446655440000",
    "type": "shirt",
    "color": "white",
    "image_url": "clothes/user123/item550_processed.jpg"
  },
  {
    "id": "660e8400-e29b-41d4-a716-446655440001",
    "type": "jeans",
    "color": "blue",
    "image_url": "clothes/user123/item660_processed.jpg"
  }
]
```

**Foreign Keys:**
- `user_id` → `profiles(id)` ON DELETE CASCADE
- `folder_id` → `outfit_folders(id)` ON DELETE SET NULL

**RLS Policy:**
- Users can only access their own outfits

---

### 5. `daily_outfits`

Cached daily outfit recommendations with weather context.

| Column | Type | Constraints | Description |
|--------|------|-------------|-------------|
| `id` | UUID | PRIMARY KEY | Unique recommendation identifier |
| `user_id` | UUID | FOREIGN KEY → `auth.users(id)`, NOT NULL | User receiving recommendation |
| `outfit_date` | DATE | NOT NULL | Recommendation date |
| `status` | TEXT | DEFAULT 'pending' | State: pending, computing, completed, failed |
| `outfits` | JSONB | NULLABLE | Array of outfit suggestions |
| `created_at` | TIMESTAMP | DEFAULT NOW() | Generation timestamp |
| `updated_at` | TIMESTAMP | DEFAULT NOW() | Last update timestamp |

**Unique Constraint:** `(user_id, outfit_date)` - One recommendation per user per day

**Outfits JSON Structure:**
```json
[
  {
    "title": "Sunny Day Vibes",
    "description": "Perfect for warm weather with light breeze",
    "occasion": "casual",
    "weather_context": "sunny",
    "items": [
      {
        "id": "uuid-of-item",
        "type": "shirt",
        "color": "white",
        "image_url": "storage-path"
      }
    ],
    "image_url": "outfits/user123/daily_outfit_1.jpg",
    "reasoning": "Lightweight materials ideal for 25°C sunny weather"
  }
]
```

**Constraints:**
- `status` must be one of: 'pending', 'computing', 'completed', 'failed'

**Foreign Keys:**
- `user_id` → `auth.users(id)` ON DELETE CASCADE

**Indexes:**
- Unique index on `(user_id, outfit_date)`

---

## 🔗 Relationships

```
PROFILES (1) ──→ (*) OUTFIT_FOLDERS
PROFILES (1) ──→ (*) OUTFITS

AUTH.USERS (1) ──→ (1) PROFILES
AUTH.USERS (1) ──→ (*) CLOTHING_ITEMS
AUTH.USERS (1) ──→ (*) DAILY_OUTFITS

OUTFIT_FOLDERS (1) ──→ (*) OUTFITS
OUTFITS (*) ──→ (*) CLOTHING_ITEMS  [via JSONB array references]
```

**Note:** This schema uses a **denormalized approach** where outfit-item relationships are stored as JSONB arrays within the `outfits` table, rather than using a separate junction table. This optimizes for read performance and simplifies queries.

---

## 🔐 Security

### Row Level Security (RLS) Policies

All tables implement RLS to ensure data privacy:

```sql
-- Example RLS policies for clothing_items
CREATE POLICY "Users can view own clothing items"
  ON clothing_items FOR SELECT
  USING (auth.uid() = user_id);

CREATE POLICY "Users can insert own clothing items"
  ON clothing_items FOR INSERT
  WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update own clothing items"
  ON clothing_items FOR UPDATE
  USING (auth.uid() = user_id);

CREATE POLICY "Users can delete own clothing items"
  ON clothing_items FOR DELETE
  USING (auth.uid() = user_id);
```

Similar policies exist for all tables, ensuring users can only access their own data.

---

## 📦 Storage Buckets

### Supabase Storage Structure

```
clothes/
  ├── {user_id}/
  │   ├── {item_id}_original.jpg
  │   └── {item_id}_processed.jpg

outfits/
  ├── {user_id}/
  │   └── {outfit_id}_tryon.jpg

avatars/
  ├── {user_id}/
  │   ├── original.jpg
  │   └── processed.jpg
```

**Storage Policies:**
- Users can only upload/access files in their own `user_id` directories
- Public read access for processed images (based on app requirements)
- 10MB max file size per upload

---

## 🔄 Database Triggers

### Auto-updated Timestamps

```sql
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER update_daily_outfits_updated_at
    BEFORE UPDATE ON daily_outfits
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();
```

---

## 📈 Design Decisions

### Why JSONB for Outfit Items?

The schema stores clothing item references in outfits as a JSONB array rather than using a junction table. This design choice offers:

**Advantages:**
- ✅ Simpler queries (no joins required)
- ✅ Faster reads (single table access)
- ✅ Atomic outfit updates
- ✅ Easier to version/snapshot outfits

**Trade-offs:**
- ❌ Slightly more complex updates when item data changes
- ❌ Less normalized (item data duplicated)

This is appropriate for StAIlist because:
1. Outfits are relatively static once created
2. Read performance is critical for the user experience
3. The app prioritizes quick outfit browsing over frequent editing

---

## 🧪 Sample Data

### Example Clothing Item

```json
{
  "id": "550e8400-e29b-41d4-a716-446655440000",
  "user_id": "123e4567-e89b-12d3-a456-426614174000",
  "type": "shirt",
  "color": "white",
  "material": "cotton",
  "season": "all_season",
  "ai_attributes": {
    "style": "casual",
    "fit": "regular",
    "formality": "low",
    "pattern": "solid",
    "confidence_score": 0.95
  },
  "image_url": "clothes/user123/item550_processed.jpg",
  "created_at": "2024-01-15T10:30:00Z"
}
```

### Example Outfit

```json
{
  "id": "660e8400-e29b-41d4-a716-446655440001",
  "user_id": "123e4567-e89b-12d3-a456-426614174000",
  "title": "Business Casual Friday",
  "occasion": "business",
  "weather_context": "mild",
  "clothing_items": [
    {
      "id": "550e8400-e29b-41d4-a716-446655440000",
      "type": "shirt",
      "color": "white",
      "image_url": "clothes/user123/item550.jpg"
    },
    {
      "id": "770e8400-e29b-41d4-a716-446655440002",
      "type": "pants",
      "color": "navy",
      "image_url": "clothes/user123/item770.jpg"
    }
  ],
  "image_url": "outfits/user123/outfit660_tryon.jpg",
  "folder_id": "770e8400-e29b-41d4-a716-446655440003",
  "is_favorite": true,
  "created_at": "2024-01-16T09:00:00Z"
}
```

---

## 🔍 Common Queries

### Get User's Complete Wardrobe

```sql
SELECT *
FROM clothing_items
WHERE user_id = auth.uid()
ORDER BY created_at DESC;
```

### Get Outfit with All Item Details

```sql
SELECT 
  o.*,
  ci.id as item_id,
  ci.type,
  ci.color,
  ci.image_url as item_image_url
FROM outfits o
CROSS JOIN LATERAL jsonb_array_elements(o.clothing_items) as item_ref
JOIN clothing_items ci ON ci.id = (item_ref->>'id')::uuid
WHERE o.id = '660e8400-e29b-41d4-a716-446655440001';
```

### Get Today's Outfit Recommendations

```sql
SELECT *
FROM daily_outfits
WHERE user_id = auth.uid()
  AND outfit_date = CURRENT_DATE
  AND status = 'completed';
```

### Get User's Favorite Outfits

```sql
SELECT *
FROM outfits
WHERE user_id = auth.uid()
  AND is_favorite = true
ORDER BY created_at DESC;
```
**Last Updated:** February 2026  
**Database Version:** PostgreSQL 15 (Supabase)  
**Schema Version:** 1.0.0