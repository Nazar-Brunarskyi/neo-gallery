#!/bin/sh
# Checks that every GitHub Actions workflow is started by hand and nothing else,
# and that every third-party action is pinned. A form the check does not know
# fails; it never passes.
#
# In every file checked, a line fails when it still holds a carriage return after
# the one of a CRLF line end, or U+0085, U+2028 or U+2029: YAML breaks a line at
# each of them and awk does not. A byte-order mark is allowed only at the very
# start of a file. The awk runs with LC_ALL=C, so these are matched as bytes.
#
# Workflows are every .yml and .yaml file in .github/workflows, also one whose
# name starts with a dot; other files there are ignored. In a workflow:
#   - a line at column 0 is a plain, unquoted key with no space before its colon,
#     one of name, run-name, on, permissions, env, defaults, concurrency, jobs,
#     and each key appears at most once. A line "---" is allowed only before the
#     first key: a second YAML document fails. No line is indented before it.
#   - "on:" stands alone on its line, and under it, among the lines indented by
#     exactly two spaces up to the next line at column 0, only "workflow_dispatch:"
#     with nothing after its colon. Blank and comment lines are skipped; deeper
#     lines (the inputs) are not read for triggers.
#
# The pinning rule applies to the workflows and to every action.yml and
# action.yaml under .github/actions, on every line but a comment line:
#   - "uses" as a key is written "uses: <ref>", alone or after "- ". Any other
#     form of it fails: flow style ({ uses: ... }), a quoted key, a space before
#     the colon, another case. A line of a run script that contains "uses:"
#     fails too; reword it.
#   - <ref>, after removing a trailing " # comment" and surrounding quotes,
#     matches owner/repo[/path]@<40 lowercase hexadecimal characters>, with no
#     other "@" and no "#". A local action is exempt only under
#     ./.github/actions/, where this check reads it; any other local path, or
#     one with "..", fails.
#   - the value is complete on the line of uses: a quote it opens is closed
#     there, and the next line that is not blank or a comment is not indented
#     deeper than the key "uses" (nor led by a tab), as it would go on with
#     the value.
#   - an explicit key ("? "), an alias as a key ("*name :") and a double-quoted
#     key with an escape fail, because they can spell "uses" in another way.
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

# Checks one file: <kind> <file>, where kind is "workflow" or "action".
check_file() {
    LC_ALL=C awk -v kind="$1" -v file="$2" '
        BEGIN {
            split("name run-name on permissions env defaults concurrency jobs", k, " ")
            for (i in k) allowed[k[i]] = 1
            usesind = -1
        }
        function report(msg) { printf "%s:%d: %s\n", file, NR, msg }

        # awk ends a line only at LF; YAML also at a lone CR, U+0085, U+2028 and U+2029.
        # After the CR of a CRLF line end, a line that holds one of them fails here.
        {
            sub(/\r$/, "")
            if (index($0, "\r") || index($0, "\302\205") || index($0, "\342\200\250") || index($0, "\342\200\251")) {
                report("a carriage return or a Unicode line break inside a line is not allowed")
                next
            }
            # libyaml reads a byte-order mark at the start of a line as part of the indent.
            bom = "\357\273\277"
            rest = $0
            if (NR == 1 && index(rest, bom) == 1) rest = substr(rest, 4)
            if (index(rest, bom)) {
                report("a byte-order mark is allowed only at the very start of the file")
                next
            }
        }

        # A line after a uses: line, indented deeper than its key, would go on with its value.
        usesind >= 0 && !/^[ \t]*$/ && !/^[ \t]*#/ {
            match($0, /^[ \t]*/)
            if (RLENGTH > usesind || substr($0, 1, RLENGTH) ~ /\t/)
                report("the value of uses: goes on to this line; write it on the line of uses:")
            usesind = -1
        }

        # The pinning rule: every line but a comment line.
        !/^[ \t]*#/ {
            lc = tolower($0)
            if ($0 ~ /^[ \t]*(- +)?uses:([ \t]|$)/) {
                match($0, /^[ \t]*(- +)?/)
                usesind = RLENGTH
                ref = $0
                sub(/^[ \t]*(- +)?uses:[ \t]*/, "", ref)
                sub(/[ \t]+#.*$/, "", ref)
                sub(/[ \t]+$/, "", ref)
                q = substr(ref, 1, 1)
                if (q == "\"" || q == "\047") {
                    if (length(ref) < 2 || substr(ref, length(ref), 1) != q) {
                        report("the value of uses: opens a quote it does not close on this line")
                        next
                    }
                    ref = substr(ref, 2, length(ref) - 2)
                }
                if (ref ~ /^\.\//) {
                    if (ref !~ /^\.\/\.github\/actions\/[^\/]/ || ref ~ /(^|\/)\.\.(\/|$)/)
                        report("local action \"" ref "\" is not under ./.github/actions/, where local actions live and this check reads them")
                } else {
                    sha = substr(ref, index(ref, "@") + 1)
                    if (ref !~ /^[^@#]+@[0-9a-f]+$/ || length(sha) != 40)
                        report("action \"" ref "\" is not pinned to a 40-character commit SHA")
                }
            } else if (lc ~ /(^|[^a-z0-9_.-])uses["\047]?[ \t]*:/) {
                report("write \"uses: <ref>\" as a plain key, alone or after \"- \"; this form is not allowed")
            }
            if ($0 ~ /^[ \t]*(- +)?\?([ \t]|$)/ || $0 ~ /[{,[][ \t]*\?([ \t]|$)/)
                report("an explicit key (\"? \") is not allowed")
            if ($0 ~ /^[ \t]*(- +)?\*[^ \t]*[ \t]*:/ || $0 ~ /[{,][ \t]*\*[^ \t]*[ \t]*:/)
                report("an alias as a key is not allowed")
            if ($0 ~ /"[^"]*\\[^"]*"[ \t]*:/)
                report("a double-quoted key with an escape is not allowed")
        }

        kind != "workflow" { next }

        # The trigger rule, for workflows only.
        /^[ \t]*(#.*)?$/ { next }
        /^[^ \t]/ {
            inblock = 0
            if ($0 ~ /^---[ \t]*(#.*)?$/) {
                if (content) report("a second YAML document (---) is not allowed")
                next
            }
            content = 1
            if ($0 !~ /^[A-Za-z_][A-Za-z0-9_-]*:([ \t]|$)/) {
                report("a line at column 0 must be a plain key such as \"jobs:\"; this form is not allowed")
                next
            }
            key = $0
            sub(/:.*$/, "", key)
            if (!(key in allowed)) {
                report("top-level key \"" key "\" is not one this check knows")
                next
            }
            if (key in seen) {
                report("top-level key \"" key "\" appears more than once")
                next
            }
            seen[key] = 1
            if (key == "on") {
                found = 1
                if ($0 ~ /^on:[ \t]*(#.*)?$/) inblock = 1
                else report("\"on:\" must be a block with only workflow_dispatch: under it")
            }
            next
        }
        !content {
            report("an indented line before the first top-level key is not allowed")
            next
        }
        inblock && /^  [^ \t#]/ {
            key = substr($0, 3)
            if (key ~ /^workflow_dispatch:[ \t]*(#.*)?$/) wd = 1
            else if (key ~ /^workflow_dispatch[ \t]*:/) report("write workflow_dispatch: alone on its line")
            else {
                sub(/:.*$/, "", key)
                report("trigger \"" key "\" is not allowed; only workflow_dispatch")
            }
            next
        }
        inblock && /^(   |  \t)/ { next }
        inblock { report("under \"on:\" use exactly two spaces of indent") }

        END {
            if (kind != "workflow") exit
            if (found && !wd) printf "%s: \"on:\" has no workflow_dispatch: indented by exactly two spaces\n", file
            if (!found) printf "%s: no '\''on:'\'' block in the accepted form (on: alone on its line, workflow_dispatch: under it)\n", file
        }
    ' "$2" >>"$problems"
}

count=0
for file in .github/workflows/* .github/workflows/.*; do
    case "$file" in
        *.yml | *.yaml) ;;
        *) continue ;;
    esac
    [ -f "$file" ] || continue
    count=$((count + 1))
    check_file workflow "$file"
done

if [ -d .github/actions ]; then
    find .github/actions -type f \( -name action.yml -o -name action.yaml \) >"$work/actions"
    while IFS= read -r file; do
        check_file action "$file"
    done <"$work/actions"
fi

if [ -s "$problems" ]; then
    cat "$problems" >&2
    exit 1
fi
printf 'check-workflows: ok (%s workflows)\n' "$count"
