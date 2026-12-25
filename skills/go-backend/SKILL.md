---
name: go-backend
description: Go backend patterns for net/http handlers, middleware, service structs, pgx/v5 repositories, error envelopes, validation, and graceful shutdown.
user-invocable: false
---

# Go Backend Patterns

Backend architecture patterns for Go 1.22+ services with PostgreSQL (`pgx/v5`), aligned with `api-design` (`/api/v1/...`, `{ "error": { "code", "message", "details"? } }`, `400` malformed JSON, `422` validation errors) and `go-patterns` (accept interfaces, return structs).

## When to Activate

- Writing HTTP handlers or middleware in Go
- Designing service and repository layers
- Working with PostgreSQL via `pgx/v5` or `sqlc`
- Mapping domain errors to canonical HTTP responses

## HTTP Handler Patterns

### Response Helpers (aligned with `api-design`)

Marshal before writing headers so encoding failures never leave a truncated `200`/`201` response:

```go
type ErrorDetail struct {
    Field string `json:"field"`
    Issue string `json:"issue"`
}

type ErrorBody struct {
    Code    string        `json:"code"`
    Message string        `json:"message"`
    Details []ErrorDetail `json:"details,omitempty"`
}

func (s *Server) respondJSON(w http.ResponseWriter, status int, data any) {
    payload, err := json.Marshal(data)
    if err != nil {
        s.logger.Error("marshal json response", "error", err)
        http.Error(w, `{"error":{"code":"internal_error","message":"internal error"}}`, http.StatusInternalServerError)
        return
    }
    w.Header().Set("Content-Type", "application/json")
    w.WriteHeader(status)
    if _, err := w.Write(payload); err != nil {
        s.logger.Warn("write response", "error", err)
    }
}

func (s *Server) respondError(w http.ResponseWriter, status int, code, message string, details ...ErrorDetail) {
    s.respondJSON(w, status, map[string]ErrorBody{
        "error": {Code: code, Message: message, Details: details},
    })
}
```

### Handler with Body Size Limit & Validation

```go
const maxRequestBodyBytes = 1 << 20 // 1 MiB

type CreateMarketRequest struct {
    Name        string   `json:"name" validate:"required,min=1,max=200"`
    Description string   `json:"description" validate:"required,min=1,max=2000"`
    EndDate     string   `json:"end_date" validate:"required,datetime=2006-01-02T15:04:05Z07:00"`
    Categories  []string `json:"categories" validate:"required,min=1,dive,min=1"`
}

func (s *Server) handleCreateMarket(w http.ResponseWriter, r *http.Request) {
    r.Body = http.MaxBytesReader(w, r.Body, maxRequestBodyBytes)
    var req CreateMarketRequest
    if err := json.NewDecoder(r.Body).Decode(&req); err != nil {
        s.respondError(w, http.StatusBadRequest, "bad_request", "invalid JSON request body")
        return
    }

    if err := s.validate.Struct(req); err != nil {
        s.respondError(w, http.StatusUnprocessableEntity, "validation_error", "request validation failed", formatValidationErrors(err)...)
        return
    }

    market, err := s.marketService.Create(r.Context(), req)
    if err != nil {
        s.handleServiceError(w, err)
        return
    }

    w.Header().Set("Location", fmt.Sprintf("/api/v1/markets/%d", market.ID))
    s.respondJSON(w, http.StatusCreated, map[string]any{"data": market})
}
```

`formatValidationErrors` maps `validator.ValidationErrors` entries to safe field names and messages — never return raw `err.Error()` (which leaks Go struct/tag names).

### Router Setup (Go 1.22+ stdlib)

```go
mux := http.NewServeMux()
mux.HandleFunc("GET /api/v1/markets", s.handleListMarkets)
mux.HandleFunc("GET /api/v1/markets/{id}", s.handleGetMarket)
mux.HandleFunc("POST /api/v1/markets", s.handleCreateMarket)
mux.HandleFunc("PATCH /api/v1/markets/{id}", s.handleUpdateMarket)
mux.HandleFunc("DELETE /api/v1/markets/{id}", s.handleDeleteMarket)
```

## Middleware Patterns

### Logging Middleware (Captures Status Code)

```go
type Middleware func(http.Handler) http.Handler

type statusRecorder struct {
    http.ResponseWriter
    status int
}

func (r *statusRecorder) WriteHeader(code int) {
    r.status = code
    r.ResponseWriter.WriteHeader(code)
}

func LoggingMiddleware(logger *slog.Logger) Middleware {
    return func(next http.Handler) http.Handler {
        return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
            start := time.Now()
            rec := &statusRecorder{ResponseWriter: w, status: http.StatusOK}
            next.ServeHTTP(rec, r)
            logger.Info("request",
                "method", r.Method,
                "path", r.URL.Path,
                "status", rec.status,
                "duration", time.Since(start),
            )
        })
    }
}
```

### Middleware Chain

```go
func Chain(middlewares ...Middleware) Middleware {
    return func(final http.Handler) http.Handler {
        for i := len(middlewares) - 1; i >= 0; i-- {
            final = middlewares[i](final)
        }
        return final
    }
}
```

## Service Layer (Accept Interfaces, Return Structs)

```go
type MarketRepository interface {
    FindByID(ctx context.Context, id int64) (*Market, error)
}

type MarketService struct {
    repo   MarketRepository
    cache  Cache
    logger *slog.Logger
}

func NewMarketService(repo MarketRepository, cache Cache, logger *slog.Logger) *MarketService {
    return &MarketService{repo: repo, cache: cache, logger: logger}
}
```

## Repository Layer (`pgx/v5`)

```go
type pgMarketRepo struct {
    pool *pgxpool.Pool
}

func (r *pgMarketRepo) FindByID(ctx context.Context, id int64) (*Market, error) {
    var m Market
    err := r.pool.QueryRow(ctx,
        `SELECT id, name, status, created_at FROM markets WHERE id = $1`, id,
    ).Scan(&m.ID, &m.Name, &m.Status, &m.CreatedAt)
    if errors.Is(err, pgx.ErrNoRows) {
        return nil, ErrNotFound
    }
    if err != nil {
        return nil, fmt.Errorf("find market %d: %w", id, err)
    }
    return &m, nil
}
```

### Transaction Helper

```go
func WithTx(ctx context.Context, pool *pgxpool.Pool, fn func(tx pgx.Tx) error) error {
    tx, err := pool.Begin(ctx)
    if err != nil {
        return fmt.Errorf("begin tx: %w", err)
    }
    defer func() {
        if err := tx.Rollback(ctx); err != nil && !errors.Is(err, pgx.ErrTxClosed) {
            slog.Warn("rollback tx", "error", err)
        }
    }()

    if err := fn(tx); err != nil {
        return err
    }
    return tx.Commit(ctx)
}
```

## Error Handling

```go
var (
    ErrNotFound     = errors.New("not found")
    ErrUnauthorized = errors.New("unauthorized")
    ErrForbidden    = errors.New("forbidden")
    ErrConflict     = errors.New("conflict")
)

func (s *Server) handleServiceError(w http.ResponseWriter, err error) {
    switch {
    case errors.Is(err, ErrNotFound):
        s.respondError(w, http.StatusNotFound, "not_found", "resource not found")
    case errors.Is(err, ErrUnauthorized):
        s.respondError(w, http.StatusUnauthorized, "unauthorized", "authentication required")
    case errors.Is(err, ErrForbidden):
        s.respondError(w, http.StatusForbidden, "forbidden", "forbidden")
    case errors.Is(err, ErrConflict):
        s.respondError(w, http.StatusConflict, "conflict", "resource conflict")
    default:
        var ve *ValidationError
        if errors.As(err, &ve) {
            s.respondError(w, http.StatusUnprocessableEntity, "validation_error", ve.Message, ve.Details...)
            return
        }
        s.logger.Error("internal error", "error", err)
        s.respondError(w, http.StatusInternalServerError, "internal_error", "internal error")
    }
}
```

## Graceful Shutdown

Set `ReadHeaderTimeout` on `http.Server` (prevents Slowloris / `gosec G112`) and ignore `http.ErrServerClosed`:

```go
func Run(ctx context.Context, srv *http.Server) error {
    if srv.ReadHeaderTimeout == 0 {
        srv.ReadHeaderTimeout = 5 * time.Second
    }
    errCh := make(chan error, 1)
    go func() {
        if err := srv.ListenAndServe(); err != nil && !errors.Is(err, http.ErrServerClosed) {
            errCh <- err
        }
        close(errCh)
    }()

    select {
    case err := <-errCh:
        return err
    case <-ctx.Done():
        shutdownCtx, cancel := context.WithTimeout(context.Background(), 10*time.Second)
        defer cancel()
        return srv.Shutdown(shutdownCtx)
    }
}
```

## Configuration (`caarlos0/env/v11`)

```go
type Config struct {
    Port        int           `env:"PORT" envDefault:"8080"`
    DatabaseURL string        `env:"DATABASE_URL,required"`
    LogLevel    string        `env:"LOG_LEVEL" envDefault:"info"`
    ReadTimeout time.Duration `env:"READ_TIMEOUT" envDefault:"5s"`
}
```

## Related Skills

- `go-patterns` — Language patterns and idioms
- `go-testing` — Testing patterns
- `go-standards` — Naming, layout, and linting conventions
- `api-design` — Canonical HTTP contract and error envelope
- `postgres-patterns` — Database query optimization and schema design
