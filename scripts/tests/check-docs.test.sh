#!/bin/sh
# Tests for scripts/check-docs.sh. Run from the repository root.
#
# Usage: sh scripts/tests/check-docs.test.sh
set -eu

. scripts/tests/lib.sh

CHECK="scripts/check-docs.sh"

# Prints one decision entry: id, then the text after "Status: ".
entry() { # id status
    printf '## %s: A title\n' "$1"
    printf 'Status: %s\n' "$2"
    printf '**Before.** Nothing.\n'
    printf '**Decision.** Something.\n'
    printf '**Agreed.** Yes.\n'
    printf '**Done.** Yes.\n'
    printf '**Changed.** Nothing.\n'
    printf '**Outcome.** Better.\n'
}

feature_md() { # file status
    {
        printf '# Viewing\n\nStatus: %s\n\n' "$2"
        printf '## How it works\n\nText.\n\n'
        printf '## Rules and edge cases\n\nText.\n\n'
        printf '## Where it runs\n\nText.\n\n'
        printf '## Decisions\n\nSee decisions.md.\n'
    } >"$1"
}

# The log of decisions: D-16 points to <d16 target> and carries <d16 date>.
decisions_readme() { # root d16-target d16-date
    {
        printf '# Decisions\n\n'
        printf '| Id | Title | Area | Date |\n|---|---|---|---|\n'
        printf '| [D-16](%s) | A title | viewing | %s |\n' "$2" "$3"
        printf '| [P-01](platforms.md) | A title | platforms | 2026-12-19 |\n'
    } >"$1/docs/decisions/README.md"
}

# The smallest valid tree.
good_tree() { # root
    r=$1
    mkdir -p "$r/docs/features/viewing" "$r/docs/decisions" "$r/docs/specs" "$r/.agents/rules"
    printf '# Features\n\n| Feature | Status |\n|---|---|\n| [Viewing](viewing/feature.md) | live |\n' \
        >"$r/docs/features/README.md"
    feature_md "$r/docs/features/viewing/feature.md" live
    {
        printf '# Decisions of viewing\n\n'
        entry D-16 "decided, 2026-12-19"
    } >"$r/docs/features/viewing/decisions.md"
    decisions_readme "$r" ../features/viewing/decisions.md 2026-12-19
    {
        printf '# Platform decisions\n\n'
        entry P-01 "proposed, 2026-12-19"
    } >"$r/docs/decisions/platforms.md"
    printf '# A spec\n\n| Field | Value |\n|---|---|\n| Status | approved |\n' \
        >"$r/docs/specs/2026-01-01-x.md"
    printf '# Agents\n\nSee D-16.\n' >"$r/AGENTS.md"
    printf '# Rule\n\nSee P-01.\n' >"$r/.agents/rules/a.md"
}

drop_line() { # file text: removes the lines that contain the text
    grep -vF -- "$2" "$1" >"$1.tmp" || true
    mv "$1.tmp" "$1"
}

fence() { # file: appends a fenced block holding a heading and an id
    printf '%s\n' '```' '## Example' 'D-88' '```' >>"$1"
}

# 1
root=$(new_root); good_tree "$root"
expect_ok "1 good tree passes" sh "$CHECK" "$root"
out=$(sh "$CHECK" "$root" 2>/dev/null || true)
if [ "$out" = "check-docs: ok (1 features, 2 entries, 1 specs)" ]; then
    pass
else
    fail_case "1 success line" "got: $out"
fi

# 2
root=$(new_root); good_tree "$root"
rm "$root/docs/features/viewing/feature.md"
expect_fail "2 feature.md missing" "docs/features/viewing: feature.md is missing" sh "$CHECK" "$root"

# 3
root=$(new_root); good_tree "$root"
rm "$root/docs/features/viewing/decisions.md"
expect_fail "3 decisions.md missing" "docs/features/viewing: decisions.md is missing" sh "$CHECK" "$root"

# 4
root=$(new_root); good_tree "$root"
mkdir "$root/docs/features/upload"
feature_md "$root/docs/features/upload/feature.md" planned
printf '# Decisions of upload\n' >"$root/docs/features/upload/decisions.md"
expect_fail "4 no catalog row" "no row for 'upload'" sh "$CHECK" "$root"

# 5
root=$(new_root); good_tree "$root"
printf '| [Ghost](ghost/feature.md) | planned |\n' >>"$root/docs/features/README.md"
expect_fail "5 row without folder" "row 'ghost' points to no folder" sh "$CHECK" "$root"

# 6
root=$(new_root); good_tree "$root"
feature_md "$root/docs/features/viewing/feature.md" done
expect_fail "6 bad feature status" "Status must be one of planned, in progress, live, removed" sh "$CHECK" "$root"

# 7
root=$(new_root); good_tree "$root"
drop_line "$root/docs/features/viewing/feature.md" "## Where it runs"
expect_fail "7 missing heading" "heading '## Where it runs' is missing" sh "$CHECK" "$root"

# 8
root=$(new_root); good_tree "$root"
printf '\n## Notes\n\nText.\n' >>"$root/docs/features/viewing/decisions.md"
expect_fail "8 bad entry heading" "is not '## D-nn: title' or '## P-nn: title'" sh "$CHECK" "$root"

# 9
root=$(new_root); good_tree "$root"
drop_line "$root/docs/features/viewing/decisions.md" '**Done.**'
expect_fail "9 missing part" "D-16 lacks '**Done.**'" sh "$CHECK" "$root"

# 10
root=$(new_root); good_tree "$root"
drop_line "$root/docs/features/viewing/decisions.md" 'Status: '
expect_fail "10 missing Status" "D-16 lacks 'Status:'" sh "$CHECK" "$root"

# 11
root=$(new_root); good_tree "$root"
{ printf '# Platform decisions\n\n'; entry P-01 "decided, 2026-12-19"; } >"$root/docs/decisions/platforms.md"
expect_fail "11 P- id decided" "P-01: a P- id must be 'proposed'" sh "$CHECK" "$root"

# 12
root=$(new_root); good_tree "$root"
{ printf '# Decisions of viewing\n\n'; entry D-16 "proposed, 2026-12-19"; } >"$root/docs/features/viewing/decisions.md"
expect_fail "12 D- id proposed" "D-16: a D- id must be 'decided' or 'superseded by'" sh "$CHECK" "$root"

# 13
root=$(new_root); good_tree "$root"
{ printf '\n'; entry D-16 "decided, 2026-12-19"; } >>"$root/docs/decisions/platforms.md"
expect_fail "13 duplicate id" "D-16 has two entries" sh "$CHECK" "$root"

# 14
root=$(new_root); good_tree "$root"
drop_line "$root/docs/decisions/README.md" '[D-16]'
expect_fail "14 entry without log row" "has no row in docs/decisions/README.md" sh "$CHECK" "$root"

# 15
root=$(new_root); good_tree "$root"
printf '| [D-99](platforms.md) | A title | x | 2026-12-19 |\n' >>"$root/docs/decisions/README.md"
expect_fail "15 log row without entry" "log row D-99 has no entry" sh "$CHECK" "$root"

# 16
root=$(new_root); good_tree "$root"
decisions_readme "$root" platforms.md 2026-12-19
expect_fail "16 log row points elsewhere" "log row D-16 points to" sh "$CHECK" "$root"

# 17
root=$(new_root); good_tree "$root"
decisions_readme "$root" ../features/viewing/decisions.md 2026-12-21
expect_fail "17 log rows out of order" "log rows are not in date order at" sh "$CHECK" "$root"

# 18
root=$(new_root); good_tree "$root"
printf '# A spec\n\nNo status here.\n' >"$root/docs/specs/2026-01-01-x.md"
expect_fail "18 spec without status" "no '| Status |' row" sh "$CHECK" "$root"

# 19
root=$(new_root); good_tree "$root"
fence "$root/docs/features/viewing/decisions.md"
fence "$root/.agents/rules/a.md"
expect_ok "19 fenced blocks are skipped" sh "$CHECK" "$root"
printf '%s\n' '```' '| [D-88](nowhere.md) | An example | x | 2026-01-01 |' '```' \
    >>"$root/docs/decisions/README.md"
expect_ok "19b a fenced row in the log is skipped" sh "$CHECK" "$root"
file="$root/docs/features/viewing/feature.md"
{ printf '%s\n' '```' 'Status: done' '```'; cat "$file"; } >"$file.tmp"
mv "$file.tmp" "$file"
expect_ok "19c a fenced Status line in a feature.md is skipped" sh "$CHECK" "$root"

# 20
root=$(new_root); good_tree "$root"
printf 'Also D-77.\n' >>"$root/AGENTS.md"
expect_fail "20 citation not in the log" "AGENTS.md: cites D-77, which is not in the log" sh "$CHECK" "$root"

# 21
root=$(new_root); good_tree "$root"
printf '# Decisions of viewing\n\nNo decisions recorded yet.\n' >"$root/docs/features/viewing/decisions.md"
drop_line "$root/docs/decisions/README.md" '[D-16]'
printf '# Agents\n\nNothing cited.\n' >"$root/AGENTS.md"
expect_ok "21 no entries is valid" sh "$CHECK" "$root"

# 22
root=$(new_root); good_tree "$root"
rm "$root/docs/features/viewing/feature.md"
printf '| [D-99](platforms.md) | A title | x | 2026-12-19 |\n' >>"$root/docs/decisions/README.md"
expect_fail "22 first of two problems" "feature.md is missing" sh "$CHECK" "$root"
expect_fail "22 second of two problems" "log row D-99 has no entry" sh "$CHECK" "$root"
expect_fail "22 problem count" "check-docs: 2 problem(s)" sh "$CHECK" "$root"

# 23
root=$(new_root); good_tree "$root"
rm "$root/docs/decisions/README.md"
expect_fail "23 decisions README missing" "docs/decisions/README.md is missing" sh "$CHECK" "$root"

# 24: CRLF line endings and trailing blanks on a heading are not problems.
root=$(new_root); good_tree "$root"
for file in "$root/docs/features/viewing/feature.md" "$root/docs/features/viewing/decisions.md" \
    "$root/docs/decisions/README.md"; do
    awk '{ printf "%s\r\n", $0 }' "$file" >"$file.tmp"
    mv "$file.tmp" "$file"
done
expect_ok "24 CRLF line endings" sh "$CHECK" "$root"
root=$(new_root); good_tree "$root"
file="$root/docs/features/viewing/feature.md"
sed 's/^## Where it runs$/## Where it runs  /' "$file" >"$file.tmp"
mv "$file.tmp" "$file"
expect_ok "24b trailing blanks on a heading" sh "$CHECK" "$root"

# 25: a decision with two rows in the log.
root=$(new_root); good_tree "$root"
printf '| [D-16](../features/viewing/decisions.md) | A title | viewing | 2026-12-19 |\n' \
    >>"$root/docs/decisions/README.md"
expect_fail "25 two log rows for one id" "log has two rows for D-16" sh "$CHECK" "$root"

# 26: a superseded decision.
root=$(new_root); good_tree "$root"
{ printf '# Decisions of viewing\n\n'; entry D-16 "superseded by D-17"; } >"$root/docs/features/viewing/decisions.md"
expect_ok "26 superseded by D-nn" sh "$CHECK" "$root"

finish
