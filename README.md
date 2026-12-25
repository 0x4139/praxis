# Praxis

**Dev toolkit built through practice, not theory.**

36 composable Markdown skills for Codex, Cursor, OpenCode, Gemini CLI, and any Agent Skills-compatible coding agent.

- **Plain Markdown.** Every skill is a readable file you can inspect, question, and adapt.
- **Composable.** Run a pipeline end to end, or pull one stage and skip the rest.
- **No hidden process.** Zero background hooks, zero runtime dependencies, and no per-repo setup step.

## Install

```bash
# Interactive (auto-detects installed agents)
npx skills add 0x4139/praxis

# Install all skills to specific agents (add -g for global install)
npx skills add 0x4139/praxis --skill '*' -a codex -a cursor -a opencode -a gemini-cli

# List and pick only the skills you want
npx skills add 0x4139/praxis --list
npx skills add 0x4139/praxis --skill distill --skill adversarial-review -a codex -a cursor -a opencode
```

<details>
<summary><strong>Updating &amp; local development</strong></summary>

<br>

Update installed skills:

```bash
npx skills update
```

Install from a local checkout:

```bash
npx skills add /path/to/praxis --skill '*' -a codex -a cursor -a opencode
```

</details>

## Flows

Skills chain into end-to-end flows. Enter or leave at any phase:

```mermaid
flowchart LR
    A["① Shape<br/>ideation · distill"] --> B["② Plan<br/>project-management · blueprint"]
    B --> C["③ Build<br/>execute · conventional-commits"]
    C --> D["④ Audit<br/>adversarial-review · security-audit · state-audit · reverse-engineer"]
    D -.->|"findings become work"| A
```

| Flow | Chain |
|------|-------|
| **Idea → shipped** | [`distill`](./skills/distill/SKILL.md): elicit → specify → slice → triage → execute, with **track** at any point |
| **Spec → tracked execution** | [`project-management`](./skills/project-management/SKILL.md): spec → plan → issues, then [`conventional-commits`](./skills/conventional-commits/SKILL.md) while building |
| **Multi-session work** | [`ideation`](./skills/ideation/SKILL.md) → [`distill`](./skills/distill/SKILL.md) → [`blueprint`](./skills/blueprint/SKILL.md) for cold-start step briefs in `plan/` |
| **Code & agent integrity** | [`adversarial-review`](./skills/adversarial-review/SKILL.md): scope → scan → claim → panel → verify → verdict (hands off to [`security-audit`](./skills/security-audit/SKILL.md) or [`state-audit`](./skills/state-audit/SKILL.md)) |
| **Security** | [`security-audit`](./skills/security-audit/SKILL.md): scope → model → hunt → verify → report (**prove** and **patch** on request) |
| **Hidden state** | [`state-audit`](./skills/state-audit/SKILL.md): survey → chart → reach → decide (**migrate** on request, **register** always) |
| **Reverse engineering** | [`reverse-engineer`](./skills/reverse-engineer/SKILL.md): frame → route → inventory → trace → record → close (hands off to [`security-audit`](./skills/security-audit/SKILL.md) for exploitability) |
| **Fundraising** | [`market-research`](./skills/market-research/SKILL.md) → [`product-positioning`](./skills/product-positioning/SKILL.md) → [`go-to-market`](./skills/go-to-market/SKILL.md) → [`investor-memo`](./skills/investor-memo/SKILL.md) / [`investor-materials`](./skills/investor-materials/SKILL.md) (`fundraising/facts.md`) → [`investor-outreach`](./skills/investor-outreach/SKILL.md), polished with [`unslop`](./skills/unslop/SKILL.md) |
| **Content** | [`article-writing`](./skills/article-writing/SKILL.md) or [`academic-writing`](./skills/academic-writing/SKILL.md) → [`social-content`](./skills/social-content/SKILL.md), each finishing with [`unslop`](./skills/unslop/SKILL.md) |
| **Design & media** | [`product-explainer-video`](./skills/product-explainer-video/SKILL.md): position → script → storyboard → produce → variants; [`slides`](./skills/slides/SKILL.md) for decks; [`design-system`](./skills/design-system/SKILL.md) for tokens and WCAG audits |

<details>
<summary><strong>Inside the distill pipeline (elicit → ship)</strong></summary>

<br>

```mermaid
flowchart LR
    dump(["messy idea"]) --> elicit --> specify --> slice --> triage --> execute --> ship(["shipped"])
    slice -.-> track
    triage -.-> track
    execute -.-> track
    track(["track · where are we?"])
```

Enter at any stage; arrive with a finished spec and it goes straight to slicing.

| Stage | What it does |
|-------|--------------|
| **elicit** | Frontier-round questioning. Splits tangled ideas, recommends an answer per question, and looks up repo facts via subagents so only *decisions* come to you |
| **specify** | Synthesizes settled decisions into a spec file without re-interviewing |
| **slice** | Breaks the spec into vertical-slice tickets with native blocked-by edges and optional milestones |
| **triage** | Sorts issues into `needs-triage` / `needs-info` / `ready-for-agent` / `ready-for-human` / `in-progress` / `wontfix` with verified agent briefs |
| **execute** | Works frontier tickets off GitHub: one epic worktree in solo mode, or one isolated worktree and branch per ticket in parallel mode |
| **track** | Live standup, frontier, and blockers from GitHub's dependency graph (`Done > Blocked > In progress > Next`), with no local state files |

</details>

## Skills

- **Workflow skills (23):** user- or agent-invoked pipelines and interactive tools.
- **Reference skills (13):** loaded automatically when the task matches to hold coding conventions.

### Workflow Skills (23)

**Engineering & planning**

| Skill | Summary |
|-------|---------|
| [`distill`](./skills/distill/SKILL.md) | Idea dump → elicit → specify → slice → triage → execute → track |
| [`project-management`](./skills/project-management/SKILL.md) | Formal `REQ-`/`AC-` specs, single-session phased plans, and GitHub issue operations |
| [`blueprint`](./skills/blueprint/SKILL.md) | Multi-session, multi-PR plans in `plan/` with cold-start briefs, waves, and review |
| [`ideation`](./skills/ideation/SKILL.md) | Parallel isolated subagents under distinct frames, clustered into a shortlist |
| [`harness-design`](./skills/harness-design/SKILL.md) | Specs for recurring agent workflows, context boundaries, validation isolation, and recovery |
| [`adhd`](./skills/adhd/SKILL.md) | Action-first output mode with bounded steps, restated state, and concrete estimates |

**Audit & analysis**

| Skill | Summary |
|-------|---------|
| [`adversarial-review`](./skills/adversarial-review/SKILL.md) | Sandbagging, polite lies, silent fallbacks, test theatre, and regressions via scanner + panel |
| [`security-audit`](./skills/security-audit/SKILL.md) | Multi-agent security audit with blinded refutation panel and final critic |
| [`state-audit`](./skills/state-audit/SKILL.md) | Implicit state machine sweep, reachability proof, model/tolerate/delete, safe migration |
| [`reverse-engineer`](./skills/reverse-engineer/SKILL.md) | Shipped artifact analysis labelling claims `Observed`, `Inferred`, or `Unknown` |

**Writing, design & media**

| Skill | Summary |
|-------|---------|
| [`article-writing`](./skills/article-writing/SKILL.md) | Blog posts, essays, guides, tutorials, and newsletters matching supplied voice examples |
| [`academic-writing`](./skills/academic-writing/SKILL.md) | Paper sections, claim-evidence mapping, paragraph flow, and capped reviewer self-review |
| [`social-content`](./skills/social-content/SKILL.md) | Platform-native X, LinkedIn, TikTok, YouTube metadata, and newsletter promos |
| [`unslop`](./skills/unslop/SKILL.md) | Strips AI tells from prose while preserving facts and voice |
| [`product-explainer-video`](./skills/product-explainer-video/SKILL.md) | 30–90s explainer videos: position, script, storyboard, HTML/Remotion, social variants |
| [`slides`](./skills/slides/SKILL.md) | Zero-dependency HTML decks from scratch or PPT/PPTX conversion |
| [`design-system`](./skills/design-system/SKILL.md) | Design tokens, WCAG AA audits (browser or static), and AI visual-slop detection |

**Business & fundraising**

| Skill | Summary |
|-------|---------|
| [`market-research`](./skills/market-research/SKILL.md) | Competitive analysis, TAM/SAM/SOM, and fund diligence with source attribution |
| [`product-positioning`](./skills/product-positioning/SKILL.md) | Differentiation diagnosis and one concrete positioning move |
| [`go-to-market`](./skills/go-to-market/SKILL.md) | Problem-to-launch GTM strategy with anti-fabrication guardrails |
| [`investor-memo`](./skills/investor-memo/SKILL.md) | Founder-facing and VC-internal memos synced to `fundraising/facts.md` |
| [`investor-materials`](./skills/investor-materials/SKILL.md) | Decks, one-pagers, accelerator apps, and models synced to `fundraising/facts.md` |
| [`investor-outreach`](./skills/investor-outreach/SKILL.md) | Concise, personalized cold emails, warm intros, follow-ups, and updates |

### Reference Skills (13)

| Stack | Skill | Discipline |
|-------|-------|------------|
| Go | [`go-standards`](./skills/go-standards/SKILL.md) | Naming, formatting, layout, and `golangci-lint` v2 config |
| Go | [`go-patterns`](./skills/go-patterns/SKILL.md) | Idiomatic Go patterns, concurrency, and error handling |
| Go | [`go-backend`](./skills/go-backend/SKILL.md) | HTTP handlers, middleware, service structs, `pgx/v5`, shutdown |
| Go | [`go-testing`](./skills/go-testing/SKILL.md) | Table-driven tests, subtests, benchmarks, fuzzing, coverage |
| TS & web | [`typescript-standards`](./skills/typescript-standards/SKILL.md) | Naming, strict typing, ESLint v9 flat config, layout |
| TS & web | [`bun-backend`](./skills/bun-backend/SKILL.md) | API routes, Zod validation, typed middleware, Redis, `pg` pooling |
| TS & web | [`bun-runtime`](./skills/bun-runtime/SKILL.md) | Bun runtime, package manager, bundler (`--target=bun`), tests |
| TS & web | [`frontend-patterns`](./skills/frontend-patterns/SKILL.md) | React, Next.js, state, accessibility, and performance |
| Data & API | [`api-design`](./skills/api-design/SKILL.md) | REST conventions (`/api/v1`), error envelope, cursor pagination |
| Data & API | [`postgres-patterns`](./skills/postgres-patterns/SKILL.md) | Indexing, schema design, standard RLS, and audit queries |
| Data & API | [`database-migrations`](./skills/database-migrations/SKILL.md) | Zero-downtime schema changes, `goose`, keyset backfills, `sqlc` |
| Ops | [`docker-patterns`](./skills/docker-patterns/SKILL.md) | Neutral Compose, multi-stage builds, secrets, `.dockerignore` |
| Ops | [`conventional-commits`](./skills/conventional-commits/SKILL.md) | Conventional Commits 1.0.0 and SemVer correlation |

## Development

```bash
make help          # Show all targets
make validate      # Validate skill frontmatter, scripts, and README links
make list          # Show all skills with descriptions
make install       # Show npx skills install commands
make release       # Validate + tag next semver + push
```

## Why "Praxis"

From Ancient Greek **πρᾶξις** (*prâxis*), knowledge gained from engaged action: act, reflect, adjust, act again. Unlike *techne* (which produces a finished artifact once), praxis changes how the practitioner works. This toolkit evolves as you use it, notice what breaks, and tighten the skills.

## Credits

Nothing here is copied verbatim. Each source contributed an idea reimplemented in this repo's own voice; licences are noted where present.

<details>
<summary><strong>Credits &amp; inspirations (29 sources)</strong></summary>

<br>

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
| `reverse-engineer` | [aicodeking/leanrea](https://github.com/aicodeking/leanrea) | MIT | The cost-ordered funnel, imports-as-capability-map framing, batched recon, and the slice-don't-cat context defense |
| `reverse-engineer` | [morluto/rea](https://github.com/morluto/rea) | MIT | The Observed/Inferred/Unknown contract, the rule against turning incomplete evidence into behavioral absence, summary-first drilling, and untrusted-target-content handling. Drivable as an optional MCP, never required |
| `state-audit` | A widely shared one-line prompt by [Steve Ruiz](https://x.com/steveruizok), October 2026 (*"find all of the implicit state machines in my app"*) | — | The premise and objections: the reachability gate answers the call for a real code path behind every suspicious transition, the three-verdict triage answers "some are normal and not worth changing", and the representation-versus-behavior split answers "without breaking anything" |
| `state-audit` | [Harel, *Statecharts*](https://www.sciencedirect.com/science/article/pii/0167642387900359) (1987) | — | Orthogonal regions over flat enums |
| `state-audit` | [Leon's "The Implicit State Machine"](https://leonsnotes.ca/2026/05/03/the-implicit-state-machine/) | — | The detection smells |
| `state-audit` | [Fowler, *Parallel Change*](https://martinfowler.com/bliki/ParallelChange.html) | — | Expand → migrate → contract, run over characterization tests |
| `state-audit` | [Netlify's Agent Experience principles](https://www.netlify.com/agent-experience/) | — | The AX criteria, read at codebase level |

</details>

## Contributing

Open an issue or PR. Run `make validate` before pushing.

## License

MIT
