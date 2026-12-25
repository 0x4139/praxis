---
name: blueprint
description: Turn a complex multi-session, multi-PR objective into a construction plan with self-contained cold-start step briefs, dependency waves, adversarial review, and a change log. Use for work spanning multiple PRs or sessions; skip single-PR tasks.
---

# Blueprint

Turn a multi-session objective into a construction plan that any fresh agent can execute cold, one PR-sized step at a time.

## When to Activate

- Large features requiring multiple PRs with explicit dependency ordering
- Migrations or refactors spanning multiple sessions or parallel agents
- Follow-on execution planning after `ideation`, `distill`, `state-audit`, or `reverse-engineer`

Skip for single-PR tasks, work solvable in a few tool calls, or direct "just do it" requests. Use `project-management`'s `implementation-plan.md` instead for single-session phased plans.

## Phase 1: Research

1. **Detect repo mode.** Check git and GitHub CLI availability and resolve the default branch dynamically:
   ```bash
   git rev-parse --is-inside-work-tree
   git symbolic-ref refs/remotes/origin/HEAD 2>/dev/null | sed 's@^refs/remotes/origin/@@'
   gh auth status 2>/dev/null
   ```
   - With git + `gh`: plan branch/PR/CI steps targeting the detected default branch.
   - Without git or `gh`: switch to **direct mode** (edit-in-place, local verification commands, no PR steps) and note it at the top of the plan.
2. **Gather context.** Inspect top-level directory layout, build/test scripts, existing `spec/` and `plan/` files, and any architectural constraints relevant to the objective. Look up facts from the repo rather than guessing file paths.

## Phase 2: Design

1. **Decompose into 3–12 one-PR steps.** Each step leaves the repo green (build and tests pass) and stays small enough for one fresh agent context window.
   - For wide mechanical refactors that cannot stay green in one shot, sequence them as **expand → migrate batches → contract**.
2. **Map dependencies and parallel waves.** Assign each step `Depends on` (explicit step IDs or `None`). Group steps whose prerequisites are satisfied and whose **write targets do not overlap** into parallel waves (`Wave 1`, `Wave 2`, ...).
3. **Assign model tier and rollback.**
   - `strong` for interface design, schema changes, migrations, security boundaries, or ambiguous refactors.
   - `default` for bounded implementation and test steps following established patterns.
   - Record a concrete rollback per step (revert commit/PR, feature flag off, or down migration).
4. **Define global invariants.** List 2–5 checks that must hold after every step (for example: existing tests pass, typecheck clean, no deprecated API re-introduced).

## Phase 3: Draft

Write the plan to `plan/blueprint-<slug>.md` (matching `project-management`'s `plan/` directory). Begin with a short header:

```markdown
# Blueprint: <Objective>

- **Mode**: branch/PR (base: `<default-branch>`) | direct
- **Source**: <spec path, issue URL, or objective statement>
- **Steps**: <N> across <M> waves
- **Global invariants**: <bullet list of checks that must hold after every step>

## Dependency Map

| Step | Title | Depends on | Wave | Tier | Write targets |
|------|-------|------------|------|------|---------------|
| S1 | ... | None | 1 | strong | `path/a/` |
| S2 | ... | S1 | 2 | default | `path/b/` |
```

Follow with one self-contained **Step Context Brief** per step so a fresh agent needs zero chat history:

```markdown
### S<N>: <Step Title>

- **Depends on**: None | S<x>, S<y>
- **Parallel wave**: Wave <k> (disjoint write targets from: <peer IDs or "none">)
- **Model tier**: strong | default
- **Goal**: <one sentence describing the end-to-end outcome>
- **Context to read**: <exact existing files/specs to open first>
- **Write targets**: <paths/modules to create or edit; mark new files `(new)`>
- **Invariants**: <step-specific constraints plus global invariants>
- **Tasks**:
  1. <concrete bounded action>
  2. <concrete bounded action>
- **Verification**:
  - `<exact command>` — <expected result>
- **Exit criteria**:
  - [ ] <observable check>
- **Rollback**: <exact revert, flag toggle, or down migration>
```

## Phase 4: Adversarial Review

Before finalizing, dispatch one isolated reviewer subagent (prefer `strong` model) given only the drafted `plan/blueprint-<slug>.md` and the repo path — not your drafting transcript. Ask it to check all six items:

1. **Cold-start completeness**: Can a fresh agent execute every step without asking for missing chat context?
2. **Acyclic dependencies**: No cycles, no missing prerequisites, no step referencing a symbol created in a later step.
3. **Parallel wave safety**: No two steps in the same wave modify the same file, schema, or shared lockfile.
4. **Mechanical verification**: Every step lists runnable commands with explicit expected outcomes (not "verify it works").
5. **Rollback soundness**: Every step touching persisted state, configs, or public contracts has a reversible rollback.
6. **Scope sizing**: Each step fits one PR and one context window; no mega-steps hiding three refactors.

### Anti-Patterns to Flag

- **Layer-only steps** when vertical slices are feasible (schema-only PR with no consumer, leaving unused code for weeks)
- **Implicit state** ("use the pattern from step 2") instead of naming the file or contract
- **Unanchored paths** presented as existing when they do not yet exist (must be marked `(new)`)
- **Missing contract step** in expand–migrate–contract refactors (leaving two sources of truth permanently)
- **Deferred error handling** pushed to a final "polish" step instead of shipped with each step

Fix every critical finding from the review before writing the final plan.

## Phase 5: Register & Mutate

1. **Register**: Save the final plan at `plan/blueprint-<slug>.md`. Report step count, wave count, max parallelism, and any open decisions to the user.
2. **Change Log**: Append a `## Change Log` section at the bottom of the plan file. Never rewrite completed step briefs silently.

### Plan Mutation Protocol

When reality diverges mid-execution, apply the smallest change and log it in `## Change Log` (`YYYY-MM-DD | action | steps | reason`):

- **Split**: Step exceeds one context window → replace `S<N>` with `S<N>a` and `S<N>b`, updating downstream `Depends on` edges.
- **Insert**: Discovered prerequisite → add `S<N>.1`, wire blocking edge into `S<N>`, re-check parallel wave collisions.
- **Skip**: Already satisfied or obsolete → keep the section, mark status `SKIPPED` with evidence.
- **Reorder**: Dependency changed → update the Dependency Map table and verify the graph stays acyclic.
- **Abandon**: Goal dropped → mark `ABANDONED` with reason and confirm whether downstream steps remain valid.

## Related Skills

- `ideation` — diverge on architecture before locking a construction plan
- `distill` — refine messy ideas and execute issue epics on GitHub
- `project-management` — formal `REQ-`/`AC-` specs, single-session `plan/` docs, and GitHub issue operations
- `harness-design` — design recurring automated workflows rather than one-time construction plans
