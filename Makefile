PLUGIN_NAME      := praxis
PLUGIN_JSON      := .claude-plugin/plugin.json
MARKETPLACE_JSON := .claude-plugin/marketplace.json
REMOTE           ?= origin
BRANCH           ?= master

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
import glob, json, os, re, sys

plugin_json = os.environ["PLUGIN_JSON"]
marketplace_json = os.environ["MARKETPLACE_JSON"]
plugin_name = os.environ["PLUGIN_NAME"]
fail = 0

print("Validating plugin manifests...")
for path, required in [
    (plugin_json, ["name", "description", "version"]),
    (marketplace_json, ["name", "description", "plugins"]),
]:
    if not os.path.isfile(path):
        print(f"  FAIL: {path} not found")
        fail = 1
        continue
    try:
        data = json.load(open(path, encoding="utf-8"))
    except Exception as e:
        print(f"  FAIL: {path} invalid JSON: {e}")
        fail = 1
        continue
    missing = [k for k in required if not data.get(k)]
    if missing:
        print(f"  FAIL: {path} missing fields: {missing}")
        fail = 1
    else:
        print(f"  {path} OK")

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
        m = re.match(r"^([A-Za-z0-9_-]+):(.*)$$", line)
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

all_skills = {os.path.basename(d.rstrip("/")) for d in glob.glob("skills/*/")}
print("\nValidating skills...")
for d in sorted(glob.glob("skills/*/")):
    name = os.path.basename(d.rstrip("/"))
    sf = os.path.join(d, "SKILL.md")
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
    if "origin" in fm:
        print(f"  FAIL: {name} — disallowed origin field")
        item_fail = 1
    if item_fail:
        fail = 1
    else:
        print(f"  {name} OK")

print("\nValidating agents...")
for af in sorted(glob.glob("agents/*.md")):
    name = os.path.splitext(os.path.basename(af))[0]
    fm, err = parse_frontmatter(af)
    item_fail = 0
    if err:
        print(f"  FAIL: {name} — {err}")
        fail = 1
        continue
    if not fm.get("name"):
        print(f"  FAIL: {name} — missing/empty name")
        item_fail = 1
    elif fm["name"] != name:
        print(f"  FAIL: {name} — name {fm['name']!r} != file {name!r}")
        item_fail = 1
    if not fm.get("description"):
        print(f"  FAIL: {name} — missing/empty description")
        item_fail = 1
    if "skills" in fm:
        sk = fm["skills"]
        if isinstance(sk, str):
            sk_list = [x.strip() for x in sk.split(",") if x.strip()]
        elif isinstance(sk, list):
            sk_list = sk
        else:
            sk_list = []
        for s in sk_list:
            bare = s.split(":", 1)[1] if s.startswith(f"{plugin_name}:") else s
            if bare not in all_skills:
                print(f"  FAIL: {name} — references missing skill {s!r}")
                item_fail = 1
    if item_fail:
        fail = 1
    else:
        print(f"  {name} OK")

print("")
if fail:
    print("Validation FAILED")
    sys.exit(1)
print("Frontmatter and manifest checks passed")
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
        m = re.match(r"^([A-Za-z0-9_-]+):(.*)$$", lines[i])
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

print("Agents:")
print("-------")
for f in sorted(glob.glob("agents/*.md")):
    name = os.path.splitext(os.path.basename(f))[0]
    desc = fm_of(f).get("description", "")
    print(f"  \033[36m{name:<16}\033[0m {desc}")

print("\nSkills:")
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

define BUMP_PY
import json, os, re, sys
path = os.environ["PLUGIN_JSON"]
data = json.load(open(path, encoding="utf-8"))
cur = data["version"]
override = os.environ.get("VERSION", "").strip()
if override:
    if not re.match(r"^[0-9]+\.[0-9]+\.[0-9]+([+-][A-Za-z0-9.-]+)?$$", override):
        print(f"FAIL: invalid VERSION {override!r}", file=sys.stderr)
        sys.exit(1)
    new_v = override
else:
    m = re.match(r"^([0-9]+)\.([0-9]+)\.([0-9]+)$$", cur)
    if not m:
        print(f"FAIL: current version {cur!r} is not plain MAJOR.MINOR.PATCH; pass VERSION=x.y.z", file=sys.stderr)
        sys.exit(1)
    new_v = f"{m.group(1)}.{m.group(2)}.{int(m.group(3)) + 1}"
data["version"] = new_v
with open(path, "w", encoding="utf-8") as f:
    json.dump(data, f, indent=2)
    f.write("\n")
print(new_v)
endef
export BUMP_PY

# ──────────────────────────────────────────────
# Validate
# ──────────────────────────────────────────────

validate: ## Validate plugin manifests, skill/agent frontmatter, and claude plugin validate
	@PLUGIN_JSON="$(PLUGIN_JSON)" MARKETPLACE_JSON="$(MARKETPLACE_JSON)" PLUGIN_NAME="$(PLUGIN_NAME)" python3 -c "$$VALIDATE_PY"
	@if command -v claude >/dev/null 2>&1; then \
		echo ""; \
		echo "Running claude plugin validate..."; \
		claude plugin validate .; \
	fi

# ──────────────────────────────────────────────
# Install / Uninstall (local dev)
# ──────────────────────────────────────────────

install: validate ## Show the supported local dev command (no manual cache symlinks)
	@echo ""
	@echo "Claude Code does not load plugins from manual ~/.claude/plugins/cache symlinks."
	@echo "To run this checkout locally:"
	@echo "  claude --plugin-dir \"$(CURDIR)\""

uninstall: ## Show how to stop using a local plugin checkout
	@echo "Remove any --plugin-dir flag from your launch command, or run:"
	@echo "  claude plugin uninstall $(PLUGIN_NAME)@0x4139"

# ──────────────────────────────────────────────
# Publish
# ──────────────────────────────────────────────

publish: ## Bump version, commit plugin.json only, tag, and push
	@CUR_BRANCH=$$(git rev-parse --abbrev-ref HEAD); \
	if [ "$$CUR_BRANCH" != "$(BRANCH)" ]; then \
		echo "FAIL: must be on branch '$(BRANCH)' (currently on '$$CUR_BRANCH')"; exit 1; \
	fi
	@if [ -n "$$(git status --porcelain -- ':!$(PLUGIN_JSON)')" ]; then \
		echo "FAIL: working tree has uncommitted or staged changes outside $(PLUGIN_JSON)"; \
		git status --short; exit 1; \
	fi
	@NEW_VER=$$(PLUGIN_JSON="$(PLUGIN_JSON)" python3 -c "$$BUMP_PY"); \
	echo "Publishing v$$NEW_VER..."; \
	git commit --only -m "chore(release): v$$NEW_VER" -- "$(PLUGIN_JSON)"; \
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

list: ## Show all agents and skills with descriptions
	@python3 -c "$$LIST_PY"

version: ## Show current version
	@python3 -c 'import json; print(json.load(open("$(PLUGIN_JSON)"))["version"])'
