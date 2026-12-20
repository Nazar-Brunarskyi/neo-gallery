#!/bin/sh
# Checks the shape of docs/: the feature catalog, every feature folder, the decision
# entries and their log, the specs, and the decision ids cited from the agent files.
# Fenced code blocks are skipped by every rule.
#
# Usage: sh scripts/check-docs.sh [root]
#   root  the folder to check; defaults to the repository root
set -eu

if [ "$#" -gt 0 ]; then
    ROOT=$(CDPATH='' cd -- "$1" && pwd)
else
    ROOT=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
fi
cd "$ROOT"

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
failures="$work/failures"
entries="$work/entries"   # one line per entry: id, tab, file
: >"$failures"
: >"$entries"

fail() {
    printf 'FAIL  %s\n' "$1" >>"$failures"
}

# Prints a Markdown file without its fenced code blocks, and without a carriage
# return or blanks at the end of a line.
unfence() { # file
    awk '{ sub(/[ \t\r]+$/, "") } /^```/ { fenced = !fenced; next } !fenced { print }' "$1"
}

# Moves the problems an awk program printed ("!message" lines) into the failure list
# and prints the other lines.
sift() { # file
    sed -n 's/^!/FAIL  /p' "$1" >>"$failures"
    grep -v '^!' "$1" || true
}

# --- features ---------------------------------------------------------------

features=0
for dir in docs/features/*/; do
    [ -d "$dir" ] || continue
    name=$(basename -- "$dir")
    features=$((features + 1))
    [ -f "docs/features/$name/feature.md" ] || fail "docs/features/$name: feature.md is missing"
    [ -f "docs/features/$name/decisions.md" ] || fail "docs/features/$name: decisions.md is missing"
done

if [ ! -f docs/features/README.md ]; then
    fail "docs/features/README.md is missing"
else
    unfence docs/features/README.md | grep -o '([^()/ ]*/feature\.md)' |
        sed -e 's/^(//' -e 's|/feature\.md)$||' >"$work/rows" || true
    for dir in docs/features/*/; do
        [ -d "$dir" ] || continue
        name=$(basename -- "$dir")
        grep -qxF -- "$name" "$work/rows" || fail "docs/features/README.md: no row for '$name'"
    done
    while IFS= read -r name; do
        [ -d "docs/features/$name" ] ||
            fail "docs/features/README.md: row '$name' points to no folder"
    done <"$work/rows"
fi

for file in docs/features/*/feature.md; do
    [ -f "$file" ] || continue
    unfence "$file" >"$work/body"
    status=$(sed -n 's/^Status: //p' "$work/body" | head -n 1)
    case "$status" in
        planned | "in progress" | live | removed) ;;
        *) fail "$file: Status must be one of planned, in progress, live, removed" ;;
    esac
    for heading in '## How it works' '## Rules and edge cases' '## Where it runs' '## Decisions'; do
        grep -qxF -- "$heading" "$work/body" || fail "$file: heading '$heading' is missing"
    done
done

# --- entries ----------------------------------------------------------------

list="$work/entry-files"
{
    for file in docs/features/*/decisions.md; do
        [ -f "$file" ] && printf '%s\n' "$file"
    done
    for file in docs/decisions/*.md; do
        [ -f "$file" ] || continue
        [ "$(basename -- "$file")" = README.md ] || printf '%s\n' "$file"
    done
} >"$list" || true

while IFS= read -r file; do
    unfence "$file" | awk -v file="$file" -v q="'" '
        BEGIN {
            nparts = split("**Before.**|**Decision.**|**Agreed.**|**Done.**|**Changed.**|**Outcome.**", parts, "|")
        }
        function finish(   i) {
            if (id == "") return
            if (!hasstatus) {
                print "!" file ": " id " lacks " q "Status:" q
            } else if (kind == "D") {
                if (index(status, "Status: decided, ") != 1 && index(status, "Status: superseded by ") != 1)
                    print "!" file ": " id ": a D- id must be " q "decided" q " or " q "superseded by" q
            } else if (index(status, "Status: proposed, ") != 1) {
                print "!" file ": " id ": a P- id must be " q "proposed" q
            }
            for (i = 1; i <= nparts; i++)
                if (!seen[i]) print "!" file ": " id " lacks " q parts[i] q
            print id "\t" file
            id = ""
        }
        index($0, "## ") == 1 {
            finish()
            if ($0 ~ /^## [DP]-[0-9][0-9]+: ./) {
                rest = substr($0, 4)
                id = substr(rest, 1, index(rest, ":") - 1)
                kind = substr(id, 1, 1)
                hasstatus = 0
                status = ""
                for (i = 1; i <= nparts; i++) seen[i] = 0
            } else {
                print "!" file ": heading " q $0 q " is not " q "## D-nn: title" q " or " q "## P-nn: title" q
            }
            next
        }
        id != "" {
            if (index($0, "Status: ") == 1 && !hasstatus) { hasstatus = 1; status = $0 }
            for (i = 1; i <= nparts; i++) if (index($0, parts[i]) == 1) seen[i] = 1
        }
        END { finish() }
    ' >"$work/out"
    sift "$work/out" >>"$entries"
done <"$list"

# An id appears once.
awk -F'\t' '
    seen[$1] != "" { print "!" $1 " has two entries: " seen[$1] " and " $2; next }
    { seen[$1] = $2 }
' "$entries" >"$work/out"
sift "$work/out" >/dev/null

# --- the log ----------------------------------------------------------------

if [ ! -f docs/decisions/README.md ]; then
    fail "docs/decisions/README.md is missing"
else
    unfence docs/decisions/README.md | awk -F'|' -v q="'" '
        function trim(s) { gsub(/^[ \t]+/, "", s); gsub(/[ \t]+$/, "", s); return s }
        function norm(p,   n, a, i, m, s, out) {
            n = split(p, a, "/")
            m = 0
            for (i = 1; i <= n; i++) {
                if (a[i] == "" || a[i] == ".") continue
                if (a[i] == "..") { if (m > 0) m--; continue }
                m++
                s[m] = a[i]
            }
            out = s[1]
            for (i = 2; i <= m; i++) out = out "/" s[i]
            return out
        }
        {
            cell = trim($2)
            if (cell !~ /^\[[DP]-[0-9][0-9]+\]\(.*\)$/) next
            id = substr(cell, 2, index(cell, "]") - 2)
            target = substr(cell, index(cell, "](") + 2)
            target = substr(target, 1, length(target) - 1)
            sub(/#.*/, "", target)
            date = trim($5)
            if (date !~ /^[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]$/) {
                print "!log row " id ": the fourth column is not a date YYYY-MM-DD"
            } else {
                if (prev != "" && date < prev) print "!log rows are not in date order at " id
                prev = date
            }
            print id "\t" norm("docs/decisions/" target)
        }
    ' >"$work/out"
    sift "$work/out" >"$work/log-rows"

    awk -F'\t' '
        FILENAME == ARGV[1] { efile[$1] = $2; order[++n] = $1; next }
        $1 in rtarget { print "!log has two rows for " $1; next }
        { rtarget[$1] = $2; rows[++m] = $1 }
        END {
            for (i = 1; i <= n; i++)
                if (!(order[i] in rtarget))
                    print "!" order[i] " (" efile[order[i]] ") has no row in docs/decisions/README.md"
            for (i = 1; i <= m; i++) {
                id = rows[i]
                if (!(id in efile)) print "!log row " id " has no entry"
                else if (efile[id] != rtarget[id])
                    print "!log row " id " points to " rtarget[id] " but the entry is in " efile[id]
            }
        }
    ' "$entries" "$work/log-rows" >"$work/out"
    sift "$work/out" >/dev/null
fi

# --- specs ------------------------------------------------------------------

specs=0
for file in docs/specs/*.md; do
    [ -f "$file" ] || continue
    [ "$(basename -- "$file")" = README.md ] && continue
    specs=$((specs + 1))
    unfence "$file" | grep -qE '^\| Status \| *(draft|approved|implemented|superseded)' ||
        fail "$file: no '| Status |' row with draft, approved, implemented or superseded"
done

# --- ids cited by the agent files -------------------------------------------

cut -f1 "$entries" >"$work/ids"
{
    [ -f AGENTS.md ] && printf '%s\n' AGENTS.md
    [ -d .agents ] && find .agents -type f -name '*.md' | sort
} >"$work/cite-files" || true

while IFS= read -r file; do
    unfence "$file" | grep -oE '(^|[^A-Za-z0-9])[DP]-[0-9][0-9]+' |
        sed 's/.*\([DP]-[0-9][0-9]*\)$/\1/' | sort -u >"$work/cited" || true
    while IFS= read -r id; do
        grep -qxF -- "$id" "$work/ids" || fail "$file: cites $id, which is not in the log"
    done <"$work/cited"
done <"$work/cite-files"

# --- result -----------------------------------------------------------------

if [ -s "$failures" ]; then
    cat "$failures" >&2
    echo "check-docs: $(wc -l <"$failures" | tr -d ' ') problem(s)" >&2
    exit 1
fi

echo "check-docs: ok ($features features, $(wc -l <"$entries" | tr -d ' ') entries, $specs specs)"
