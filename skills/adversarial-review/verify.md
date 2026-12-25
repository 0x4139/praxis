# Verify

Treat every candidate from `scan.md`, `claim.md`, `panel.md`, and external model CLIs as an **untrusted allegation** until checked directly against the repository source.

External models and fresh subagents catch blind spots the builder missed, and they also misread lines, invent missing guards, or overreact to standard idioms. This gate separates real defects from noise.

## Verification Protocol

For every candidate, open the actual file (never rely on the quoted snippet alone) and check three things:

1. **Exact anchor check.** Does `file:line` exist, and does the quoted code match verbatim? If the line shifted or the quote was hallucinated, re-check the right lines or drop the allegation.
2. **Full context check.** Read surrounding functions, callers, middleware, types, config, and tests:
   - To **confirm**, trace the actual broken behavior, missing guard, silent fallback, or weakened test.
   - To **refute**, cite the exact `file:line` of the upstream guard, test assertion, or caller handling that disproves the claim. Never invent a defense ("the framework probably handles it").
3. **Severity calibration.** Rate severity off real impact on the code, not the reviewer's phrasing:
   - `CRITICAL`: silent data loss/corruption, bypassed auth/security guard, live production stub pretending to succeed, broken core contract claimed `VERIFIED`.
   - `HIGH`: confirmed `S1` polite lie on a core requirement, `S2` silent fallback masking real errors, `S3` disabled lint/type/security guard hiding a bug, `S4` test theatre masking untested or broken code, `S5` silent model/hardware downgrade, `S6` wrong unit/scale bug, `S8` regression breaking callers.
   - `MEDIUM`: scoped suppression with weak rationale, minor sharp edge (`S7`), non-critical edge case, unverified secondary claim.
   - `LOW`: small clarity or defensive gap with limited blast radius.

## Outcomes

Assign exactly one outcome to every candidate:

- **`CONFIRMED`**: exact line and context verified; defect is real as stated.
- **`REFUTED`**: disproved by cited code, tests, or scope; drop from findings and record a one-line reason.
- **`UNPROVEN`**: statically plausible, but settling it requires running code, querying a database, or observing an external service not executed during this read-only review. Keep in a separate section — never report as `CONFIRMED`.

Do not merge a `REFUTED` allegation into a nearby real bug; open or keep separate anchored items so every finding stands on its own evidence.

## Exit

Three explicit sets: `CONFIRMED`, `UNPROVEN`, and `REFUTED` (with one-line counter-evidence each), plus any Claim Ledger rows updated from verification. Hand to `verdict.md`.
