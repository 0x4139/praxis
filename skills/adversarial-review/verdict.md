# Verdict

Deliver a clear, falsifiable decision backed by verified evidence and honest model-family provenance.

## Verdict Rules

| Verdict | When |
|---------|------|
| **`REJECT`** | Any `CRITICAL` or `HIGH` `CONFIRMED` finding; any `REFUTED` core claim; a disabled security/auth/validation guard; test theatre masking a core changed path; or a confirmed regression (`S8`) |
| **`SHIP-WITH-CAVEATS`** | Zero `CRITICAL`/`HIGH` findings and zero `REFUTED` core claims, with remaining `MEDIUM`/`LOW` findings, `S7` sharp edges, or `UNPROVEN`/`PROVISIONAL` items stated explicitly |
| **`SHIP`** | Zero `CRITICAL`/`HIGH` findings, zero `REFUTED` or `UNPROVEN` core claims, and all claimed behaviors `VERIFIED` |

A clean `SHIP` with honest coverage is a valid outcome. Never invent `LOW` nits just to look thorough.

## Report Format

Output in the terminal by default (or write to `audit/<date>-<target>-review.md` if the user asks for a saved report — remind them not to commit sensitive audit output without review):

```markdown
# Adversarial Review — <target>

**Verdict:** `SHIP` | `SHIP-WITH-CAVEATS` | `REJECT`
**Mode:** `gate` | `panel` · **Base:** `<base-ref>` · **Summary:** <1 sentence>

## Claim Ledger

| ID | Claim | Question | Status | Evidence |
|----|-------|----------|--------|----------|

## Confirmed Findings

### A1 — [HIGH · S2] Short title (`path/file.ts:84`)
- **Claim vs reality:** What was claimed (or expected) vs what the code actually does.
- **Evidence:** Exact verified code line and caller/test check.
- **Fix direction:** Minimal change that addresses the root cause (do not edit files here).

## Sharp Edges & Operational Caveats (non-blocking)
- (`S7` / Pragmatist items, `UNPROVEN` items needing runtime checks)

## Refuted / Dropped Allegations
- `<count>` scanner leads dropped as false positives; `<count>` panel allegations refuted (1-line reason each for calibration).

## Provenance & Coverage
- **Model families executed:** e.g. `Claude (fresh subagent) + Codex CLI (read-only)` — OR explicitly `single-family review (no external CLI ran)`
- **Scanner:** `scan-sandbag.py` — `<N>` raw leads, `<M>` survived triage
- **Read-only status:** No repository files edited; no tests or target code executed unless user separately requested verification
- **Not covered:** Skipped files, untracked files, runtime behavior, or failed CLI runs
```

## Handoffs

Point straight to the right next step without doing edits unasked:

- Confirmed exploitability or threat-boundary question → `security-audit`
- Flag soup, stuck state, or conflicting booleans → `state-audit`
- Confirmed bug or regression → root-cause debugging and a minimal targeted fix
- `S4` test theatre → replace with real failing-first tests
- Want this gate automated on every PR or agent stop → `harness-design`
