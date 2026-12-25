---
name: bun-backend
description: Bun and TypeScript backend patterns for API routes, Zod validation, typed middleware, error envelopes, Redis caching, pg pooling, and graceful shutdown.
user-invocable: false
---

# Bun Backend Patterns

Backend architecture patterns for Bun/TypeScript services, aligned with `api-design` (`/api/v1/...`, `{ error: { code, message, details? } }`, `400` malformed JSON, `422` validation errors, cursor pagination, `?sort=-created_at`).

## When to Activate

- Writing API routes in Bun or TypeScript
- Implementing middleware, validation, or error handling in TS backends
- Working with Zod schemas for request/response validation
- Adding caching layers (Redis, in-memory)
- Structuring a Bun/TS backend service

## API Route Patterns

### Bun.serve Handler

```typescript
const server = Bun.serve({
  port: env.PORT,
  async fetch(req) {
    const url = new URL(req.url)
    if (url.pathname === "/api/v1/markets" && req.method === "GET") {
      return handleListMarkets(req)
    }
    return errorResponse("not_found", "Route not found", 404)
  },
})
```

### Response Helpers (aligned with `api-design`)

```typescript
interface ErrorDetail {
  field: string
  issue: string
}

function jsonResponse<T>(data: T, status = 200, headers?: HeadersInit): Response {
  return new Response(JSON.stringify(data), {
    status,
    headers: { "Content-Type": "application/json", ...headers },
  })
}

function errorResponse(code: string, message: string, status: number, details?: ErrorDetail[]): Response {
  return jsonResponse({ error: { code, message, ...(details ? { details } : {}) } }, status)
}
```

## Validation with Zod

```typescript
import { z } from "zod"

const CreateMarketSchema = z.object({
  name: z.string().min(1).max(200),
  description: z.string().min(1).max(2000),
  // Zod v4: z.iso.datetime(); Zod v3: z.string().datetime()
  endDate: z.iso.datetime(),
  categories: z.array(z.string().min(1)).min(1),
})

type CreateMarket = z.infer<typeof CreateMarketSchema>

async function handleCreateMarket(req: Request, ctx: RequestContext): Promise<Response> {
  let body: unknown
  try {
    body = await req.json()
  } catch {
    return errorResponse("bad_request", "Request body must be valid JSON", 400)
  }

  const result = CreateMarketSchema.safeParse(body)
  if (!result.success) {
    const details = result.error.issues.map((i) => ({
      field: i.path.join("."),
      issue: i.message,
    }))
    return errorResponse("validation_error", "Request validation failed", 422, details)
  }

  try {
    const market = await marketService.create(result.data, ctx.user.id)
    return jsonResponse({ data: market }, 201, { Location: `/api/v1/markets/${market.id}` })
  } catch (err) {
    return handleError(err)
  }
}
```

### Shared Schema Patterns

```typescript
const PaginationSchema = z.object({
  cursor: z.string().optional(),
  limit: z.coerce.number().int().min(1).max(100).default(20),
})

const ListMarketsSchema = PaginationSchema.extend({
  // Prefix "-" for descending (e.g. "-created_at,name"); allowlist before SQL
  sort: z.enum(["created_at", "-created_at", "name", "-name"]).default("-created_at"),
  status: z.enum(["active", "resolved", "closed"]).optional(),
})
```

## Middleware Pattern (Typed Context, No `as any`)

```typescript
interface AuthUser {
  id: string
  role: string
}

interface RequestContext {
  user?: AuthUser
}

type Handler = (req: Request, ctx: RequestContext) => Promise<Response>
type Middleware = (next: Handler) => Handler

function withAuth(next: Handler): Handler {
  return async (req, ctx) => {
    const header = req.headers.get("authorization")
    const match = header?.match(/^Bearer\s+(.+)$/i)
    if (!match) {
      return errorResponse("unauthorized", "Missing or invalid Authorization header", 401)
    }

    try {
      const user = await verifyToken(match[1])
      if (!user) return errorResponse("unauthorized", "Invalid token", 401)
      return next(req, { ...ctx, user })
    } catch {
      return errorResponse("unauthorized", "Invalid or expired token", 401)
    }
  }
}

function chain(...middlewares: Middleware[]): Middleware {
  return (handler) => middlewares.reduceRight((h, mw) => mw(h), handler)
}
```

## Service Layer

```typescript
interface MarketService {
  list(filters: ListMarketsInput): Promise<{ data: Market[]; nextCursor: string | null }>
  get(id: string): Promise<Market>
  create(input: CreateMarket, ownerId: string): Promise<Market>
}

class MarketServiceImpl implements MarketService {
  constructor(private repo: MarketRepository, private cache: CacheService) {}

  async get(id: string): Promise<Market> {
    const cached = await this.cache.get<Market>(`market:${id}`)
    if (cached) return cached

    const market = await this.repo.findById(id)
    if (!market) throw new AppError("Market not found", 404, "not_found")

    await this.cache.set(`market:${id}`, market, 300)
    return market
  }
}
```

## Error Handling

```typescript
class AppError extends Error {
  constructor(message: string, public statusCode: number, public code = "app_error") {
    super(message)
  }
}

function handleError(err: unknown): Response {
  if (err instanceof AppError) {
    return errorResponse(err.code, err.message, err.statusCode)
  }
  if (err instanceof z.ZodError) {
    const details = err.issues.map((i) => ({ field: i.path.join("."), issue: i.message }))
    return errorResponse("validation_error", "Request validation failed", 422, details)
  }
  console.error("Unexpected error:", err)
  return errorResponse("internal_error", "Internal server error", 500)
}
```

## Caching

Use the API matching your Redis client (`Bun.redis` built-in uses `set(key, value, "EX", ttlSeconds)`; `node-redis` v4+ uses `set(key, value, { EX: ttlSeconds })`).

```typescript
interface CacheService {
  get<T>(key: string): Promise<T | null>
  set(key: string, value: unknown, ttlSeconds: number): Promise<void>
  del(key: string): Promise<void>
}

class RedisCacheService implements CacheService {
  constructor(private redis: { get(k: string): Promise<string | null>; set(k: string, v: string, mode: "EX", ttl: number): Promise<unknown>; del(k: string): Promise<unknown> }) {}

  async get<T>(key: string): Promise<T | null> {
    const data = await this.redis.get(key)
    if (!data) return null
    try {
      return JSON.parse(data) as T
    } catch {
      await this.redis.del(key)
      return null
    }
  }

  async set(key: string, value: unknown, ttlSeconds: number): Promise<void> {
    await this.redis.set(key, JSON.stringify(value), "EX", ttlSeconds)
  }

  async del(key: string): Promise<void> {
    await this.redis.del(key)
  }
}
```

## Database Access (PostgreSQL)

```typescript
import { Pool } from "pg"

const pool = new Pool({ connectionString: env.DATABASE_URL })
pool.on("error", (err) => {
  console.error("Unexpected idle PostgreSQL client error:", err)
})

class PgMarketRepo implements MarketRepository {
  async findById(id: string): Promise<Market | null> {
    const { rows } = await pool.query(
      "SELECT id, name, status, created_at FROM markets WHERE id = $1",
      [id],
    )
    return rows[0] ?? null
  }
}
```

## Graceful Shutdown

Await `server.stop()` (drains in-flight requests) and `pool.end()` before exiting:

```typescript
let shuttingDown = false

async function shutdown(signal: string): Promise<void> {
  if (shuttingDown) return
  shuttingDown = true
  console.log(`Received ${signal}, shutting down...`)
  await server.stop()
  await pool.end()
  process.exit(0)
}

process.on("SIGTERM", () => void shutdown("SIGTERM"))
process.on("SIGINT", () => void shutdown("SIGINT"))
```

## Configuration

```typescript
import { z } from "zod"

const EnvSchema = z.object({
  PORT: z.coerce.number().default(3000),
  DATABASE_URL: z.string().url(),
  REDIS_URL: z.string().url().optional(),
  LOG_LEVEL: z.enum(["debug", "info", "warn", "error"]).default("info"),
  NODE_ENV: z.enum(["development", "production", "test"]).default("development"),
})

export const env = EnvSchema.parse(process.env)
```

## Related Skills

- `bun-runtime` — Bun runtime specifics and APIs
- `typescript-standards` — Naming and linting conventions
- `api-design` — Canonical API contract and error envelope
- `postgres-patterns` — Database query optimization and schema design
