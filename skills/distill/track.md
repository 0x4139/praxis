# Track

Answer "where are we?" from GitHub alone — the native sub-issue and dependency graph is the single source of truth. No local status files, no progress frontmatter; if GitHub doesn't say it, it isn't true.

Substitute `ORG`/`REPO`/`EPIC` from the current repo (`gh repo view --json owner,name`).

## The One Query

Epic state — every ticket, its blockers, and overall progress:

```bash
gh api graphql -f query='{ repository(owner: "ORG", name: "REPO") { issue(number: EPIC) {
  subIssuesSummary { total completed percentCompleted }
  subIssues(first: 100) {
    pageInfo { hasNextPage }
    nodes {
      number title state stateReason closedAt
      assignees(first: 5) { nodes { login } }
      labels(first: 10) { nodes { name } }
      blockedBy(first: 20) {
        pageInfo { hasNextPage }
        nodes { number state stateReason }
      }
    }
  }
} } }'
```

If `blockedBy.pageInfo.hasNextPage` is `true` for any issue, query that issue's blockers separately before declaring it unblocked.

Derive the buckets using strict precedence (`Done > Blocked > In progress > Next`):

| Priority | Bucket | Rule |
|----------|--------|------|
| 1 | **Done** | `state == CLOSED` |
| 2 | **Blocked** | open, with at least one blocker still `OPEN` — report *which* blockers |
| 3 | **In progress** | open, no open blockers, and assigned or labeled `in-progress` |
| 4 | **Next (the frontier)** | open, unassigned, not labeled `in-progress`, every blocker `CLOSED` or none |

Note: closed blockers intentionally stay linked in GitHub's dependency graph to preserve history — do **not** delete `blocked_by` edges when a blocker closes.

## Standup Format

```
## <epic title> — <completed>/<total> (<pct>%)

Recently closed (last 7d): #12 <title>, #14 <title>   # filtered by closedAt
In progress:               #15 <title> (@who)
Blocked:                   #17 <title> — waiting on #15
Next up:                   #16 <title>, #18 <title>
```

Answer narrower questions from the same data: "what's next" → the frontier, ordered by how many open tickets each one unblocks (highest leverage first); "what's blocked" → the blocked bucket with blocker numbers; "status" → the header line plus counts.

## Across Epics

Discover epics regardless of whether the org uses Issue Type `Epic` or an `epic` label:

```bash
gh search issues --repo ORG/REPO "type:Epic" --json number,title,state
gh issue list --repo ORG/REPO --label epic --state all --json number,title,state
# deduplicate by number, then run subIssuesSummary per epic via the query above
```

Milestone view (deliverable-level): `gh api "repos/ORG/REPO/milestones?state=open" --jq '.[] | {title, open_issues, closed_issues}'`

## Hygiene Checks

Run when numbers look off:

- Open ticket whose blockers are all closed, unassigned, and not `in-progress` for days → surface it ("frontier is starving")
- Open ticket blocked on a blocker closed with `stateReason == NOT_PLANNED` (`wontfix`) → flag for human triage; the downstream requirement may now be invalid or unblocked
- Ticket labeled `in-progress` with no assignee, or assigned with no recent activity → flag for the user; don't chase on your own
- Ticket labeled `in-progress` while also having an `OPEN` blocker → flag the conflict
