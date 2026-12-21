#!/bin/sh
# Checks that every GitHub Actions workflow is started by hand and nothing else.
#
# The accepted form is exactly this: a line "on:" at column 0 with nothing after
# it, and under it, among the lines indented by exactly two spaces up to the next
# line at column 0, only "workflow_dispatch:". Blank and comment lines are
# skipped; deeper lines (the inputs) are not read. Any other form fails, also one
# the check does not know.
#
# The same check pins every third-party action: on a "uses:" line the text after
# "@" must be 40 hexadecimal characters. A local action (./path) is exempt.
#
# Usage: sh scripts/check-workflows.sh [root]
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
problems="$work/problems"
: >"$problems"

count=0
for file in .github/workflows/*.yml .github/workflows/*.yaml; do
    [ -f "$file" ] || continue
    count=$((count + 1))
    awk -v file="$file" '
        { sub(/\r$/, "") }
        function report(msg) { printf "%s:%d: %s\n", file, NR, msg }
        /^on:[ \t]*(#.*)?$/ { found = 1; inblock = 1; next }
        /^on:/ {
            found = 1; inblock = 0
            report("\"on:\" must be a block with only workflow_dispatch: under it")
            next
        }
        /^[ \t]*(#.*)?$/ { next }
        /^[^ \t#]/ { inblock = 0 }
        inblock && /^  [^ \t#]/ {
            key = $0
            sub(/^  /, "", key)
            if (key ~ /^workflow_dispatch:[ \t]*(#.*)?$/) wd = 1
            else {
                sub(/:.*$/, "", key)
                report("trigger \"" key "\" is not allowed; only workflow_dispatch")
            }
            next
        }
        inblock && /^(   |  \t)/ { next }
        inblock && /^[ \t]/ { report("under \"on:\" use exactly two spaces of indent"); next }
        /^[ \t]*-?[ \t]*uses:/ {
            ref = $0
            sub(/^[ \t]*-?[ \t]*uses:[ \t]*/, "", ref)
            sub(/[ \t]+#.*$/, "", ref)
            sub(/[ \t]+$/, "", ref)
            gsub(/["\047]/, "", ref)
            if (ref ~ /^\.\//) next
            n = split(ref, parts, "@")
            sha = parts[n]
            if (n < 2 || length(sha) != 40 || sha !~ /^[0-9a-fA-F]+$/) {
                report("action \"" ref "\" is not pinned to a 40-character commit SHA")
            }
        }
        END {
            if (found && !wd) printf "%s: \"on:\" has no workflow_dispatch: indented by exactly two spaces\n", file
            if (!found) printf "%s: no '\''on:'\'' block in the accepted form (on: alone on its line, workflow_dispatch: under it)\n", file
        }
    ' "$file" >>"$problems"
done

if [ -s "$problems" ]; then
    cat "$problems" >&2
    exit 1
fi
printf 'check-workflows: ok (%s workflows)\n' "$count"
