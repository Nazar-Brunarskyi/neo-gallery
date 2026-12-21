#!/bin/sh
# Checks that the agent files are consistent: frontmatter, the tables in AGENTS.md,
# the tool links, and every relative link in the Markdown files.
#
# Usage: sh scripts/check-agents.sh
set -eu

ROOT=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
cd "$ROOT"

failures=$(mktemp)
trap 'rm -f "$failures"' EXIT

fail() {
    printf 'FAIL  %s\n' "$1" >>"$failures"
}

# Prints the value of a one-line frontmatter key, or nothing.
frontmatter() { # file key
    awk -v key="$2" '
        NR == 1 && $0 != "---" { exit }
        NR > 1 && $0 == "---" { exit }
        index($0, key ": ") == 1 { print substr($0, length(key) + 3); exit }
    ' "$1"
}

# Succeeds if the frontmatter has the key, whatever its value.
has_frontmatter_key() { # file key
    awk -v key="$2" '
        NR == 1 && $0 != "---" { exit }
        NR > 1 && $0 == "---" { exit }
        NR > 1 && index($0, key ":") == 1 { found = 1 }
        END { exit found ? 0 : 1 }
    ' "$1"
}

# Reports every relative link in a Markdown file that leads nowhere.
check_links() { # file
    dir=$(dirname -- "$1")
    grep -o '\]([^)]*)' "$1" | sed -e 's/^](//' -e 's/)$//' | while IFS= read -r target; do
        case "$target" in
            http://* | https://* | mailto:* | '#'* | '') continue ;;
        esac
        path=${target%%#*}
        [ -e "$dir/$path" ] || fail "$1: broken link to $target"
    done
}

# --- entry points -----------------------------------------------------------

[ -f AGENTS.md ] || fail "AGENTS.md is missing"
[ -f .agents/ARCHITECTURE.md ] || fail ".agents/ARCHITECTURE.md is missing"
[ -f .agents/README.md ] || fail ".agents/README.md is missing"
grep -qx '@AGENTS.md' CLAUDE.md 2>/dev/null ||
    fail "CLAUDE.md must import AGENTS.md with the line '@AGENTS.md'"

# --- tool links -------------------------------------------------------------

for name in rules skills agents; do
    link=".claude/$name"
    target=".agents/$name"
    if [ ! -d "$link" ]; then
        fail "$link must be a symbolic link to ../$target (on Windows see .agents/README.md)"
    elif [ "$(CDPATH='' cd -- "$link" && pwd -P)" != "$(CDPATH='' cd -- "$target" && pwd -P)" ]; then
        fail "$link does not point to $target"
    fi
done

# --- rules ------------------------------------------------------------------

rules=0
for file in .agents/rules/*.md; do
    [ -f "$file" ] || continue
    rules=$((rules + 1))
    has_frontmatter_key "$file" paths || fail "$file: needs 'paths:' frontmatter"
    grep -qE '\[check: |\[review\]' "$file" || fail "$file: no rule is tagged [check: ...] or [review]"
    grep -qF "($file)" AGENTS.md || fail "$file is not listed in AGENTS.md"
done
[ "$rules" -gt 0 ] || fail ".agents/rules has no rule files"

# --- skills -----------------------------------------------------------------

skills=0
for dir in .agents/skills/*/; do
    [ -d "$dir" ] || continue
    name=$(basename -- "$dir")
    file=".agents/skills/$name/SKILL.md"
    skills=$((skills + 1))
    if [ ! -f "$file" ]; then
        fail "$file is missing"
        continue
    fi
    [ "$(frontmatter "$file" name)" = "$name" ] || fail "$file: frontmatter 'name' must be '$name'"
    case "$(frontmatter "$file" description)" in
        "Use when"*) ;;
        *) fail "$file: frontmatter 'description' must start with 'Use when'" ;;
    esac
    grep -qF "($file)" AGENTS.md || fail "skill '$name' is not listed in AGENTS.md"
done
[ "$skills" -gt 0 ] || fail ".agents/skills has no skills"

# --- roles ------------------------------------------------------------------

roles=0
for file in .agents/agents/*.md; do
    [ -f "$file" ] || continue
    name=$(basename -- "$file" .md)
    roles=$((roles + 1))
    [ "$(frontmatter "$file" name)" = "$name" ] || fail "$file: frontmatter 'name' must be '$name'"
    [ -n "$(frontmatter "$file" description)" ] || fail "$file: frontmatter 'description' is missing"
    grep -qF "($file)" AGENTS.md || fail "role '$name' is not listed in AGENTS.md"
done
[ "$roles" -gt 0 ] || fail ".agents/agents has no roles"

# --- links in every Markdown file -------------------------------------------

find . \( -name .git -o -name target -o -name node_modules -o -name cdk.out -o -name build -o -name .superpowers -o -name graphify-out -o -name github-runner \) -prune \
    -o -type f -name '*.md' -print | while IFS= read -r file; do
    check_links "$file"
done

# --- result -----------------------------------------------------------------

if [ -s "$failures" ]; then
    cat "$failures" >&2
    echo "check-agents: $(wc -l <"$failures" | tr -d ' ') problem(s)" >&2
    exit 1
fi

echo "check-agents: ok ($rules rules, $skills skills, $roles roles)"
