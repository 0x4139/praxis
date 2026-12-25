# Panel

Find what the scanner and claim ledger missed by running isolated adversarial reviewers with orthogonal lenses. Keep every reviewer blind to the author's drafting transcript and to sibling reviewers' outputs.

## Gate Mode (`quick`)

Run **one** fresh-eyes reviewer pass (prefer an external model family from `providers.md` when installed; otherwise dispatch one fresh isolated subagent). Give it:
- The raw diff (or target files)
- Relevant repo instruction files (`AGENTS.md`, etc.) and invariants
- The Claim Ledger from `claim.md`
- Surviving scanner leads from `scan.md`
- The `S1–S8` class definitions from `taxonomy.md`

Skip Round 2 cross-examination in gate mode and go straight to `verify.md`.

## Panel Mode (`standard`)

### Round 1: Three Orthogonal Lenses (Parallel & Isolated)

Dispatch three fresh reviewers in parallel (do not share outputs between them, and never include the builder's conversation transcript). Pair at least one lens with an external model family via `providers.md` when available:

1. **Auditor** (correctness & history)
   - Logic bugs, missing edge cases, error propagation, concurrency hazards
   - Units, scales, boundary math (`S6`), off-by-one pagination/limits
   - Differential regressions (`S8`), broken callers from `scope.md`, invariants deleted relative to `git blame`/`git log`
2. **Adversary** (sandbagging & sharp edges)
   - Polite lies (`S1`), silent fallbacks and stubs (`S2`), disabled guards and suppressions (`S3`)
   - Test theatre (`S4`): skipped/assertionless/tautological tests, weakened assertions, mocking the exact logic under test
   - Silent capability, model, or hardware downgrades (`S5`)
   - Sharp edges and fail-open APIs (`S7`)
3. **Pragmatist** (operations & maintainability)
   - Scope drift, hidden coupling, migration/rollback hazards, deployment traps
   - Whether proposed fixes or abstractions match the repo's real scale and constraints
   - **Hard rule:** Pragmatist may add operational caveats or challenge over-engineered fixes, but may **never** downgrade or dismiss a proven `S1–S6` integrity defect or correctness bug as a nit.

When an external CLI (e.g., Codex or Gemini) is available, hand it the **Adversary** or **Auditor** brief using `providers.md` so a different model family checks the diff independently.

### Round 2: Cross-Examination

Collect all Round 1 candidate outputs, **strip reviewer/model labels** (`R1`, `R2`, `R3`), and dispatch one fresh cross-examiner given the anonymized candidates and the diff. It answers:
- Which candidates duplicate the same root cause?
- Where do two lenses contradict each other, and which side does the code support?
- Which allegations look weak, speculative, or missing a concrete `file:line`?
- Do any two lower-severity items combine into a single higher-severity failure?

## Candidate Schema

Every reviewer outputs candidates in this exact shape (prose-only complaints without a `file:line` and quoted line are dropped before `verify.md`):

```markdown
- **id**: A1
- **class**: S2 (Silent Fallback)   # S1–S8 from taxonomy.md
- **severity**: HIGH                 # CRITICAL | HIGH | MEDIUM | LOW
- **location**: path/to/file.ts:84
- **quote**: `catch { return [] }`
- **claim_vs_reality**: Claimed to propagate API errors; swallows error and returns an empty list indistinguishable from zero results.
- **check**: Read callers at `path/to/caller.ts:19` to confirm empty list renders "No items" instead of an error state.
```

## Exit

Deduplicated list of anchored candidates (plus exact list of model families that ran in Round 1 and Round 2). Hand to `verify.md`.
