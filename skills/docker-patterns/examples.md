# Docker Templates & Examples

Reference templates aligned with `SKILL.md`. Adjust pinned image tags and tool versions to current releases before committing to a project.

## Compose Stack (Base + Override + Single-Host Prod)

### `docker-compose.yml` (environment-neutral base)

```yaml
services:
  app:
    build:
      context: .
    env_file:
      - .env
    depends_on:
      db:
        condition: service_healthy
      redis:
        condition: service_healthy
    networks:
      - internal

  db:
    image: postgres:16-alpine
    environment:
      POSTGRES_DB: app
      POSTGRES_USER_FILE: /run/secrets/db_user
      POSTGRES_PASSWORD_FILE: /run/secrets/db_password
    secrets:
      - db_user
      - db_password
    volumes:
      - pgdata:/var/lib/postgresql/data
      - ./scripts/init-db.sql:/docker-entrypoint-initdb.d/init-db.sql:ro
    healthcheck:
      test: ["CMD-SHELL", "pg_isready -U \"$(cat /run/secrets/db_user)\" -d app"]
      interval: 5s
      timeout: 3s
      retries: 5
    networks:
      - internal

  redis:
    image: redis:7-alpine
    volumes:
      - redisdata:/data
    healthcheck:
      test: ["CMD", "redis-cli", "ping"]
      interval: 5s
      timeout: 3s
      retries: 5
    networks:
      - internal

secrets:
  db_user:
    file: ./secrets/db_user.txt
  db_password:
    file: ./secrets/db_password.txt

volumes:
  pgdata:
  redisdata:

networks:
  internal:
    internal: true
```

### `docker-compose.override.yml` (auto-loaded for local dev only)

```yaml
services:
  app:
    build:
      target: dev
    ports:
      - "127.0.0.1:3000:3000"
      - "127.0.0.1:9229:9229"         # Node.js debugger (or 2345 for Go Delve)
    volumes:
      - .:/app
      - /app/node_modules             # Preserve container deps
    environment:
      NODE_ENV: development
      LOG_LEVEL: debug
    command: npm run dev              # or: air (Go)
    networks:
      - default
      - internal

  db:
    ports:
      - "127.0.0.1:5432:5432"

  redis:
    ports:
      - "127.0.0.1:6379:6379"

  mailpit:
    image: axllent/mailpit:v1.22
    ports:
      - "127.0.0.1:8025:8025"         # Web UI
      - "127.0.0.1:1025:1025"         # SMTP
```

### `docker-compose.prod.yml` (single-host production only)

```yaml
services:
  app:
    build:
      target: production
    restart: always
    environment:
      NODE_ENV: production
    ports:
      - "127.0.0.1:3000:3000"         # Place TLS reverse proxy in front
    deploy:
      resources:
        limits:
          cpus: "1.0"
          memory: 512M
    networks:
      - default
      - internal
```

```bash
# Local development (auto-loads docker-compose.override.yml)
docker compose up

# Single-host production (skips override.yml — verify with `config` first)
docker compose -f docker-compose.yml -f docker-compose.prod.yml config
docker compose -f docker-compose.yml -f docker-compose.prod.yml up -d
```

## Node.js Multi-Stage Dockerfile

```dockerfile
# Stage: deps
FROM node:22-alpine AS deps
WORKDIR /app
COPY package.json package-lock.json ./
RUN npm ci

# Stage: dev
FROM node:22-alpine AS dev
WORKDIR /app
COPY --from=deps /app/node_modules ./node_modules
COPY . .
EXPOSE 3000
CMD ["npm", "run", "dev"]

# Stage: build
FROM node:22-alpine AS build
WORKDIR /app
COPY --from=deps /app/node_modules ./node_modules
COPY . .
RUN npm run build && npm prune --omit=dev

# Stage: production
FROM node:22-alpine AS production
WORKDIR /app
RUN addgroup -g 1001 -S appgroup && adduser -S appuser -u 1001 -G appgroup
USER appuser
COPY --from=build --chown=appuser:appgroup /app/dist ./dist
COPY --from=build --chown=appuser:appgroup /app/node_modules ./node_modules
COPY --from=build --chown=appuser:appgroup /app/package.json ./
ENV NODE_ENV=production
EXPOSE 3000
HEALTHCHECK --interval=30s --timeout=3s --start-period=10s \
  CMD wget -qO /dev/null http://127.0.0.1:3000/health || exit 1
CMD ["node", "dist/server.js"]
```

## Go Multi-Stage Dockerfile

```dockerfile
# Stage: build
FROM golang:1.24-alpine AS build
WORKDIR /app
COPY go.mod go.sum ./
RUN go mod download
COPY . .
RUN CGO_ENABLED=0 GOOS=linux go build -ldflags="-s -w" -o /server ./cmd/server

# Stage: dev (hot reload with pinned air version)
FROM golang:1.24-alpine AS dev
WORKDIR /app
RUN go install github.com/air-verse/air@v1.61.7
COPY go.mod go.sum ./
RUN go mod download
COPY . .
EXPOSE 8080 2345
CMD ["air"]

# Stage: production (distroless — no shell, no package manager)
FROM gcr.io/distroless/static-debian12:nonroot AS production
COPY --from=build /server /server
EXPOSE 8080
USER nonroot:nonroot
ENTRYPOINT ["/server"]
```

## `.dockerignore`

```
node_modules
vendor/
.git
.env
.env.*
secrets/
dist
coverage
coverage.out
*.log
*.test.*
*.spec.*
*_test.go
.next
.cache
docker-compose*.yml
Dockerfile*
README.md
tests/
```
