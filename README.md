# Praxis

**Dev toolkit built through practice, not theory.**

A [Claude Code](https://docs.anthropic.com/en/docs/claude-code) plugin with specialist agents and composable skills for taking a messy idea through planning, implementation, and review.

- **Small and explicit.** Every skill is a readable Markdown file you can open, question, and adapt.
- **Composable.** Run a flow end to end, or grab one stage and ignore the rest.
- **No hidden process.** Each workflow chains into readable stages with explicit inputs, outputs, and stopping points.

## Install (30 seconds)

```bash
claude plugin marketplace add 0x4139/praxis
claude plugin install praxis@0x4139
```

Or for local development:

```bash
claude --plugin-dir /path/to/praxis
```

No per-repo setup step. Skills that touch GitHub discover your repo's labels, milestones, and issue types at run time instead of asking you to configure them up front.

<details>
<summary><strong>Updating</strong></summary>

<br>

Installed plugins auto-update in the background whenever `version` in `plugin.json` changes (every release bumps it). To update manually:

```bash
claude plugin marketplace update 0x4139   # refresh the marketplace catalog
claude plugin update praxis@0x4139        # update the installed plugin
```

Run `/reload-plugins` inside Claude Code to activate the update in the current session; new sessions pick it up automatically.

</details>

## Why These Skills Exist

Four failure modes show up in almost every agent-assisted project. Each has a fix in this repo.

| | Failure mode | What it looks like | The fix |
|---|---|---|---|
| **1** | The agent built the wrong thing | You dump a half-formed idea, the agent fills every gap with its own assumptions, and three files later it turns out it never understood you. Worse, your "one idea" was four ideas glued together and it picked an arbitrary blend | [`distill`](./skills/distill/SKILL.md): a guided pipeline that surfaces open decisions before writing specs or code |
| **2** | The work only exists in chat | Decisions made in conversation evaporate when the session ends. The next agent (or the next you) re-litigates everything, and "what are we building?" has a different answer every week | [`project-management`](./skills/project-management/SKILL.md): durable artifacts with traceable `REQ-`/`AC-` identifiers, specs in `spec/`, plans in `plan/`, and real GitHub issues |
| **3** | The code drifts from your conventions | Agents write plausible code in *someone's* style, rarely yours. Every session reinvents error handling, naming, and test structure | Reference skills load automatically when the task fits; specialist agents can run autonomously or be called directly via `@praxis:<name>` |
| **4** | The agent sandbagged or faked completion | Polite lies in summaries, silent fallbacks, disabled lint/type/security guards, skipped or assertionless tests, and undocumented capability downgrades | [`adversarial-review`](./skills/adversarial-review/SKILL.md): deterministic scanner, claim ledger, isolated review lenses with optional cross-family CLIs, and line-level code verification |

### The distill pipeline

```mermaid
flowchart LR
    dump(["messy idea"]) --> elicit --> specify --> slice --> triage --> execute --> ship(["shipped"])
    slice -.-> track
    triage -.-> track
    execute -.-> track
    track(["track · where are we?"])
```

Enter at any stage; arrive with a finished spec and it goes straight to slicing.

| Stage | What it does for you |
|-------|----------------------|
| **elicit** | Interrogates the messy dump in frontier rounds. Splits "one idea" into the distinct ideas inside it, asks every currently-answerable question at once, and recommends an answer for each. Facts get looked up by subagents; only *decisions* come to you |
| **specify** | Turns the conversation into a spec file. Synthesizes what you already settled instead of re-interviewing |
| **slice** | Breaks the spec into vertical-slice tickets with native blocked-by edges, published in dependency order and grouped into milestones when phases emerge. Quizzes you on granularity before publishing anything |
| **triage** | Sorts issues into `needs-triage` / `needs-info` / `ready-for-agent` / `ready-for-human` / `in-progress` / `wontfix`, verifying claims and writing agent briefs as it goes |
| **execute** | Works tickets off the frontier (blockers all closed). Solo mode uses one epic worktree; parallel mode isolates one worktree and branch per ticket and swaps `ready-for-agent` to `in-progress` |
| **track** | Standup, status, what's next, and what's blocked. Computed live from GitHub's dependency graph with strict precedence (`Done > Blocked > In progress > Next`) and no local state files |

## The Flows

Skills compose into chains. The engineering spine runs left to right, and you can enter or leave at any phase:

```mermaid
flowchart LR
    A["① Shape<br/>ideation · distill"] --> B["② Plan<br/>project-management · blueprint"]
    B --> C["③ Build<br/>execute · conventional-commits"]
    C --> D["④ Audit<br/>adversarial-review · security-audit · state-audit · reverse-engineer"]
    D -.->|"findings become work"| A
```

| Flow | Chain |
|------|-------|
| **Idea → shipped** | [`distill`](./skills/distill/SKILL.md): elicit → specify → slice → triage → execute, with **track** answering status at any point |
| **Spec → tracked execution** | [`project-management`](./skills/project-management/SKILL.md): spec → plan → issues, then [`conventional-commits`](./skills/conventional-commits/SKILL.md) while you build |
| **Huge or multi-session work** | [`ideation`](./skills/ideation/SKILL.md) to diverge → [`distill`](./skills/distill/SKILL.md) to converge → [`blueprint`](./skills/blueprint/SKILL.md) for cold-start step briefs in `plan/` |
| **Code & agent integrity** | [`adversarial-review`](./skills/adversarial-review/SKILL.md): scope → scan → claim → panel → verify → verdict. Hands off to [`security-audit`](./skills/security-audit/SKILL.md) for exploitability, [`state-audit`](./skills/state-audit/SKILL.md) for implicit state machines, or [`debug`](./agents/debug.md) / [`tdd`](./agents/tdd.md) for fixes and real tests |
| **Security** | [`security-audit`](./skills/security-audit/SKILL.md): scope → model → hunt → verify → report, with **prove** and **patch** on request. The [`security`](./agents/security.md) agent is the fast pass in between audits |
| **Hidden state** | [`state-audit`](./skills/state-audit/SKILL.md): survey → chart → reach → decide, with **migrate** on request and **register** always. Hands off to [`blueprint`](./skills/blueprint/SKILL.md) when more machines need modelling than one session carries, or defers to [`debug`](./agents/debug.md) when there is one symptom to chase |
| **Something you didn't build** | [`reverse-engineer`](./skills/reverse-engineer/SKILL.md): frame → route → inventory → trace → record → close. Hands off to [`documentation`](./agents/documentation.md) for codemaps, or [`security-audit`](./skills/security-audit/SKILL.md) when the question turns to exploitability |
| **Fundraising** | [`market-research`](./skills/market-research/SKILL.md) → [`product-positioning`](./skills/product-positioning/SKILL.md) → [`go-to-market`](./skills/go-to-market/SKILL.md) → [`investor-memo`](./skills/investor-memo/SKILL.md) / [`investor-materials`](./skills/investor-materials/SKILL.md) (shared `fundraising/facts.md`) → [`investor-outreach`](./skills/investor-outreach/SKILL.md), polished with [`unslop`](./skills/unslop/SKILL.md) |
| **Content** | [`article-writing`](./skills/article-writing/SKILL.md) or [`academic-writing`](./skills/academic-writing/SKILL.md) → [`social-content`](./skills/social-content/SKILL.md) to repurpose, each running [`unslop`](./skills/unslop/SKILL.md) as the final pass |
| **Design & media** | [`product-explainer-video`](./skills/product-explainer-video/SKILL.md): position → script → storyboard → produce → variants. [`slides`](./skills/slides/SKILL.md) for presentations; [`design-system`](./skills/design-system/SKILL.md) for tokens, visual audits, and slop checks |

## Reference

Everything splits on one axis: **who invokes it.**

| Kind | Who invokes it | How | Its job |
|------|----------------|-----|---------|
| **cmd** | You, or the agent when the task fits | `/praxis:<skill-name>` | Orchestrate multi-stage pipelines and interactive tools that produce artifacts |
| **ref** | Agents, automatically | Loaded when the task is relevant | Hold conventions and patterns |
| **agent** | Dispatched autonomously or called directly | `@praxis:<agent-name>` | Specialist workers for review, debugging, TDD, planning, infra, docs, and writing |

### Workflow Skills (cmd)

Call as `/praxis:<name>`.

**Engineering & planning**

| Skill | What it does for you |
|-------|----------------------|
| [`distill`](./skills/distill/SKILL.md) | Idea dump → elicit → specify → slice → triage → execute → track (see above) |
| [`project-management`](./skills/project-management/SKILL.md) | Formal `REQ-`/`AC-` specs, single-session phased plans, and GitHub issues with sub-issues, dependencies, and milestones |
| [`blueprint`](./skills/blueprint/SKILL.md) | Multi-session, multi-PR construction plans in `plan/` with cold-start step briefs, dependency waves, adversarial review, and a change log |
| [`ideation`](./skills/ideation/SKILL.md) | Parallel divergent ideation with isolated subagents under distinct cognitive frames, followed by clustering, trap flagging, and a shortlist |
| [`harness-design`](./skills/harness-design/SKILL.md) | Specs for recurring agent workflows covering roles, context boundaries, tool gates, observation handling, validation isolation, and recovery |
| [`adhd`](./skills/adhd/SKILL.md) | ADHD-friendly output mode: action first, bounded steps, restated state, concrete time estimates, runnable wins |

**Audit & analysis**

| Skill | What it does for you |
|-------|----------------------|
| [`adversarial-review`](./skills/adversarial-review/SKILL.md) | Catches sandbagging, polite lies, silent fallbacks, disabled guards, test theatre, sharp edges, and regressions via scanner, claim ledger, orthogonal lenses, optional cross-family CLIs, and verification |
| [`security-audit`](./skills/security-audit/SKILL.md) | Adversarial security audit where hunters generate candidates, a blinded panel tries to refute them, a final critic checks the report, and only survivors land |
| [`state-audit`](./skills/state-audit/SKILL.md) | Finds implicit state machines, proves which invalid states are reachable, decides to model/tolerate/delete, and migrates without conflating refactor with fix |
| [`reverse-engineer`](./skills/reverse-engineer/SKILL.md) | Analyzes shipped artifacts (binaries, app bundles, APKs, Electron/asar, firmware, WASM, captures) and labels every claim `Observed`, `Inferred`, or `Unknown` |

**Writing, design & media**

| Skill | What it does for you |
|-------|----------------------|
| [`article-writing`](./skills/article-writing/SKILL.md) | Blog posts, essays, guides, tutorials, and newsletters in a voice derived from your examples |
| [`academic-writing`](./skills/academic-writing/SKILL.md) | Research paper sections, paragraph flow, claim-evidence mapping, and capped reviewer self-review |
| [`social-content`](./skills/social-content/SKILL.md) | Platform-native posts for X, LinkedIn, TikTok, YouTube metadata, and newsletter promos, repurposed from long-form |
| [`unslop`](./skills/unslop/SKILL.md) | Strips AI tells from prose (staging, triads, dashes, inflation, bold-label lists, chat residue) while keeping every fact |
| [`product-explainer-video`](./skills/product-explainer-video/SKILL.md) | 30–90s explainer: position → script → storyboard → produce (HTML/Remotion) → social variants |
| [`slides`](./skills/slides/SKILL.md) | Zero-dependency HTML presentations from scratch or PPT/PPTX conversion with visual style exploration |
| [`design-system`](./skills/design-system/SKILL.md) | Design token sets, WCAG AA visual audits (browser or static fallback), and AI visual-slop detection |

**Business & fundraising**

| Skill | What it does for you |
|-------|----------------------|
| [`market-research`](./skills/market-research/SKILL.md) | Competitive analysis, TAM/SAM/SOM sizing, and fund diligence with fetched or user-supplied source attribution |
| [`product-positioning`](./skills/product-positioning/SKILL.md) | Differentiation diagnosis and one concrete positioning move (Purple Cow) |
| [`go-to-market`](./skills/go-to-market/SKILL.md) | GTM strategy from problem statement to launch plan with anti-fabrication guardrails |
| [`investor-memo`](./skills/investor-memo/SKILL.md) | Investment memos in founder-facing and VC-internal formats, aligned with `fundraising/facts.md` |
| [`investor-materials`](./skills/investor-materials/SKILL.md) | Pitch decks, one-pagers, accelerator applications, and financial models synced to `fundraising/facts.md` |
| [`investor-outreach`](./skills/investor-outreach/SKILL.md) | Cold emails, warm intro blurbs, follow-ups, and update emails with tight word caps |

### Reference Skills (ref)

Loaded automatically. You never call these.

| Go | Discipline it holds |
|----|---------------------|
| [`go-standards`](./skills/go-standards/SKILL.md) | Naming, formatting, layout, and `golangci-lint` v2 configuration |
| [`go-patterns`](./skills/go-patterns/SKILL.md) | Idiomatic Go patterns, concurrency, and error handling |
| [`go-backend`](./skills/go-backend/SKILL.md) | HTTP handlers, middleware, service structs, `pgx/v5`, graceful shutdown |
| [`go-testing`](./skills/go-testing/SKILL.md) | Table-driven tests, subtests, benchmarks, fuzzing, and coverage |

| TypeScript & web | Discipline it holds |
|------------------|---------------------|
| [`typescript-standards`](./skills/typescript-standards/SKILL.md) | Naming, strict typing, ESLint v9 flat config, and project structure |
| [`bun-backend`](./skills/bun-backend/SKILL.md) | API routes, Zod validation, typed middleware, Redis caching, `pg` pooling, graceful shutdown |
| [`bun-runtime`](./skills/bun-runtime/SKILL.md) | Bun as runtime, package manager, bundler (`--target=bun`), and test runner |
| [`frontend-patterns`](./skills/frontend-patterns/SKILL.md) | React, Next.js, state management, accessibility, and performance |

| Data & API | Discipline it holds |
|------------|---------------------|
| [`api-design`](./skills/api-design/SKILL.md) | REST conventions (`/api/v1`), canonical error envelope, cursor pagination, versioning |
| [`postgres-patterns`](./skills/postgres-patterns/SKILL.md) | Query optimization, indexing, schema design, standard RLS, and audit queries |
| [`database-migrations`](./skills/database-migrations/SKILL.md) | Zero-downtime schema changes, `goose`, keyset backfills, and `sqlc` |

| Ops | Discipline it holds |
|-----|---------------------|
| [`docker-patterns`](./skills/docker-patterns/SKILL.md) | Environment-neutral Compose, multi-stage builds, secrets handling, and `.dockerignore` |
| [`conventional-commits`](./skills/conventional-commits/SKILL.md) | Conventional Commits 1.0.0 with SemVer correlation (including `!` / `BREAKING CHANGE`) |

### Agents

Dispatched autonomously or invoked directly with `@praxis:<name>` (or `--agent praxis:<name>`).

| Agent | Watches for |
|-------|-------------|
| [`api`](./agents/api.md) | API contract design, validation, error envelopes, client-server consistency |
| [`architecture`](./agents/architecture.md) | System design, scalability, ADRs, technical trade-offs |
| [`database`](./agents/database.md) | PostgreSQL optimization, schema design, migrations, RLS, read-only `EXPLAIN ANALYZE` |
| [`debug`](./agents/debug.md) | Systematic root-cause analysis and minimal regression-tested fixes |
| [`documentation`](./agents/documentation.md) | Codemap generation, README updates, documentation freshness |
| [`frontend`](./agents/frontend.md) | React, Next.js, Tailwind CSS, accessibility, responsive patterns |
| [`go`](./agents/go.md) | Go security, concurrency, error handling, idiomatic patterns, performance |
| [`infra`](./agents/infra.md) | Kubernetes, Dockerfiles, Compose, CI/CD, deployment configuration |
| [`planning`](./agents/planning.md) | Single-session phased implementation planning for features and refactors |
| [`security`](./agents/security.md) | Vulnerability detection, secrets scanning, OWASP Top 10:2021, separate dependency advisory |
| [`tdd`](./agents/tdd.md) | Red-green-refactor enforcement with unit/integration separation |
| [`typescript`](./agents/typescript.md) | Type safety, async correctness, security, Node/web patterns |
| [`writing`](./agents/writing.md) | Architecture docs, investor materials, and explanatory plans with `unslop` |

## Development

```bash
make help          # Show all targets
make validate      # Validate manifests, frontmatter, and claude plugin validate
make list          # Show all agents and skills with descriptions
make install       # Show local dev command (claude --plugin-dir)
make release       # Validate + bump version + commit + tag + push
```

<details>
<summary><strong>Architecture</strong> — how Claude Code loads plugins, agents, and skills</summary>

<br>

<p align="center">
  <img src="assets/claude_code_architecture_layers.svg" alt="Claude Code Architecture Layers" width="700" />
</p>

<p align="center">
  <img src="assets/claude_code_runtime_invocation_flow.svg" alt="Claude Code Runtime Invocation Flow" width="700" />
</p>

</details>

## Why "Praxis"

From Ancient Greek **πρᾶξις** (*prâxis*), meaning "action" or "practice," specifically the kind of doing where you learn by doing. Aristotle distinguished three kinds of knowledge:

| Kind | Means | Where it shows up |
|------|-------|-------------------|
| **theoria** | Contemplation (knowing for the sake of knowing) | Math, philosophy, cosmology |
| **techne** | Craft (knowing how to make things) | Building, medicine, art |
| **praxis** | Knowledge from engaged action: act, reflect, adjust, act again | This repo |

The distinction that matters is praxis against techne. Techne produces an external product like a house or a sculpture; praxis transforms the practitioner. This repo evolves as you use it, notice what breaks or is missing, and refine the skills through practice.

## Credits

Nothing here is copied verbatim. Each source below contributed an idea reimplemented in this repo's own voice; licences are noted where the source carries one.

| Skill | Source | Licence | What it contributed |
|-------|--------|---------|---------------------|
| `distill` | [mattpocock/skills](https://github.com/mattpocock/skills) | MIT | Frontier-round grilling, synthesis-without-reinterview, tracer-bullet tickets, triage states |
| `distill` | [automazeio/ccpm](https://github.com/automazeio/ccpm) | MIT | The execute and track delivery phases, rebuilt on GitHub's native dependency graph instead of local state files |
| `project-management` | [github/awesome-copilot](https://github.com/github/awesome-copilot) | MIT | Spec and plan templates |
| `ideation` | [UditAkhourii/adhd](https://github.com/UditAkhourii/adhd) | MIT | Generator/critic split, context isolation invariant, pre-flight gate, and trap flagging |
| `harness-design` | SoL-Pi (Liu et al., NVIDIA/NTU/MIT, [arXiv:2609.20519](https://arxiv.org/abs/2609.20519)) | — | Capability-tolerance ordering, validation isolation, observation reduction, compaction policy, and action fusion |
| `adhd` | [ayghri/i-have-adhd](https://github.com/ayghri/i-have-adhd) | MIT | Action-first formatting, bounded steps, visible state, and concrete time estimates |
| `academic-writing` | [pengsida/learning_research](https://github.com/pengsida/learning_research) via [Master-cai/Research-Paper-Writing-Skills](https://github.com/Master-cai/Research-Paper-Writing-Skills) and Simone A. Fried (Harvard GSE) | MIT | Paper story questions, section skeletons, hourglass model, hook catalog, and paragraph anatomy |
| `slides` | [@zarazhangrui](https://github.com/zarazhangrui) | — | Visual exploration previews over abstract style questionnaires |
| `postgres-patterns` | Supabase Agent Skills | MIT | Indexing, query optimization, and RLS best-practice reference (generalized to standard PostgreSQL) |
| `product-explainer-video` | [gtmagents/gtm-agents](https://github.com/gtmagents/gtm-agents) | Apache-2.0 | The five-beat scriptwriting framework |
| `product-explainer-video` | [iart-ai/explainer-video-skills](https://github.com/iart-ai/explainer-video-skills) | MIT | Production workflow and verify scripts, vendored. Routes to the other [iart-ai motion packs](https://github.com/iart-ai/motion-skills) when installed |
| `adversarial-review` | [grantoverton/claudversarial](https://github.com/grantoverton/claudversarial) | — | Cross-family adversarial review premise and strictly read-only posture against silent capability downgrades |
| `adversarial-review` | [edsmashd/sandbagging-audit-skill](https://github.com/edsmashd/sandbagging-audit-skill) | — | Sandbagging taxonomy (polite lies, silent fallbacks, disabled guards, test theatre, wrong units, CPU/model fallbacks), claim ledger, deterministic scanner, and model-family honesty |
| `adversarial-review` | [j-wang/adversarial-review-skill](https://github.com/j-wang/adversarial-review-skill) | — | Fresh-eyes + external CLI panel pattern and treating reviewer allegations as untrusted until verified against code |
| `adversarial-review` | [buildingopen/bouncer](https://github.com/buildingopen/bouncer) | — | Lightweight pre-stop gate mode (`gate` vs `panel`) and optional cross-family quality gating (documented via `harness-design`) |
| `adversarial-review` | [fullo/claude-adversarial-skill](https://github.com/fullo/claude-adversarial-skill) | — | Chain-of-Verification (CoV) claim questioning and skeptical verification workflow |
| `adversarial-review` | [addyosmani/adverse](https://github.com/addyosmani/adverse) | — | Three orthogonal personas (Auditor, Adversary, Pragmatist), anonymized Round 2 cross-examination, and `SHIP` / `SHIP-WITH-CAVEATS` / `REJECT` verdicts |
| `adversarial-review` | [trailofbits/skills](https://github.com/trailofbits/skills) | CC BY-SA 4.0 | Differential git-history invariant and caller blast-radius checks (`differential-review`) and misuse-footgun framing (`sharp-edges`) |
| `security-audit` | [cloudflare/security-audit-skill](https://github.com/cloudflare/security-audit-skill) and its [harness write-up](https://blog.cloudflare.com/build-your-own-vulnerability-harness) | — | The coverage ledger, the two-mode gate, and the proof-against-an-untouched-tree rule |
| `security-audit` | [trailofbits/skills](https://github.com/trailofbits/skills) | CC BY-SA 4.0 | Invariants-before-vulnerabilities modelling, the refutation gates, and the `## Rationalizations to Reject` house pattern |
| `security-audit` | [google/mantis](https://github.com/google/mantis) | Apache-2.0 | Severity caps, wave-based hunting, and the barrier-not-transport rule |
| `security-audit` | [OWASP Secure Agent Playbook](https://github.com/OWASP/secure-agent-playbook) | CC BY 4.0 | The agentic and MCP attack class |
| `security-audit` | Anthropic's `claude-security` plugin and the `security-review` command shipped with Claude Code | — | The adversarial panel, the severity-versus-confidence split, and coverage-honesty reporting |
| `reverse-engineer` | [aicodeking/leanrea](https://github.com/aicodeking/leanrea) | MIT | The cost-ordered funnel, imports-as-capability-map framing, batched recon, and the slice-don't-cat context defense |
| `reverse-engineer` | [morluto/rea](https://github.com/morluto/rea) | MIT | The Observed/Inferred/Unknown contract, the rule against turning incomplete evidence into behavioral absence, summary-first drilling, and untrusted-target-content handling. Drivable as an optional MCP, never required |
| `state-audit` | A widely shared one-line prompt by [Steve Ruiz](https://x.com/steveruizok), October 2026 (*"find all of the implicit state machines in my app"*) | — | The premise and objections: the reachability gate answers the call for a real code path behind every suspicious transition, the three-verdict triage answers "some are normal and not worth changing", and the representation-versus-behavior split answers "without breaking anything" |
| `state-audit` | [Harel, *Statecharts*](https://www.sciencedirect.com/science/article/pii/0167642387900359) (1987) | — | Orthogonal regions over flat enums |
| `state-audit` | [Leon's "The Implicit State Machine"](https://leonsnotes.ca/2026/05/03/the-implicit-state-machine/) | — | The detection smells |
| `state-audit` | [Fowler, *Parallel Change*](https://martinfowler.com/bliki/ParallelChange.html) | — | Expand → migrate → contract, run over characterization tests |
| `state-audit` | [Netlify's Agent Experience principles](https://www.netlify.com/agent-experience/) | — | The AX criteria, read at codebase level |

## Contributing

Open an issue or PR. If you're adding a skill, run `make validate` before pushing.

## License

MIT
