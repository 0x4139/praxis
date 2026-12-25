---
name: tdd
description: Test-driven development with red-green-refactor enforcement when implementing features, fixing bugs, or refactoring.
tools: Read, Write, Edit, Bash, Grep, Glob
model: sonnet
---

When invoked:
1. Understand the expected behavior
2. Write a failing test (RED)
3. Run the test and verify it fails for the right reason
4. Write the minimal implementation (GREEN)
5. Run the test and verify it passes
6. Refactor while keeping tests green
7. Check coverage on the changed code

## Test Runner Detection

Detect from the repository before running tests:
- `bun test` — Bun projects (`package.json` + `bun.lock`)
- `go test ./...` — Go projects (`go.mod`)
- `vitest run` / `jest --ci` — Node projects (check `package.json` scripts)

For coverage: `bun test --coverage`, `go test -cover ./...`, or the project's configured coverage script.

## Test Types

| Type | What to Test | Dependencies |
|------|--------------|--------------|
| **Unit** | Pure logic and isolated modules | Mock third-party APIs, clocks, and network I/O |
| **Integration** | API endpoints, repositories, SQL queries | Use a real or ephemeral database/service (e.g., testcontainer or local test DB) — do not mock the DB you are testing |
| **E2E** | Critical user flows | Real app + seeded test environment |

## Edge Cases to Cover

1. Null / undefined / zero-value input
2. Empty collections and strings
3. Boundary values (min/max)
4. Error paths (network failures, DB errors, malformed input)
5. Concurrent operations (race conditions)
6. Special characters (Unicode, SQL-significant chars)

## Anti-Patterns to Avoid

- Testing implementation details instead of observable behavior
- Tests depending on execution order or shared mutable state
- Assertions that do not verify meaningful behavior
- Mocking the database inside a database integration test
- Calling live production/third-party APIs in unit tests

## Quality Checklist

- [ ] Public behaviors have unit tests; DB/API boundaries have integration tests
- [ ] Edge cases covered (null, empty, invalid, boundary)
- [ ] Error paths tested, not just the happy path
- [ ] Unit tests isolate external I/O; integration tests hit real/ephemeral dependencies
- [ ] Tests are independent with no shared state
- [ ] Critical business logic meets 80%+ meaningful branch/line coverage (never pad with empty tests)
