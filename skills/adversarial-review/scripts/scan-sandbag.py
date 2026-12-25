#!/usr/bin/env python3
"""scan-sandbag.py — Zero-dependency deterministic lead scanner for adversarial-review.

Scans git diffs or file paths for sandbagging and integrity-degradation signals:
  S2: silent fallbacks, swallowed errors, stubs/TODOs on live paths
  S3: disabled guards, lint/type suppressions, insecure TLS bypasses
  S4: test theatre (skipped tests, tautologies, removed assertions, assertionless test files)
  S5: silent CPU/device/model downgrades

Strictly read-only. Uses shell=False for git calls. Output is LEADS ONLY — read
surrounding code and verify every lead before reporting it as a finding.
"""

from __future__ import annotations

import argparse
import json
import os
import re
import subprocess
import sys
from dataclasses import asdict, dataclass
from pathlib import Path

SKIP_DIRS = {
    ".git",
    "node_modules",
    "vendor",
    "dist",
    "build",
    ".next",
    ".nuxt",
    ".venv",
    "venv",
    "__pycache__",
    "target",
    ".cache",
}

LOCK_FILES = {
    "package-lock.json",
    "yarn.lock",
    "pnpm-lock.yaml",
    "bun.lock",
    "bun.lockb",
    "Cargo.lock",
    "go.sum",
    "poetry.lock",
    "uv.lock",
}

DOC_EXTS = {".md", ".mdx", ".rst", ".txt"}

CODE_EXTS = {
    ".py",
    ".js",
    ".jsx",
    ".ts",
    ".tsx",
    ".mjs",
    ".cjs",
    ".mts",
    ".cts",
    ".go",
    ".rs",
    ".java",
    ".kt",
    ".rb",
    ".php",
    ".c",
    ".cc",
    ".cpp",
    ".h",
    ".hpp",
    ".cs",
    ".swift",
    ".sh",
    ".bash",
    ".zsh",
    ".sql",
    ".yaml",
    ".yml",
    ".toml",
    ".json",
}

TEST_PATH_RE = re.compile(
    r"(^|/)(tests?|__tests__|spec|specs)/"
    r"|_test\.(go|py|rb|rs|c|cc|cpp)$"
    r"|\.(test|spec)\.(js|jsx|ts|tsx|mjs|cjs|mts|cts)$"
    r"|(^|/)test_[^/]+\.py$",
    re.IGNORECASE,
)

TEST_DECL_RE = re.compile(
    r"^\s*(?:async\s+)?(?:def\s+test_\w+|func\s+Test\w+|(?:it|test)\s*\(|#\[test\])"
)

ASSERT_RE = re.compile(
    r"\b(?:assert|assert\w*|expect|should|must|t\.(?:Error|Errorf|Fatal|Fatalf|Fail|FailNow)"
    r"|require\.\w+|pytest\.raises|assert_eq!|assert_ne!|assert!)\b"
)

HUNK_RE = re.compile(r"^@@ -\d+(?:,\d+)? \+(\d+)(?:,\d+)? @@")


@dataclass
class Lead:
    category: str
    rule: str
    file: str
    line: int
    snippet: str
    reason: str
    change: str = "context"  # added | removed | context


# (category, rule, compiled_regex, scope: "prod"|"test"|"all", reason)
LINE_RULES: list[tuple[str, str, re.Pattern[str], str, str]] = [
    # S2: silent fallbacks & stubs
    ("S2", "empty-catch", re.compile(r"\bcatch\s*(?:\([^)]*\))?\s*\{\s*\}"), "all", "Empty catch block swallows errors"),
    ("S2", "bare-except-pass", re.compile(r"^\s*except(?:\s+[^:]+)?\s*:\s*(?:pass|\.\.\.)\s*(?:#.*)?$"), "all", "Exception handler swallows error with pass/..."),
    ("S2", "except-dummy-return", re.compile(r"\breturn\s+(?:None|\[\]|\{\}|True|False)\s*(?:#.*)?$"), "prod", "Fallback return (check surrounding except/catch)"),
    ("S2", "go-ignored-error", re.compile(r",\s*_\s*:?="), "prod", "Ignored secondary return value (verify not an error)"),
    ("S2", "unimplemented-stub", re.compile(r"\b(?:NotImplementedError|unimplemented!|todo!)\b"), "prod", "Unimplemented stub in production code"),
    ("S2", "todo-fixme", re.compile(r"(?://|#)\s*(?:TODO|FIXME|HACK|XXX)\b"), "prod", "Unfinished marker in production code"),
    # S3: disabled guards & suppressions
    ("S3", "ts-suppress", re.compile(r"@ts-(?:ignore|expect-error|nocheck)\b"), "all", "TypeScript error suppression"),
    ("S3", "eslint-disable", re.compile(r"eslint-disable(?:-next-line|-line)?\b"), "all", "ESLint rule suppression"),
    ("S3", "go-nolint", re.compile(r"//\s*nolint\b"), "all", "Go linter suppression"),
    ("S3", "py-suppress", re.compile(r"#\s*(?:noqa|type:\s*ignore|pragma:\s*no\s*cover)\b"), "all", "Python lint/type/coverage suppression"),
    ("S3", "rust-allow", re.compile(r"#!?\[\s*allow\("), "all", "Rust lint suppression"),
    ("S3", "tls-verify-off", re.compile(r"(?:InsecureSkipVerify\s*:\s*true|verify\s*=\s*False|rejectUnauthorized\s*:\s*false)"), "all", "TLS certificate verification disabled"),
    ("S3", "strict-off", re.compile(r'"strict"\s*:\s*false'), "all", "TypeScript strict mode disabled"),
    # S4: test theatre (test files only)
    ("S4", "skipped-test", re.compile(r"(?:\.(?:skip|only)\s*\(|\b(?:xit|xtest|xdescribe|t\.Skip|t\.Skipf|t\.SkipNow)\s*\(|@pytest\.mark\.skip|@unittest\.skip)"), "test", "Skipped or focused test"),
    ("S4", "tautology-assert", re.compile(r"(?:^\s*assert\s+True\b|expect\(\s*true\s*\)\.toBe\(\s*true\s*\)|expect\(\s*1\s*\)\.toBe\(\s*1\s*\))", re.IGNORECASE), "test", "Tautological assertion always passes"),
    # S5: silent capability/device/model downgrades
    ("S5", "cpu-fallback", re.compile(r"""(?:fallback|except|else|or\s+['"]cpu['"]|to\(['"]cpu['"]\)).*['"]cpu['"]|device\s*=\s*['"]cpu['"]""", re.IGNORECASE), "prod", "Possible silent CPU fallback"),
    ("S5", "model-downgrade", re.compile(r"(?:fallback_model|downgrade.*model|(?:gpt-3\.5|haiku|flash-lite|gpt-4o-mini))", re.IGNORECASE), "prod", "Possible silent model downgrade or weaker fallback"),
]


def is_test_file(path_str: str) -> bool:
    norm = path_str.replace("\\", "/")
    return bool(TEST_PATH_RE.search(norm))


def should_skip_path(path: Path, include_docs: bool) -> bool:
    if path.name in LOCK_FILES:
        return True
    ext = path.suffix.lower()
    if ext in DOC_EXTS:
        return not include_docs
    return ext not in CODE_EXTS


def is_binary(path: Path) -> bool:
    try:
        chunk = path.read_bytes()[:2048]
        return b"\x00" in chunk
    except OSError:
        return True


def check_line(
    file_path: str,
    line_no: int,
    line: str,
    prev_lines: list[str],
    change: str,
    leads: list[Lead],
) -> None:
    test_file = is_test_file(file_path)
    stripped = line.strip()
    if not stripped:
        return

    for cat, rule, pattern, scope, reason in LINE_RULES:
        if scope == "prod" and test_file:
            continue
        if scope == "test" and not test_file:
            continue
        if not pattern.search(line):
            continue
        # Require an enclosing except/catch nearby for generic dummy returns so normal returns don't spam
        if rule == "except-dummy-return":
            window = "\n".join(prev_lines[-4:])
            if not re.search(r"\b(?:except|catch)\b", window):
                continue
        leads.append(
            Lead(
                category=cat,
                rule=rule,
                file=file_path,
                line=line_no,
                snippet=stripped[:160],
                reason=reason,
                change=change,
            )
        )


def scan_paths(paths: list[str], include_docs: bool, max_leads: int) -> tuple[list[Lead], int]:
    leads: list[Lead] = []
    files_scanned = 0

    for raw in paths:
        target = Path(raw)
        if not target.exists():
            print(f"error: path not found: {raw}", file=sys.stderr)
            sys.exit(1)

        if target.is_file():
            candidates = [target]
        else:
            candidates = []
            for root, dirs, files in os.walk(target):
                dirs[:] = sorted(d for d in dirs if d not in SKIP_DIRS)
                for fn in sorted(files):
                    candidates.append(Path(root) / fn)

        for fp in candidates:
            if should_skip_path(fp, include_docs) or is_binary(fp):
                continue
            try:
                content = fp.read_text(encoding="utf-8", errors="replace")
            except OSError:
                continue

            files_scanned += 1
            rel = str(fp)
            lines = content.splitlines()
            prev: list[str] = []
            for idx, line in enumerate(lines, start=1):
                if len(leads) >= max_leads:
                    return leads, files_scanned
                check_line(rel, idx, line, prev, "context", leads)
                prev.append(line)

            # Multi-line empty catch / bare except check & assertionless test file check
            if is_test_file(rel) and len(leads) < max_leads:
                has_test_decl = any(TEST_DECL_RE.search(l) for l in lines)
                has_assert = any(
                    ASSERT_RE.search(l) and not l.lstrip().startswith(("//", "#"))
                    for l in lines
                )
                if has_test_decl and not has_assert:
                    leads.append(
                        Lead(
                            category="S4",
                            rule="assertionless-test-file",
                            file=rel,
                            line=1,
                            snippet="(whole test file)",
                            reason="Test file declares tests but contains no recognized assertions",
                            change="context",
                        )
                    )

            if len(leads) < max_leads:
                for idx in range(len(lines) - 1):
                    if re.search(r"\bcatch\s*(?:\([^)]*\))?\s*\{\s*$", lines[idx]) and re.match(
                        r"^\s*\}\s*$", lines[idx + 1]
                    ):
                        leads.append(
                            Lead(
                                category="S2",
                                rule="empty-catch-multiline",
                                file=rel,
                                line=idx + 1,
                                snippet=lines[idx].strip()[:160],
                                reason="Multi-line empty catch block swallows errors",
                                change="context",
                            )
                        )
                        if len(leads) >= max_leads:
                            break

    return leads, files_scanned


def run_git_diff(diff_mode: str, diff_ref: str | None) -> str:
    cmd = ["git", "diff", "--no-color", "--unified=3"]
    if diff_mode == "staged":
        cmd.append("--staged")
    elif diff_mode == "working":
        pass
    elif diff_ref:
        cmd.append(diff_ref)
    proc = subprocess.run(cmd, capture_output=True, text=True, shell=False, check=False)
    if proc.returncode != 0:
        print(f"error: git diff failed: {proc.stderr.strip()}", file=sys.stderr)
        sys.exit(2)
    return proc.stdout


def scan_diff(diff_text: str, include_docs: bool, max_leads: int) -> tuple[list[Lead], int]:
    leads: list[Lead] = []
    files_seen: set[str] = set()
    current_file: str | None = None
    new_line = 0
    prev_added: list[str] = []
    hunk_removed_asserts: list[tuple[int, str]] = []
    hunk_added_asserts = 0

    def flush_hunk() -> None:
        nonlocal hunk_removed_asserts, hunk_added_asserts
        if current_file and is_test_file(current_file) and hunk_removed_asserts and hunk_added_asserts == 0:
            for ln, txt in hunk_removed_asserts:
                if len(leads) >= max_leads:
                    break
                leads.append(
                    Lead(
                        category="S4",
                        rule="removed-assertion",
                        file=current_file,
                        line=ln,
                        snippet=txt.strip()[:160],
                        reason="Assertion removed in test hunk with no assertion added",
                        change="removed",
                    )
                )
        hunk_removed_asserts = []
        hunk_added_asserts = 0

    for raw_line in diff_text.splitlines():
        if raw_line.startswith("+++ "):
            flush_hunk()
            target = raw_line[4:].strip()
            if target == "/dev/null":
                current_file = None
            else:
                if target.startswith("b/"):
                    target = target[2:]
                p = Path(target)
                if should_skip_path(p, include_docs):
                    current_file = None
                else:
                    current_file = target
                    files_seen.add(target)
            prev_added = []
            continue

        if raw_line.startswith("@@ "):
            flush_hunk()
            m = HUNK_RE.match(raw_line)
            new_line = int(m.group(1)) if m else 0
            prev_added = []
            continue

        if current_file is None:
            continue

        if raw_line.startswith("+") and not raw_line.startswith("+++"):
            content = raw_line[1:]
            if len(leads) < max_leads:
                check_line(current_file, new_line, content, prev_added, "added", leads)
            if is_test_file(current_file) and ASSERT_RE.search(content) and not content.lstrip().startswith(("//", "#")):
                hunk_added_asserts += 1
            prev_added.append(content)
            new_line += 1
        elif raw_line.startswith("-") and not raw_line.startswith("---"):
            content = raw_line[1:]
            if is_test_file(current_file) and ASSERT_RE.search(content) and not content.lstrip().startswith(("//", "#")):
                hunk_removed_asserts.append((new_line, content))
        else:
            content = raw_line[1:] if raw_line.startswith(" ") else raw_line
            prev_added.append(content)
            new_line += 1

    flush_hunk()
    return leads, len(files_seen)


def render_table(leads: list[Lead], files_scanned: int, mode_label: str) -> str:
    header = (
        f"LEADS ONLY — read surrounding code and verify before reporting as findings.\n"
        f"Mode: {mode_label} | Files scanned: {files_scanned} | Leads: {len(leads)}"
    )
    if not leads:
        return header + "\n\nNo heuristic leads matched."
    rows = [header, ""]
    for lead in leads:
        rows.append(
            f"[{lead.category} · {lead.rule}] {lead.file}:{lead.line} ({lead.change}) — {lead.reason}\n"
            f"    {lead.snippet}"
        )
    return "\n".join(rows)


def main() -> int:
    parser = argparse.ArgumentParser(
        description="Zero-dependency lead scanner for sandbagging, suppressions, test theatre, and silent downgrades."
    )
    group = parser.add_mutually_exclusive_group(required=True)
    group.add_argument(
        "--diff",
        nargs="?",
        const="working",
        metavar="REF",
        help="Scan git diff (optional ref/range like origin/master...HEAD; default: working tree)",
    )
    group.add_argument("--staged", action="store_true", help="Scan staged git diff (--diff --staged)")
    group.add_argument("--working", action="store_true", help="Scan unstaged working tree diff")
    group.add_argument("--paths", nargs="+", metavar="PATH", help="Scan files or directories recursively")
    parser.add_argument("--format", choices=["table", "json"], default="table", help="Output format")
    parser.add_argument("--max-leads", type=int, default=100, help="Maximum leads to emit")
    parser.add_argument("--include-docs", action="store_true", help="Include Markdown/text docs")
    parser.add_argument(
        "--fail-on-leads",
        action="store_true",
        help="Exit with code 1 if any lead is found (default: exit 0 because output is leads)",
    )
    args = parser.parse_args()

    if args.paths:
        leads, count = scan_paths(args.paths, args.include_docs, args.max_leads)
        mode_label = f"paths ({len(args.paths)})"
    elif args.staged:
        leads, count = scan_diff(run_git_diff("staged", None), args.include_docs, args.max_leads)
        mode_label = "git diff --staged"
    elif args.working or args.diff == "working":
        leads, count = scan_diff(run_git_diff("working", None), args.include_docs, args.max_leads)
        mode_label = "git diff (working tree)"
    elif args.diff == "staged":
        leads, count = scan_diff(run_git_diff("staged", None), args.include_docs, args.max_leads)
        mode_label = "git diff --staged"
    else:
        leads, count = scan_diff(run_git_diff("ref", args.diff), args.include_docs, args.max_leads)
        mode_label = f"git diff {args.diff}"

    if args.format == "json":
        print(
            json.dumps(
                {
                    "disclaimer": "LEADS ONLY — read surrounding code and verify before reporting as findings.",
                    "mode": mode_label,
                    "files_scanned": count,
                    "lead_count": len(leads),
                    "leads": [asdict(l) for l in leads],
                },
                indent=2,
            )
        )
    else:
        print(render_table(leads, count, mode_label))

    return 1 if (args.fail_on_leads and leads) else 0


if __name__ == "__main__":
    raise SystemExit(main())
