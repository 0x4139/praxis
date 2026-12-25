---
name: api-design
description: REST API contract conventions covering resource naming, HTTP status codes, structured error envelopes, cursor pagination, filtering/sorting, versioning, and rate limiting. Full examples live in examples.md.
user-invocable: false
---

# API Design Patterns

Canonical HTTP API contract shared across `bun-backend`, `go-backend`, and `api-design`. Copy-ready handler, pagination, and rate-limiting examples live in `examples.md`.

## When to Activate

- Designing or reviewing REST API endpoints and contracts
- Standardizing error envelopes, status codes, pagination, filtering, or sorting
- Planning API versioning or deprecation headers
- Defining auth/rate-limit headers for public or internal APIs

## Resource & URL Design

- Use versioned plural noun paths: `/api/v1/users`, `/api/v1/orders/{id}/items`.
- Keep nesting shallow (max 2 levels). Avoid verbs in URLs except rare action sub-resources (`POST /api/v1/orders/{id}/cancel`).
- Use HTTP methods semantically: `GET` (safe read), `POST` (create), `PUT` (full replace), `PATCH` (partial update), `DELETE` (remove).

## Canonical Status Codes

| Code | Meaning | When |
|------|---------|------|
| `200` | OK | Successful `GET`, `PUT`, `PATCH` |
| `201` | Created | Successful `POST` creating a resource (include `Location` header) |
| `204` | No Content | Successful `DELETE` or action with empty body |
| `400` | Bad Request | Malformed JSON, invalid query syntax, missing required header |
| `401` | Unauthorized | Missing, malformed, or invalid auth credential |
| `403` | Forbidden | Authenticated, lacks permission (prefer `404` on private resources to avoid existence oracle) |
| `404` | Not Found | Resource does not exist (or hidden for tenant/owner isolation) |
| `409` | Conflict | Unique constraint violation, invalid state transition, stale version |
| `422` | Unprocessable Entity | Valid JSON that fails semantic/schema validation |
| `429` | Too Many Requests | Rate limit exceeded (include `Retry-After`) |
| `500` | Internal Server Error | Unexpected failure (never leak stack traces, SQL, or struct tags) |

## Canonical Error Envelope

Every non-2xx JSON response uses one shape across Go and TypeScript services:

```json
{
  "error": {
    "code": "validation_error",
    "message": "Request validation failed",
    "details": [
      { "field": "email", "issue": "must be a valid email address" }
    ]
  }
}
```

`code` is a stable `snake_case` machine identifier; `message` is safe for humans; `details` is optional.

## Pagination, Filtering & Sorting

- **Cursor pagination (default for growing lists):** `?cursor=<opaque>&limit=20` (enforce server max, e.g., `100`). Sort with a deterministic tie-breaker (`ORDER BY created_at DESC, id DESC`).
- **Offset pagination (only for small/admin tables with total count):** `?page=1&per_page=20`.
- **Filtering:** flat query parameters for exact match (`?status=open`), suffixed operators only when needed (`?created_after=...`).
- **Sorting:** `?sort=-created_at,name` (`-` prefix for descending). Always allowlist sortable column names before building SQL.

## Auth & Rate Limiting Headers

- Bearer tokens: `Authorization: Bearer <token>` (validate the scheme explicitly, case-insensitively).
- API keys: `X-API-Key: <key>` (never commit live-looking vendor prefixes like `sk_live_` in examples or tests).
- Rate limit responses: `X-RateLimit-Limit`, `X-RateLimit-Remaining`, `X-RateLimit-Reset`, plus `Retry-After` on `429`.

## Versioning & Deprecation

- Path versioning (`/api/v1/...`, `/api/v2/...`) for breaking changes. Additive optional fields stay inside the current major version.
- Mark deprecated endpoints with RFC 8594/9110 headers using valid HTTP-dates (verify day of week):
  ```http
  Deprecation: true
  Sunset: Thu, 01 Jan 2026 00:00:00 GMT
  Link: </api/v2/users>; rel="successor-version"
  ```

## Security Checklist

- Authenticate every non-public route before reading/returning data.
- Enforce body size limits (`http.MaxBytesReader` in Go, byte limit in Node/Bun).
- Return explicit column projections — never `SELECT *` on tables holding password hashes, tokens, or internal metadata.
- Catch malformed JSON explicitly and return `400` (not `500`).
- Use idempotency keys (`Idempotency-Key`) for non-idempotent financial or mutating `POST` operations.

## Related Skills

- `bun-backend` — Bun/TypeScript implementation of this contract
- `go-backend` — Go `net/http` implementation of this contract
- `postgres-patterns` — Indexing for cursor pagination and RLS
- `project-management` — Formal endpoint specs (`REQ-`/`AC-`)
