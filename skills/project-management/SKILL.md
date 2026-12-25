---
name: project-management
description: Write formal REQ-/AC- specifications, single-session phased implementation plans, and manage GitHub issues (epics, sub-issues, labels, milestones, blocked-by edges). Use for formal specs, plan files, or direct issue tracking.
---

# Project Management

Software work moves through three artifacts: a **specification** pins down what must be true, an **implementation plan** turns it into deterministic executable tasks, and **GitHub issues** make the work trackable. Each artifact is self-contained — readable by an agent or human with no access to the conversation that produced it. Enter the lifecycle wherever the user is; don't force earlier stages that weren't asked for.

## Routing

Read only the file for the stage at hand:

| User wants | Read |
|------------|------|
| Spec, requirements doc, interface definition, data contract | `specification.md` |
| Implementation plan, plan file, phased task breakdown | `implementation-plan.md` |
| Create/update issues, bug report, feature request, epic + sub-issues, labels, milestones, dependencies | `issues.md` |

Each stage hands off to the next: a spec is executed via a plan; a plan's phases and tasks become issues (epic + sub-issues) when the user wants them tracked on GitHub.

## Shared Rules

- **Self-containment.** No artifact may rely on chat history, "as discussed", or "the current approach". A cold reader with the artifact and the repo can proceed.
- **Identifier discipline.** Structured identifiers (`REQ-001`, `TASK-001`, `AC-001`, …) are declared exactly once and referenced freely. Traceability runs spec → plan → issue.
- **No placeholders shipped.** Template brackets are filled or the section is deleted.
- **Ask, don't invent.** Missing requirements, repro steps, or acceptance criteria come from the user, not imagination.

## Related Skills

- `distill` — interactive refinement from messy idea dumps into lightweight specs, vertical-slice tickets, execution, and standups (this skill provides the `gh` issue plumbing it calls)
- `blueprint` — multi-session, multi-PR construction plans with cold-start step briefs and adversarial review; use it instead of `implementation-plan.md` when work spans many sessions or agents
- `api-design` — REST conventions for the interfaces a spec describes
- `conventional-commits` — commit messages once execution starts
