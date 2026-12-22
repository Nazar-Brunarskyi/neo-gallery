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
    # Git still prints a name with a tab, a double quote or a backslash in C quotes,
    # which no pattern below would match.
    if grep -q '^"' "$PATHS"; then
        grep '^"' "$PATHS" | while IFS= read -r path; do
            printf 'pre-commit: %s: the hook cannot check a file name with a tab, a quote or a backslash. Rename the file.\n' "$path" >&2
        done
        exit 1
    fi
fi

# A zone joins this table when it joins the root lint and test recipes.
# Maps every path to its checks. A deleted path selects the same just checks
# as a changed one: a link may now point nowhere. Every "just" check is added at most once.
agents=0
docs=0
core=0
web=0
desktop=0
android=0
server=0
aws=0
workflows=0
lintrules=0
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
        apps/web/*) web=1 ;;
        apps/desktop/*) desktop=1 ;;
        # The two apps share these.
        packages/* | eslint.config.mjs | package.json | pnpm-lock.yaml | pnpm-workspace.yaml) web=1 desktop=1 ;;
    esac
    case "$path" in
        # The core lint checks the formatting of every Rust file in the workspace.
        apps/desktop/src-tauri/*) core=1 ;;
    esac
    case "$path" in
        # The Kotlin bindings are generated from neo-ffi, so a change there can break the app's compile.
        apps/android/* | crates/core-ffi/*) android=1 ;;
    esac
    case "$path" in
        apps/server/*) server=1 ;;
    esac
    case "$path" in
        infrastructure/aws/*) aws=1 ;;
    esac
    case "$path" in
        .github/*) workflows=1 ;;
    esac
    case "$path" in
        tools/eslint/*) lintrules=1 ;;
    esac
done <"$PATHS"
[ "$agents" -eq 0 ] || printf 'just check-agents\n' >>"$CHECKS"
[ "$docs" -eq 0 ] || printf 'just check-docs\n' >>"$CHECKS"
[ "$core" -eq 0 ] || printf 'just core lint\n' >>"$CHECKS"
# The web and desktop lints read the generated types and the WebAssembly package.
if [ "$web" -eq 1 ] || [ "$desktop" -eq 1 ]; then
    printf 'just core types\njust core wasm\n' >>"$CHECKS"
fi
[ "$web" -eq 0 ] || printf 'just web lint\n' >>"$CHECKS"
[ "$desktop" -eq 0 ] || printf 'just desktop lint\n' >>"$CHECKS"
# The Android lint compiles against the core's generated Kotlin bindings.
[ "$android" -eq 0 ] || printf 'just core bindings\njust android lint\n' >>"$CHECKS"
[ "$server" -eq 0 ] || printf 'just server lint\n' >>"$CHECKS"
[ "$aws" -eq 0 ] || printf 'just aws lint\n' >>"$CHECKS"
[ "$workflows" -eq 0 ] || printf 'just check-workflows\n' >>"$CHECKS"
[ "$lintrules" -eq 0 ] || printf 'just test-lint-rules\n' >>"$CHECKS"

if [ "$LIST" -eq 1 ]; then
    cat "$CHECKS"
    exit 0
fi

if [ ! -s "$CHECKS" ]; then
    printf 'pre-commit: nothing to check\n'
    exit 0
fi

if grep -q '^just ' "$CHECKS" && ! command -v "$JUST_BIN" >/dev/null 2>&1; then
    {
        printf "pre-commit: 'just' is not on PATH.\n"
        printf 'The program that ran git may have a shorter PATH than a terminal. The PATH it saw:\n'
        printf '  %s\n' "${PATH:-}"
        printf "Commit from a terminal, or add the folder of 'just' to that program's PATH.\n"
        printf "If 'just' is not installed, install it with: sh scripts/deps.sh install base\n"
    } >&2
    exit 1
fi

# Every check runs, also after one fails. </dev/null keeps a check that reads
# stdin from swallowing the rest of the list.
failed=""
while IFS= read -r line; do
    printf 'pre-commit: %s\n' "$line"
    ok=1
    case "$line" in
        "sh -n "*) sh -n -- "${line#sh -n }" </dev/null || ok=0 ;;
        "just "*)
            # shellcheck disable=SC2086
            "$JUST_BIN" ${line#just } </dev/null || ok=0
            ;;
    esac
    [ "$ok" -eq 1 ] || failed="${failed:+$failed; }$line"
done <"$CHECKS"

if [ -n "$failed" ]; then
    printf 'pre-commit: FAILED: %s\n' "$failed" >&2
    exit 1
fi
