REMOTE ?= origin
BRANCH ?= master

.PHONY: init validate install uninstall publish release list version help

# ──────────────────────────────────────────────
# Help
# ──────────────────────────────────────────────

help: ## Show this help
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | \
		awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[36m%-14s\033[0m %s\n", $$1, $$2}'

# ──────────────────────────────────────────────
# Setup
# ──────────────────────────────────────────────

init: ## First-time setup — git remote, initial commit
	@if ! git remote get-url $(REMOTE) >/dev/null 2>&1; then \
		git remote add $(REMOTE) git@github.com:0x4139/praxis.git; \
		echo "Remote $(REMOTE) added"; \
	else \
		echo "Remote $(REMOTE) already set"; \
	fi
	@if [ -z "$$(git log --oneline -1 2>/dev/null)" ]; then \
		git add -A && git commit -m "chore: initial commit"; \
		echo "Initial commit created"; \
	fi

# ──────────────────────────────────────────────
# Embedded Python helpers (passed via env to python3 -c)
# ──────────────────────────────────────────────

define VALIDATE_PY
import glob, os, re, sys

fail = 0
total_desc = 0

def parse_frontmatter(path):
    text = open(path, encoding="utf-8").read()
    lines = text.splitlines()
    if not lines or lines[0] != "---":
        return None, "missing opening ---"
    end = None
    for idx in range(1, len(lines)):
        if lines[idx] == "---":
            end = idx
            break
    if end is None:
        return None, "missing closing ---"
    fm = {}
    i = 1
    while i < end:
        line = lines[i]
        if not line.strip() or line.lstrip().startswith("#"):
            i += 1
            continue
        m = re.match(r"^([A-Za-z0-9_-]+):(.*)", line)
        if not m:
            return None, f"unrecognized frontmatter line: {line!r}"
        k, v = m.group(1), m.group(2).strip()
        if v in (">", ">-", "|", "|-"):
            buf = []
            i += 1
            while i < end and (lines[i].startswith(" ") or lines[i].startswith("\t") or not lines[i].strip()):
                buf.append(lines[i].strip())
                i += 1
            fm[k] = " ".join(x for x in buf if x)
            continue
        if v == "":
            lst = []
            i += 1
            while i < end and re.match(r"^\s*-\s+", lines[i]):
                lst.append(re.sub(r"^\s*-\s+", "", lines[i]).strip().strip("\"'"))
                i += 1
            fm[k] = lst if lst else ""
            continue
        if v.startswith("[") and v.endswith("]"):
            inner = v[1:-1].strip()
            fm[k] = [x.strip().strip("\"'") for x in inner.split(",") if x.strip()] if inner else []
            i += 1
            continue
        fm[k] = v.strip("\"'")
        i += 1
    return fm, None

print("Validating skills...")
skill_dirs = sorted(glob.glob("skills/*/"))
skill_paths = set()
for d in skill_dirs:
    name = os.path.basename(d.rstrip("/"))
    sf = os.path.join(d, "SKILL.md")
    skill_paths.add(os.path.normpath(sf))
    if not os.path.isfile(sf):
        print(f"  FAIL: {name} — missing SKILL.md")
        fail = 1
        continue
    fm, err = parse_frontmatter(sf)
    item_fail = 0
    if err:
        print(f"  FAIL: {name} — {err}")
        fail = 1
        continue
    if not fm.get("name"):
        print(f"  FAIL: {name} — missing/empty name")
        item_fail = 1
    elif fm["name"] != name:
        print(f"  FAIL: {name} — name {fm['name']!r} != dir {name!r}")
        item_fail = 1
    if not fm.get("description"):
        print(f"  FAIL: {name} — missing/empty description")
        item_fail = 1
    else:
        total_desc += len(fm["description"])
    if "origin" in fm:
        print(f"  FAIL: {name} — disallowed origin field")
        item_fail = 1
    if item_fail:
        fail = 1
    else:
        print(f"  {name} OK")

print(f"\nDescription budget: {total_desc} chars across {len(skill_dirs)} skills (limit < 7500)")
if total_desc >= 7500:
    print(f"  FAIL: total description length {total_desc} >= 7500")
    fail = 1

print("\nValidating README links...")
readme = open("README.md", encoding="utf-8").read()
linked = set()
broken = []
for m in re.finditer(r"\[[^\]]+\]\(([^)]+)\)", readme):
    target = m.group(1).split("#")[0]
    if target.startswith(("http://", "https://", "mailto:")) or not target:
        continue
    norm = os.path.normpath(target)
    linked.add(norm)
    if not os.path.exists(norm):
        broken.append(target)
if broken:
    print(f"  FAIL: broken links in README.md: {broken}")
    fail = 1
missing = sorted(skill_paths - linked)
if missing:
    print(f"  FAIL: skills missing from README.md: {missing}")
    fail = 1
if not broken and not missing:
    print(f"  README.md OK ({len(skill_paths)}/{len(skill_paths)} skills linked)")

print("")
if fail:
    print("Validation FAILED")
    sys.exit(1)
print("All checks passed")
endef
export VALIDATE_PY

define LIST_PY
import glob, os, re

def fm_of(p):
    lines = open(p, encoding="utf-8").read().splitlines()
    if not lines or lines[0] != "---":
        return {}
    end = next((i for i in range(1, len(lines)) if lines[i] == "---"), None)
    if end is None:
        return {}
    fm = {}
    i = 1
    while i < end:
        m = re.match(r"^([A-Za-z0-9_-]+):(.*)", lines[i])
        if not m:
            i += 1
            continue
        k, v = m.group(1), m.group(2).strip()
        if v in (">", ">-", "|", "|-"):
            buf = []
            i += 1
            while i < end and (lines[i].startswith(" ") or lines[i].startswith("\t") or not lines[i].strip()):
                buf.append(lines[i].strip())
                i += 1
            fm[k] = " ".join(x for x in buf if x)
            continue
        fm[k] = v.strip("\"'")
        i += 1
    return fm

print("Skills:")
print("-------")
for d in sorted(glob.glob("skills/*/")):
    name = os.path.basename(d.rstrip("/"))
    sf = os.path.join(d, "SKILL.md")
    fm = fm_of(sf) if os.path.isfile(sf) else {}
    tag = "[ref]" if str(fm.get("user-invocable", "")).lower() == "false" else "[cmd]"
    desc = fm.get("description", "")
    print(f"  \033[36m{name:<24}\033[0m {tag:<5} {desc}")
endef
export LIST_PY

# ──────────────────────────────────────────────
# Validate
# ──────────────────────────────────────────────

validate: ## Validate skill frontmatter, scripts, and README links
	@python3 -c "$$VALIDATE_PY"
	@echo ""
	@echo "Checking scripts..."
	@for f in $$(find skills -name '*.sh' | sort); do \
		bash -n "$$f" || exit 1; \
		echo "  $$f OK"; \
	done
	@for f in $$(find skills -name '*.py' | sort); do \
		PYTHONDONTWRITEBYTECODE=1 python3 -m py_compile "$$f" || exit 1; \
		echo "  $$f OK"; \
	done

# ──────────────────────────────────────────────
# Install / Uninstall
# ──────────────────────────────────────────────

install: validate ## Show install commands for coding agents
	@echo ""
	@echo "Install from GitHub:"
	@echo "  npx skills add 0x4139/praxis"
	@echo ""
	@echo "Install from this local checkout:"
	@echo "  npx skills add \"$(CURDIR)\" --skill '*' -a codex -a cursor -a opencode -a gemini-cli"

uninstall: ## Show how to remove installed skills
	@echo "To remove skills installed via npx skills:"
	@echo "  npx skills remove --skill '*'"

# ──────────────────────────────────────────────
# Publish
# ──────────────────────────────────────────────

publish: ## Tag next semver version and push to origin
	@CUR_BRANCH=$$(git rev-parse --abbrev-ref HEAD); \
	if [ "$$CUR_BRANCH" != "$(BRANCH)" ]; then \
		echo "FAIL: must be on branch '$(BRANCH)' (currently on '$$CUR_BRANCH')"; exit 1; \
	fi
	@if [ -n "$$(git status --porcelain)" ]; then \
		echo "FAIL: working tree is dirty"; \
		git status --short; exit 1; \
	fi
	@CUR_TAG=$$(git describe --tags --abbrev=0 2>/dev/null || echo v0.0.0); \
	if [ -n "$(VERSION)" ]; then \
		NEW_VER=$$(echo "$(VERSION)" | sed 's/^v//'); \
	else \
		NEW_VER=$$(echo "$$CUR_TAG" | sed 's/^v//' | awk -F. '{printf "%d.%d.%d", $$1, $$2, $$3+1}'); \
	fi; \
	if ! echo "$$NEW_VER" | grep -qE '^[0-9]+\.[0-9]+\.[0-9]+([+-][A-Za-z0-9.-]+)?$$'; then \
		echo "FAIL: invalid version '$$NEW_VER'"; exit 1; \
	fi; \
	echo "Current tag: $$CUR_TAG -> Publishing v$$NEW_VER..."; \
	git tag -a "v$$NEW_VER" -m "chore(release): v$$NEW_VER"; \
	git push "$(REMOTE)" "$(BRANCH)"; \
	git push "$(REMOTE)" "v$$NEW_VER"; \
	echo ""; \
	echo "Published v$$NEW_VER to $(REMOTE)"

release: ## Validate then publish sequentially (safe under make -j)
	@$(MAKE) validate && $(MAKE) publish

# ──────────────────────────────────────────────
# Info
# ──────────────────────────────────────────────

list: ## Show all skills with descriptions
	@python3 -c "$$LIST_PY"

version: ## Show latest release tag
	@git describe --tags --abbrev=0 2>/dev/null || echo v0.0.0
