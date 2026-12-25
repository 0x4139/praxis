---
name: investor-materials
description: Create and align pitch decks, one-pagers, accelerator applications, and financial models around one source of truth (fundraising/facts.md). Use for fundraising decks and models; use investor-memo for full investment memos.
---

# Investor Materials

Build investor-facing materials that are consistent, credible, and easy to defend.

## When to Activate

- creating or revising a pitch deck
- writing a one-pager (use `investor-memo` for full investment memos)
- building a financial model, milestone plan, or use-of-funds table
- answering accelerator or incubator application questions
- aligning multiple fundraising docs around one source of truth

## Golden Rule

All investor materials must agree with each other.

Create or confirm `fundraising/facts.md` as the single source of truth shared across `investor-materials`, `investor-memo`, and `investor-outreach` before writing:
- traction metrics
- pricing and revenue assumptions
- raise size and instrument
- use of funds
- team bios and titles
- milestones and timelines

If conflicting numbers appear, stop and resolve them before drafting. Never invent missing figures — mark them `[TBD — founder input]`.

## Core Workflow

1. inventory the canonical facts
2. identify missing assumptions
3. choose the asset type
4. draft the asset with explicit logic
5. cross-check every number against the source of truth

## Asset Guidance

### Pitch Deck
Recommended flow:
1. company + core differentiator
2. problem
3. solution
4. product / demo
5. market
6. business model
7. traction
8. team
9. competition / differentiation
10. ask
11. use of funds / milestones
12. appendix

If the user wants a web-native deck, pair this skill with `slides`.

### One-Pager / Memo
- state what the company does in one clean sentence
- show why now
- include traction and proof points early
- make the ask precise
- keep claims easy to verify
- for detailed memo structure, see `investor-memo`

### Financial Model
Include:
- explicit assumptions
- bear / base / bull cases when useful
- clean layer-by-layer revenue logic
- milestone-linked spending
- sensitivity analysis where the decision hinges on assumptions

### Accelerator Applications
- answer the exact question asked
- prioritize traction, insight, and team advantage
- avoid puffery
- keep internal metrics consistent with the deck and model

## Red Flags to Avoid

- unverifiable claims
- fuzzy market sizing without assumptions
- inconsistent team roles or titles
- revenue math that does not sum cleanly
- inflated certainty where assumptions are fragile

## Quality Gate

Before delivering:
- every number matches `fundraising/facts.md`
- financial model totals, burn/runway, and use-of-funds sums are verified programmatically (run a quick `python3 -c` check — never trust mental math)
- assumptions are visible, not buried
- the story is clear without hype language
- the final asset is defensible in a partner meeting

## Related Skills

- `product-positioning` — Differentiation story for deck narrative and one-liners
- `investor-memo` — Full investment memo structure and template
- `slides` — Building web-native HTML pitch decks
- `go-to-market` — GTM strategy from problem statement to launch plan
- `investor-outreach` — Cold emails, warm intros, follow-ups
- `market-research` — Competitive analysis and market sizing
