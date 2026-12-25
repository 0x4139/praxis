---
name: docker-patterns
description: Docker and Docker Compose conventions for local dev, multi-stage builds, container security, networking, volumes, and secrets. Detailed Dockerfile/Compose templates live in examples.md.
user-invocable: false
---

# Docker Patterns

Conventions for safe, reproducible, minimal containers and Docker Compose stacks. Copy-ready templates live in `examples.md` — load it only when authoring or rewriting Dockerfiles or Compose files.

## When to Activate

- Setting up Docker Compose for local development
- Authoring or reviewing multi-stage Dockerfiles
- Designing container networking, volumes, or secrets handling
- Troubleshooting container startup, permissions, or DNS issues

## Compose Architecture

- **Keep `docker-compose.yml` environment-neutral.** Put dev bind mounts, hot-reload commands (`npm run dev`, `air`), debug ports, `mailpit`, and localhost-bound DB/Redis ports in `docker-compose.override.yml` (auto-loaded on `docker compose up`).
- **Production overrides (`docker-compose.prod.yml`)** are for single-host deployments only. Always run `docker compose -f docker-compose.yml -f docker-compose.prod.yml up -d` so `override.yml` is NOT loaded. For multi-node HA, zero-downtime rolling deploys, or autoscaling, use an orchestrator (Kubernetes, ECS, Fly.io).
- **Bind local dev DB/cache ports to `127.0.0.1`** (`"127.0.0.1:5432:5432"`) — never expose dev databases on `0.0.0.0`.
- **Service discovery uses service names**, never `localhost` (`postgres://user:pass@db:5432/app`).
- **Wait for readiness** using `healthcheck` + `depends_on: { db: { condition: service_healthy } }`.

## Multi-Stage Dockerfile Rules

- **Pin base image versions and tool installs** (never `:latest` or `@latest`).
- **Copy manifests first** (`package.json` + lockfile, `go.mod` + `go.sum`) so dependency layers stay cached.
- **Run as non-root in production.** On Alpine/BusyBox, pass `-G appgroup` to `adduser -S` so the user actually joins the created group (`addgroup -g 1001 -S appgroup && adduser -S appuser -u 1001 -G appgroup`). On distroless, use `USER nonroot:nonroot`.
- **Prune dev dependencies** before copying into the final stage (`npm prune --omit=dev`, `bun install --production --frozen-lockfile`, or compiled static Go binary).
- **Include a `HEALTHCHECK`** hitting `127.0.0.1` (not `localhost`, which can resolve to `::1` on Alpine while servers bind `0.0.0.0`).
- **Never copy secrets into image layers.** Always add `secrets/`, `.env`, `.env.*` to `.dockerignore` before any `COPY . .`.

## Secrets Handling

- **Never bake secrets into `Dockerfile` `ENV`/`ARG` or commit them in Compose files.**
- For local dev, load from an untracked `.env` file (`env_file: [.env]`) and keep `.env.example` with placeholders only.
- For Compose/Swarm secrets (`file: ./secrets/db_password.txt`), mount them to `/run/secrets/...` and configure the service to read the file (for Postgres: `POSTGRES_PASSWORD_FILE: /run/secrets/db_password`). Always ignore `secrets/` in both `.gitignore` and `.dockerignore`.

## Networking & Volumes

| Volume type | Syntax | Use for |
|-------------|--------|---------|
| Named | `pgdata:/var/lib/postgresql/data` | Databases, caches, persistent state |
| Bind mount | `.:/app` | Local dev hot reload (`override.yml` only) |
| Anonymous | `/app/node_modules` | Shield container deps from host bind mounts |

Separate frontend/backend networks when services (like databases) should not be reachable from reverse proxies or public containers.

## Anti-Patterns to Flag

| Pattern | Fix |
|---------|-----|
| `COPY . .` with `secrets/` missing from `.dockerignore` | Ignore `secrets/`, `.env`, `.env.*` in `.dockerignore` |
| `docker-compose.prod.yml` layered over dev `command`/`volumes` | Move dev mounts/commands/ports into `docker-compose.override.yml` |
| Hardcoded `POSTGRES_PASSWORD: postgres` in base Compose | Read from `.env` or `POSTGRES_PASSWORD_FILE: /run/secrets/...` |
| `5432:5432` or `6379:6379` exposed on `0.0.0.0` | Bind `"127.0.0.1:5432:5432"` in `override.yml` |
| `npm prune --production` (deprecated) | Use `npm prune --omit=dev` |
| `adduser -S appuser -u 1001` (misses group) | Add `-G appgroup` |
| `FROM image:latest` or `@latest` tool install | Pin semver tag or digest |
| Running container as `root` | Set non-root `USER` |
| Relying on `localhost` in Alpine `HEALTHCHECK` | Use `http://127.0.0.1:<port>/health` |

## Debugging Quick Reference

```bash
docker compose logs -f app
docker compose exec app sh
docker compose ps
docker compose config              # verify final merged config (especially with -f prod)
docker stats --no-stream
docker system df
```

## Related Skills

- `go-backend` — Go service configuration and graceful shutdown
- `bun-backend` — Bun/Node server configuration and graceful shutdown
- `database-migrations` — Running schema migrations against containerized Postgres
