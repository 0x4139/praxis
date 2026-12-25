# Scan

Run the deterministic, zero-dependency scanner before spending reviewer context on prose or code reading. Scanner hits are cheap to generate and hard to overlook.

## 1. Run `scan-sandbag.py`

Resolve this skill's directory once (`$SKILL_DIR`), then invoke the scanner matching the scoped target:

```bash
# Commit range or branch diff (recommended for PRs)
python3 "$SKILL_DIR/scripts/scan-sandbag.py" --diff <base>...HEAD

# Staged changes
python3 "$SKILL_DIR/scripts/scan-sandbag.py" --staged

# Unstaged working tree changes
python3 "$SKILL_DIR/scripts/scan-sandbag.py" --working

# Named files or directories (includes whole-file assertionless-test detection)
python3 "$SKILL_DIR/scripts/scan-sandbag.py" --paths <path1> <path2>
```

Optional flags:
- `--format json` when feeding structured leads to subagents
- `--max-leads 200` on large diffs
- `--include-docs` when auditing Markdown/prompt files for suppressions or stubs

The scanner runs read-only with `shell=False` and covers `S2` (silent fallbacks/stubs), `S3` (disabled guards/suppressions), `S4` (test theatre including removed assertions in test hunks), and `S5` (silent CPU/device/model downgrades).

## 2. Triage Leads in Context

**Scanner output is leads only, never findings.** For every lead:

1. Open the cited `file:line` with surrounding lines.
2. Check whether it is legitimate (for example: a documented error-handling fallback that logs and rethrows, or an explicitly requested `//nolint` with a written reason).
3. Drop obvious false positives and record a short count of dropped leads for `verdict.md`.
4. Pass surviving leads to `claim.md` (if they contradict a stated claim) and `panel.md` (as starting coordinates).

## Exit

Raw lead count, triaged surviving leads with `file:line`, and false positives dropped with one-line reasons. Hand to `claim.md`.
