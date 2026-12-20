#!/bin/sh
# The mechanical checks that run before every commit.
#
# Usage:
#   sh scripts/pre-commit.sh           check the staged files; exit 1 if any check fails
#   sh scripts/pre-commit.sh --list    read paths from stdin, print the checks that
#                                      would run, one per line, and run nothing
#
# The just command comes from JUST_BIN (default: just).
set -eu

LIST=0
case "${1:-}" in
    --list) LIST=1 ;;
    "") ;;
    *)
        printf 'usage: sh scripts/pre-commit.sh [--list]\n' >&2
        exit 2
        ;;
esac

JUST_BIN=${JUST_BIN:-just}

TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
PATHS="$TMP/paths"
CHECKS="$TMP/checks"

if [ "$LIST" -eq 1 ]; then
    cat >"$PATHS"
else
    ROOT=$(git rev-parse --show-toplevel)
    cd "$ROOT"
    git -c core.quotepath=off diff --cached --no-renames --name-only --diff-filter=ACMRD >"$PATHS"
fi

# Maps every path to its checks. A deleted path selects the same just checks
# as a changed one: a link may now point nowhere. Every "just" check is added at most once.
agents=0
docs=0
core=0
server=0
: >"$CHECKS"
while IFS= read -r path || [ -n "$path" ]; do
    [ -n "$path" ] || continue
    case "$path" in
        *.sh | .githooks/*)
            # A deleted file has nothing to parse; --list cannot know and lists it.
            if [ "$LIST" -eq 1 ] || [ -f "$path" ]; then
                printf 'sh -n %s\n' "$path" >>"$CHECKS"
            fi
            ;;
    esac
    case "$path" in
        *.md | .agents/* | AGENTS.md | CLAUDE.md) agents=1 ;;
    esac
    case "$path" in
        docs/* | .agents/ARCHITECTURE.md) docs=1 ;;
    esac
    case "$path" in
        crates/* | Cargo.toml | Cargo.lock) core=1 ;;
    esac
    case "$path" in
        apps/server/*) server=1 ;;
    esac
done <"$PATHS"
[ "$agents" -eq 0 ] || printf 'just check-agents\n' >>"$CHECKS"
[ "$docs" -eq 0 ] || printf 'just check-docs\n' >>"$CHECKS"
[ "$core" -eq 0 ] || printf 'just core lint\n' >>"$CHECKS"
[ "$server" -eq 0 ] || printf 'just server lint\n' >>"$CHECKS"

if [ "$LIST" -eq 1 ]; then
    cat "$CHECKS"
    exit 0
fi

if [ ! -s "$CHECKS" ]; then
    printf 'pre-commit: nothing to check\n'
    exit 0
fi

if grep -q '^just ' "$CHECKS" && ! command -v "$JUST_BIN" >/dev/null 2>&1; then
    printf "pre-commit: 'just' is not on PATH. Install it with: sh scripts/deps.sh install base\n" >&2
    exit 1
fi

failed=0
while IFS= read -r line; do
    printf 'pre-commit: %s\n' "$line"
    case "$line" in
        "sh -n "*) sh -n -- "${line#sh -n }" || failed=1 ;;
        "just "*)
            # shellcheck disable=SC2086
            "$JUST_BIN" ${line#just } || failed=1
            ;;
    esac
done <"$CHECKS"

exit "$failed"
