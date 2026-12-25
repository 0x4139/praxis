---
name: database-migrations
description: Database migration best practices for schema changes, data migrations, rollbacks, and zero-downtime deployments with PostgreSQL and sqlc.
user-invocable: false
---

# Database Migration Patterns

Safe, reversible database schema changes for production systems.

## When to Activate

- Creating or altering database tables
- Adding/removing columns or indexes
- Running data migrations (backfill, transform)
- Planning zero-downtime schema changes
- Setting up migration tooling for a new project

## Core Principles

1. **Every change is a migration** — never alter production databases manually
2. **Migrations are forward-only in production** — rollbacks use new forward migrations
3. **Schema and data migrations are separate** — never mix DDL and DML in one migration
4. **Test migrations against production-sized data** — a migration that works on 100 rows may lock on 10M
5. **Migrations are immutable once deployed** — never edit a migration that has run in production

## Migration Safety Checklist

Before applying any migration:

- [ ] Migration has both UP and DOWN (or is explicitly marked irreversible)
- [ ] No full table locks on large tables (use concurrent operations)
- [ ] New columns have defaults or are nullable (never add NOT NULL without default)
- [ ] Indexes created concurrently (not inline with CREATE TABLE for existing tables)
- [ ] Data backfill is a separate migration from schema change
- [ ] Tested against a copy of production data
- [ ] Rollback plan documented

## PostgreSQL Patterns

### Adding a Column Safely

```sql
-- GOOD: Nullable column (metadata-only, still takes brief ACCESS EXCLUSIVE lock; set lock_timeout)
SET lock_timeout = '5s';
ALTER TABLE users ADD COLUMN avatar_url TEXT;

-- GOOD: Column with non-volatile default (Postgres 11+ is metadata-only; volatile defaults like random() rewrite the table)
SET lock_timeout = '5s';
ALTER TABLE users ADD COLUMN is_active BOOLEAN NOT NULL DEFAULT true;

-- BAD: NOT NULL without default on a non-empty table fails immediately with "contains null values"
ALTER TABLE users ADD COLUMN role TEXT NOT NULL;
```

### Adding an Index Without Downtime

```sql
-- BAD: Blocks writes on large tables
CREATE INDEX idx_users_email ON users (email);

-- GOOD: Non-blocking, allows concurrent writes
CREATE INDEX CONCURRENTLY idx_users_email ON users (email);

-- Note: CONCURRENTLY cannot run inside a transaction block
-- Most migration tools need special handling for this
```

### Renaming a Column (Zero-Downtime: Expand → Migrate → Contract)

Never rename directly in production:

```sql
-- Step 1 (migration 001): Add new nullable column
SET lock_timeout = '5s';
ALTER TABLE users ADD COLUMN display_name TEXT;

-- Step 2 (deploy app): Dual-write both username and display_name; still read username

-- Step 3 (separate backfill script outside a migration TX): Backfill rows where display_name IS NULL

-- Step 4 (deploy app): Read from display_name (keep writing username for safe rollback)

-- Step 5 (deploy app): Stop writing username and remove all code references

-- Step 6 (migration 002): Drop old column
SET lock_timeout = '5s';
ALTER TABLE users DROP COLUMN username;
```

### Removing a Column Safely

```sql
-- Step 1: Remove all application references to the column
-- Step 2: Deploy application without the column reference
-- Step 3: Drop column in next migration
SET lock_timeout = '5s';
ALTER TABLE orders DROP COLUMN legacy_status;
-- (If using an ORM like Django, separate model-state removal from the DROP COLUMN migration.)
```

### Large Data Backfills (Run Outside a Single Migration Transaction)

Do **not** use `COMMIT;` inside a migration tool's transaction block (fails with `invalid transaction termination`), and do **not** combine `FOR UPDATE SKIP LOCKED` with `EXIT WHEN rows_updated = 0` (exits early if remaining rows are transiently locked). Drive batches by keyset cursor from a script or worker:

```sql
-- Execute repeatedly from a script/job (each batch is its own transaction),
-- advancing $1 to the returned max_id until no rows have id > $1:
WITH batch AS (
  SELECT id
  FROM users
  WHERE id > $1
  ORDER BY id
  LIMIT 5000
),
updated AS (
  UPDATE users u
  SET normalized_email = LOWER(u.email)
  FROM batch b
  WHERE u.id = b.id AND u.normalized_email IS NULL
  RETURNING u.id
)
SELECT COALESCE((SELECT max(id) FROM batch), 0) AS next_cursor,
       (SELECT count(*) FROM batch) AS scanned,
       (SELECT count(*) FROM updated) AS updated_count;
```

## sqlc (Go)

sqlc generates type-safe Go code from SQL. Schema changes use plain SQL migration files.

### Project Structure (`goose` single-file format)

```
db/
├── migrations/
│   ├── 001_create_users.sql
│   └── 002_add_user_avatar.sql
├── queries/
│   ├── users.sql
│   └── markets.sql
└── sqlc.yaml
```

*(If using `golang-migrate` instead, split into `001_create_users.up.sql` / `.down.sql` without `-- +goose` annotations, and run `migrate` — never point `goose` at `.up.sql`/`.down.sql` files.)*

### sqlc Configuration

```yaml
# sqlc.yaml
version: "2"
sql:
  - engine: "postgresql"
    queries: "db/queries/"
    schema: "db/migrations/"
    gen:
      go:
        package: "db"
        out: "internal/db"
        sql_package: "pgx/v5"
        emit_json_tags: true
        emit_empty_slices: true
```

### Migration Files (`goose`)

```sql
-- db/migrations/001_create_users.sql
-- +goose Up
CREATE TABLE users (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    email TEXT NOT NULL UNIQUE,   -- UNIQUE already creates a B-tree index; do not add a duplicate
    name TEXT NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- +goose Down
DROP TABLE IF EXISTS users;
```

```sql
-- db/migrations/002_add_user_avatar.sql
-- +goose NO TRANSACTION
-- +goose Up
SET lock_timeout = '5s';
ALTER TABLE users ADD COLUMN avatar_url TEXT;
CREATE INDEX CONCURRENTLY idx_users_avatar ON users (avatar_url) WHERE avatar_url IS NOT NULL;

-- +goose Down
DROP INDEX CONCURRENTLY IF EXISTS idx_users_avatar;
ALTER TABLE users DROP COLUMN IF EXISTS avatar_url;
```

### Query Files

```sql
-- db/queries/users.sql

-- name: GetUser :one
SELECT id, email, name, avatar_url, created_at
FROM users WHERE id = $1;

-- name: ListUsers :many
SELECT id, email, name, created_at
FROM users ORDER BY created_at DESC LIMIT $1 OFFSET $2;

-- name: CreateUser :one
INSERT INTO users (email, name)
VALUES ($1, $2) RETURNING *;

-- name: UpdateUserAvatar :exec
UPDATE users SET avatar_url = $1 WHERE id = $2;
```

### Workflow

```bash
# Generate Go code from queries and schema
sqlc generate

# Verify queries without generating (CI)
sqlc vet

# Apply migrations with goose
goose -dir db/migrations postgres "$DATABASE_URL" up
```

### Using Generated Code

```go
pool, err := pgxpool.New(ctx, os.Getenv("DATABASE_URL"))
if err != nil {
    return fmt.Errorf("connect db: %w", err)
}
defer pool.Close()
queries := db.New(pool)

// Type-safe, no manual scanning
user, err := queries.GetUser(ctx, userID)
users, err := queries.ListUsers(ctx, db.ListUsersParams{Limit: 20, Offset: 0})
```

## Zero-Downtime Migration Strategy

For critical production changes, follow the expand-contract pattern:

```
Phase 1: EXPAND
  - Add new column/table (nullable or with default)
  - Deploy: app writes to BOTH old and new
  - Backfill existing data

Phase 2: MIGRATE
  - Deploy: app reads from NEW, writes to BOTH
  - Verify data consistency

Phase 3: CONTRACT
  - Deploy: app only uses NEW
  - Drop old column/table in separate migration
```

### Timeline Example

```
Day 1: Migration adds new_status column (nullable)
Day 1: Deploy app v2 — writes to both status and new_status
Day 2: Run backfill migration for existing rows
Day 3: Deploy app v3 — reads from new_status only
Day 7: Migration drops old status column
```

## Anti-Patterns

| Anti-Pattern | Why It Fails | Better Approach |
|-------------|-------------|-----------------|
| Manual SQL in production | No audit trail, unrepeatable | Always use migration files |
| Editing deployed migrations | Causes drift between environments | Create new migration instead |
| NOT NULL without default | Locks table, rewrites all rows | Add nullable, backfill, then add constraint |
| Inline index on large table | Blocks writes during build | CREATE INDEX CONCURRENTLY |
| Schema + data in one migration | Hard to rollback, long transactions | Separate migrations |
| Dropping column before removing code | Application errors on missing column | Remove code first, drop column next deploy |

## Related Skills

- `postgres-patterns` — Query optimization and schema design
- `go-backend` — Go backend patterns with pgx
- `bun-backend` — Bun/TS backend patterns
