---
name: design-system
description: Generate design token sets, audit UI visual consistency with WCAG checks, and detect AI-generated visual slop. Use when starting a design system, auditing UI styling, or checking a frontend for generic templates.
---

# Design System

Generate tokens, audit visual consistency, and catch generic AI-styled UI. Invoke directly with `/praxis:design-system` or load when styling changes need a structured check.

## When to Activate

- Starting a new project that needs a cohesive token system
- Auditing an existing UI for visual consistency and accessibility
- Checking a landing page or app UI for generic AI-generated design patterns
- Reviewing styling PRs against existing design tokens

## Modes

### Mode 1: Generate (`/praxis:design-system generate`)

Extract existing conventions and produce `DESIGN.md`, `design-tokens.json`, and `design-preview.html`:

1. **Scan the codebase.** Read CSS, Tailwind config/theme (`@theme` / `tailwind.config.*`), CSS variables, and component styles. Extract colors, typography scale, spacing scale, border radii, shadows, and breakpoints.
2. **Optional competitor inspiration.** If a browser MCP is available and the user supplied reference URLs, inspect up to 3 sites for layout rhythm and contrast patterns. Without browser tools or URLs, skip directly to synthesis using the codebase and user's stated aesthetic.
3. **Define tokens.** Write `design-tokens.json` using W3C Design Tokens format (`$value`, `$type`, `$description`) grouped by `color`, `typography`, `spacing`, `radius`, `shadow`, and `breakpoint`, with semantic aliases (`color.bg.surface`, `color.text.primary`, `color.border.subtle`, `color.accent.primary`) referencing primitive scales. Emit matching CSS custom properties (`:root` and dark-mode overrides if used).
4. **Document rationale in `DESIGN.md`.** Record palette polarity, font pairing and fallbacks, spacing unit, contrast pairs checked, and component rules.
5. **Create `design-preview.html`.** Build one self-contained HTML preview rendering color swatches with hex + contrast ratios, type scale specimens, spacing bars, buttons, inputs, and card/alert states.

### Mode 2: Visual Audit (`/praxis:design-system audit`)

Score the UI across 10 dimensions (0–10 each). Use a browser MCP if available (inspecting rendered pages at desktop and mobile viewports); otherwise run a **static fallback** reading CSS/Tailwind/TSX files directly and flagging any check that requires live rendering (such as computed contrast over images).

1. **Color consistency** — tokens used vs ad-hoc hex/RGB values
2. **Typography hierarchy** — clear scale (`h1 > h2 > h3 > body > caption`), readable body floor (`>= 14px`)
3. **Spacing rhythm** — consistent scale (e.g., 4px/8px) vs arbitrary pixel values
4. **Component consistency** — shared primitives vs divergent copies of buttons/inputs/cards
5. **Responsive behavior** — fluid layouts across mobile (`375px`), tablet (`768px`), and desktop (`1280px+`)
6. **Dark mode** — complete token coverage or missing/hardcoded light surfaces
7. **Animation** — purposeful motion honoring `prefers-reduced-motion`
8. **Accessibility** — WCAG AA contrast (`>= 4.5:1` normal text, `>= 3:1` large text `>= 18pt` / `24px` or bold `14pt` / `18.66px`, `>= 3:1` UI controls & focus indicators), visible focus rings, touch targets `>= 44x44px`
9. **Information density** — clear hierarchy and whitespace vs clutter
10. **Polish** — hover, focus, active, disabled, loading, error, and empty states

Output a table of dimension scores, then concrete fixes ordered by severity with `file:line` references. Mark any score inferred without a live browser as `(static)`.

### Mode 3: AI Slop Detection (`/praxis:design-system slop-check`)

Flag generic AI-generated visual patterns with exact `file:line` evidence and a concrete replacement tied to the project's domain:

- Gratuitous purple-to-blue or neon gradients on backgrounds and buttons
- Unmotivated glassmorphism / blur cards over busy backgrounds
- Default Inter/Roboto/Arial stacks with no typographic character or hierarchy
- Uniformly pill-rounded corners applied regardless of component function
- Centered hero-over-gradient with three identical icon-title-paragraph feature cards
- Decorative scroll animations, floating blobs, or pulsing badges unrelated to state
- Generic dashboard card walls wrapping every single metric in identical bordered boxes

## Examples

```
/praxis:design-system generate --style minimal --palette earth-tones
/praxis:design-system audit --url http://localhost:3000 --pages / /pricing /docs
/praxis:design-system audit                      # static fallback over repo styling
/praxis:design-system slop-check
```

## Related Skills

- `frontend-patterns` — React, Next.js, state, accessibility, and performance implementation patterns
- `unslop` — removes AI tells from UI copy, headings, and documentation prose
- `slides` — applies distinct visual systems to standalone HTML presentations
