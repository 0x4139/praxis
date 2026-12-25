# API Design Examples

Copy-ready patterns aligned with `SKILL.md` (versioned `/api/v1/...`, `{ error: { code, message, details? } }`, `400` malformed JSON, `422` validation failure, cursor pagination, explicit column projections).

## Cursor Pagination (SQL + JSON)

Always include a unique tie-breaker column (`id`) in `ORDER BY` and encode `(created_at, id)` in an opaque base64url cursor:

```sql
-- First page
SELECT id, email, name, created_at
FROM users
ORDER BY created_at DESC, id DESC
LIMIT $1;  -- request limit + 1 to detect has_more

-- Next page (decoded from cursor: $2 = last_created_at, $3 = last_id)
SELECT id, email, name, created_at
FROM users
WHERE (created_at, id) < ($2, $3)
ORDER BY created_at DESC, id DESC
LIMIT $1;
```

```json
{
  "data": [
    { "id": "usr_101", "email": "alice@example.com", "name": "Alice", "created_at": "2026-01-15T10:00:00Z" }
  ],
  "pagination": {
    "next_cursor": "MjAyNi0wMS0xNVQxMDowMDowMFp8dXNyXzEwMQ",
    "has_more": true
  }
}
```

## Express Handler (Auth + Try/Catch + IDOR-Safe 404)

```typescript
import type { NextFunction, Request, Response } from "express";

app.get("/api/v1/orders/:id", requireAuth, async (req: Request, res: Response, next: NextFunction) => {
  try {
    const order = await ordersRepo.findByIdForUser(req.params.id, req.user.id);
    if (!order) {
      // Return 404 for both missing and non-owned private resources to avoid leaking existence
      return res.status(404).json({
        error: { code: "not_found", message: "Order not found" },
      });
    }
    return res.json({ data: order });
  } catch (err) {
    return next(err);
  }
});
```

## Next.js App Router POST Handler (Auth + Malformed JSON + Validation + Projection)

```typescript
import { NextRequest, NextResponse } from "next/server";
import { z } from "zod";

const CreateUserSchema = z.object({
  email: z.string().email(),
  name: z.string().min(1).max(120),
});

export async function POST(req: NextRequest) {
  const session = await requireSession(req);
  if (!session) {
    return NextResponse.json(
      { error: { code: "unauthorized", message: "Authentication required" } },
      { status: 401 },
    );
  }

  let body: unknown;
  try {
    body = await req.json();
  } catch {
    return NextResponse.json(
      { error: { code: "bad_request", message: "Request body must be valid JSON" } },
      { status: 400 },
    );
  }

  const parsed = CreateUserSchema.safeParse(body);
  if (!parsed.success) {
    return NextResponse.json(
      {
        error: {
          code: "validation_error",
          message: "Request validation failed",
          details: parsed.error.issues.map((i) => ({
            field: i.path.join("."),
            issue: i.message,
          })),
        },
      },
      { status: 422 },
    );
  }

  try {
    const user = await createUser(parsed.data);
    return NextResponse.json(
      { data: { id: user.id, email: user.email, name: user.name, created_at: user.createdAt } },
      { status: 201, headers: { Location: `/api/v1/users/${user.id}` } },
    );
  } catch (err) {
    if (isUniqueViolation(err)) {
      return NextResponse.json(
        { error: { code: "conflict", message: "Email is already registered" } },
        { status: 409 },
      );
    }
    throw err;
  }
}
```

## API Key Header Example (Scanner-Safe Placeholder)

```http
GET /api/v1/projects HTTP/1.1
Host: api.example.com
X-API-Key: example_api_key_placeholder
```

## Deprecation Headers

```http
Deprecation: true
Sunset: Thu, 01 Jan 2026 00:00:00 GMT
Link: </api/v2/users>; rel="successor-version"
```
