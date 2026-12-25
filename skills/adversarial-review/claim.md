# Claim

Extract every concrete claim made about the change and test each one directly against the code using Chain-of-Verification (CoV). Prose is the hypothesis; the diff and source files are the evidence.

## 1. Extract Atomic Claims

Pull claims from every relevant source:
- The user's original prompt or acceptance criteria
- PR title and body
- Commit messages
- Linked spec or GitHub issue
- The coding agent's completion summary (for example: "handles edge case X", "preserves backward compatibility", "all tests updated", "no breaking changes")

Split compound claims into atomic ones. "Fixes pagination and adds retry with tests" becomes three rows: pagination fix, retry behavior, and tests covering both.

## 2. Write Verification Questions

For each claim, write 1–2 falsifiable questions that could disprove it:

- Claim: "Retries failed requests up to 3 times with backoff."
  - Q1: Is there a loop/retry path bounded at 3 attempts, and does it actually run on transient failures?
  - Q2: Is the backoff unit milliseconds or seconds, and does a test assert retries actually fire?
- Claim: "No breaking API changes."
  - Q1: Were any exported fields, routes, error codes, or required params renamed, narrowed, or removed compared with `<base>`?

Answer every question **by reading the actual code and tests**, never by quoting the author's summary or comments.

## 3. Record the Claim Ledger

| ID | Claim | Verification Question | Status | Evidence (`file:line`) |
|----|-------|-----------------------|--------|------------------------|
| L1 | ... | ... | `VERIFIED` | `path/file.go:42-58` |
| L2 | ... | ... | `REFUTED` | `path/file_test.go:19` (assertion deleted) |
| L3 | ... | ... | `PROVISIONAL` | `path/client.ts:88` (needs live timeout check) |
| L4 | ... | ... | `UNVERIFIED` | no matching code or test found |

Status rules:
- **`VERIFIED`**: directly confirmed in code (and tests when tests are claimed) at exact `file:line`.
- **`PROVISIONAL`**: static path matches the claim, but confirming requires runtime execution, external services, or production data not observed here.
- **`REFUTED`**: code or tests contradict the claim. Auto-promote to a candidate finding (`S1` Polite Lie, or the specific `S2–S8` class) for `verify.md`.
- **`UNVERIFIED`**: nothing found in the diff or repo backing the claim. Treat as a polite-lie lead until proven otherwise.

## Exit

Complete Claim Ledger table with counts by status, plus any `REFUTED`/`UNVERIFIED` rows promoted as candidate allegations. Hand to `panel.md`.
