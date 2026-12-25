# Scope

Pin down the exact target, baseline, caller blast radius, and available model families before reading diffs or dispatching reviewers.

## 1. Resolve Target and Mode

| Target | How to capture |
|--------|----------------|
| **PR** | `gh pr view --json number,title,body,baseRefName` and `gh pr diff` |
| **Commit range** | `git diff <base>...HEAD` and `git log --oneline <base>..HEAD` |
| **Staged changes** | `git diff --staged` |
| **Working tree** | `git diff` (note untracked files via `git status --short`) |
| **Named paths** | Exact files or directories supplied by the user |
| **Recent agent turn** | Current diff plus the user's request and the agent's completion claims |

Resolve the default base dynamically when none is given:

```bash
git symbolic-ref refs/remotes/origin/HEAD 2>/dev/null | sed 's@^refs/remotes/origin/@@'
```

State the resolved base ref and any dirty working tree state explicitly so they appear in `verdict.md` Coverage.

Select mode:
- **Gate mode** for quick pre-stop or small single-file checks.
- **Panel mode** for PRs, multi-file diffs, refactors, migrations, or explicit adversarial review requests.

## 2. Differential & Blast-Radius Recon

Before reviewing lines in isolation, gather history and caller context for modified files:

1. **Recent history on touched invariants:**
   ```bash
   git log -n 5 --oneline -- <changed-files>
   ```
   Use `git blame` on deleted guards, checks, or comments to see what bug or incident originally introduced them.
2. **Caller blast radius:** grep for callers of every modified public function, exported type, route, CLI flag, or config key (`rg -n '<symbol>'`). Note callers that were not updated.
3. **Test surface:** list the test files modified alongside the change and the existing test files covering untouched callers.

## 3. Probe Available Model Families

Check installed CLIs without installing anything or touching network auth:

```bash
for b in claude codex gemini agy; do
  printf "%-8s %s\n" "$b" "$(command -v "$b" 2>/dev/null || echo missing)"
done
```

Record what is actually available for `providers.md`. Never install a CLI or run `npx` unprompted.

## Exit

Target, base ref, mode, dirty state, touched-invariant history, caller list, and available CLIs recorded. For very large diffs in `panel` mode, confirm scope and whether to include external CLI dispatch before spending tokens. Hand to `scan.md`.
