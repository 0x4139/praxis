---
name: postgres-patterns
description: PostgreSQL patterns for query optimization, indexing, schema design, Row Level Security, and anti-pattern detection. Covers standard PostgreSQL (with Supabase-specific notes called out).
user-invocable: false
---

# PostgreSQL Patterns

Quick reference for PostgreSQL best practices. For deep reviews, use the `database` agent.

## When to Activate

- Writing SQL queries or designing schemas
- Troubleshooting slow queries or missing indexes
- Implementing Row Level Security (RLS)
- Reviewing PostgreSQL configuration and connection pooling

## Quick Reference

### Index Cheat Sheet

Use `CONCURRENTLY` on existing production tables (outside a transaction block; see `database-migrations`).

| Query Pattern | Index Type | Example |
|--------------|------------|---------|
| `WHERE col = value` | B-tree (default) | `CREATE INDEX CONCURRENTLY idx ON t (col)` |
| `WHERE col > value` | B-tree | `CREATE INDEX CONCURRENTLY idx ON t (col)` |
| `WHERE a = x AND b > y` | Composite | `CREATE INDEX CONCURRENTLY idx ON t (a, b)` |
| `WHERE jsonb @> '{}'` | GIN | `CREATE INDEX CONCURRENTLY idx ON t USING gin (col)` |
| `WHERE tsv @@ query` | GIN | `CREATE INDEX CONCURRENTLY idx ON t USING gin (col)` |
| Time-series ranges | BRIN | `CREATE INDEX CONCURRENTLY idx ON t USING brin (col)` |

### Data Type Quick Reference

| Use Case | Correct Type | Avoid |
|----------|-------------|-------|
| IDs | `bigint` (`GENERATED ALWAYS AS IDENTITY`) | `int`, random UUIDv4 PK |
| Strings | `text` | `varchar(255)` without domain limit |
| Timestamps | `timestamptz` | `timestamp` without time zone |
| Money | `numeric(12,2)` (or larger/minor-unit `bigint`) | `float` / `double precision` |
| Flags | `boolean` | `varchar`, `int` |

### Common Patterns

**Composite Index Order:**
```sql
-- Equality columns first, then range columns
CREATE INDEX CONCURRENTLY idx_orders_status_created ON orders (status, created_at);
```

**Covering Index:**
```sql
CREATE INDEX CONCURRENTLY idx_users_email_cov ON users (email) INCLUDE (name, created_at);
```

**Partial Index:**
```sql
CREATE INDEX CONCURRENTLY idx_users_active_email ON users (email) WHERE deleted_at IS NULL;
```

**RLS Policy (Standard PostgreSQL):**
```sql
ALTER TABLE orders ENABLE ROW LEVEL SECURITY;

-- Set per transaction via: SELECT set_config('app.current_user_id', $1, true);
-- Wrap the session lookup in (SELECT ...) so Postgres evaluates it once per statement.
CREATE POLICY orders_tenant_isolation ON orders
  USING (user_id = (SELECT current_setting('app.current_user_id', true)::bigint))
  WITH CHECK (user_id = (SELECT current_setting('app.current_user_id', true)::bigint));
```

*(Supabase only: substitute `auth.uid()` for `current_setting(...)` — `auth.uid()` does not exist in vanilla PostgreSQL.)*

**UPSERT:**
```sql
INSERT INTO settings (user_id, key, value)
VALUES ($1, $2, $3)
ON CONFLICT (user_id, key)
DO UPDATE SET value = EXCLUDED.value;
```

**Cursor Pagination:**
```sql
SELECT id, name, created_at
FROM products
WHERE (created_at, id) < ($1, $2)
ORDER BY created_at DESC, id DESC
LIMIT $3;
```

**Queue Processing:**
```sql
UPDATE jobs SET status = 'processing'
WHERE id = (
  SELECT id FROM jobs WHERE status = 'pending'
  ORDER BY created_at LIMIT 1
  FOR UPDATE SKIP LOCKED
) RETURNING id, status, payload;
```

### Anti-Pattern Detection

```sql
-- Find foreign keys lacking a valid, non-partial index whose LEADING columns cover the FK
SELECT c.conrelid::regclass AS table_name,
       c.conname AS constraint_name,
       array_agg(a.attname ORDER BY u.ord) AS fk_columns
FROM pg_constraint c
JOIN LATERAL unnest(c.conkey) WITH ORDINALITY AS u(attnum, ord) ON true
JOIN pg_attribute a ON a.attrelid = c.conrelid AND a.attnum = u.attnum
WHERE c.contype = 'f'
  AND NOT EXISTS (
    SELECT 1 FROM pg_index i
    WHERE i.indrelid = c.conrelid
      AND i.indisvalid
      AND i.indpred IS NULL
      AND (i.indkey::int2[])[0:array_length(c.conkey, 1) - 1] = c.conkey
  )
GROUP BY c.conrelid, c.conname;

-- Find slow queries (requires shared_preload_libraries = 'pg_stat_statements' + restart)
SELECT query, mean_exec_time, calls
FROM pg_stat_statements
WHERE mean_exec_time > 100
ORDER BY mean_exec_time DESC
LIMIT 20;

-- Check table bloat by both count and dead-tuple ratio
SELECT relname,
       n_live_tup,
       n_dead_tup,
       round(100.0 * n_dead_tup / NULLIF(n_live_tup + n_dead_tup, 0), 2) AS dead_pct,
       last_autovacuum
FROM pg_stat_user_tables
WHERE n_dead_tup > 1000
  AND n_dead_tup::float / NULLIF(n_live_tup + n_dead_tup, 0) > 0.05
ORDER BY dead_pct DESC;
```

### Configuration Template

```sql
-- Requires FULL server restart (pg_reload_conf() will NOT apply these):
ALTER SYSTEM SET max_connections = 100;
ALTER SYSTEM SET shared_preload_libraries = 'pg_stat_statements';

-- Reloadable with SELECT pg_reload_conf():
ALTER SYSTEM SET work_mem = '8MB';
ALTER SYSTEM SET idle_in_transaction_session_timeout = '30s';
ALTER SYSTEM SET statement_timeout = '30s';

SELECT pg_reload_conf();

-- After restart with shared_preload_libraries set:
CREATE EXTENSION IF NOT EXISTS pg_stat_statements;

-- Security defaults (Postgres 15+ already revokes CREATE on public from PUBLIC).
-- Always grant USAGE explicitly to the application role or queries fail.
REVOKE ALL ON SCHEMA public FROM PUBLIC;
GRANT USAGE ON SCHEMA public TO app_role;
```

## Related

- Agent: `database` — Database review workflow
- Skill: `go-backend` / `bun-backend` — Backend patterns
- Skill: `database-migrations` — Zero-downtime schema changes and rollbacks
