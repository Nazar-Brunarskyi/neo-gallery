#!/bin/sh
# Tests for scripts/pre-commit.sh. Run from the repository root.
#
# Usage: sh scripts/tests/pre-commit.test.sh
set -eu

. scripts/tests/lib.sh

SCRIPT="$(pwd)/scripts/pre-commit.sh"

# Prints the checks the script would run for the given paths.
list() {
    printf '%s\n' "$@" | sh "$SCRIPT" --list
}

nl='
'

expect_out "1 a shell script" "sh -n scripts/deps.sh" \
    list scripts/deps.sh
expect_out "2 a file under .githooks" "sh -n .githooks/pre-commit" \
    list .githooks/pre-commit
expect_out "3 a Markdown file" "just check-agents" \
    list README.md
expect_out "4 a file under docs" "just check-agents${nl}just check-docs" \
    list docs/features/README.md
expect_out "5 the architecture file" "just check-agents${nl}just check-docs" \
    list .agents/ARCHITECTURE.md
expect_out "6 Rust files run the core lint once" "just core lint" \
    list crates/core/src/lib.rs Cargo.lock
expect_out "7 the server" "just server lint" \
    list apps/server/src/main.rs
expect_out "8 a path with a space" "just check-agents${nl}just check-docs" \
    list package.json "docs/a b.md"

# A throwaway repository with one committed file, outside this repository.
new_repo() {
    repo=$(new_root)
    git init -q "$repo"
    git -C "$repo" config user.name "Test"
    git -C "$repo" config user.email "test@example.invalid"
    printf 'true\n' >"$repo/old.sh"
    git -C "$repo" add old.sh
    git -C "$repo" commit -q -m "first"
    printf '%s\n' "$repo"
}

run_in() { # folder env-assignment command...
    folder=$1
    shift
    (cd "$folder" && env "$@")
}

# 9: a staged deletion has nothing to check.
repo=$(new_repo)
git -C "$repo" rm -q old.sh
expect_out "9 a staged deletion" "pre-commit: nothing to check" \
    run_in "$repo" JUST_BIN=just sh "$SCRIPT"

# 11: a staged deletion of a Markdown file still selects its just check, so a
# link that now points nowhere is caught; a deleted script gets no sh -n line.
repo=$(new_repo)
printf '# Old\n' >"$repo/old.md"
git -C "$repo" add old.md
git -C "$repo" commit -q -m "add old.md"
git -C "$repo" rm -q old.md old.sh
expect_out "11 a staged deleted Markdown file" "pre-commit: just check-agents" \
    run_in "$repo" JUST_BIN=true sh "$SCRIPT"

# 12: a syntax error in a script under a folder with a space is reported by name.
repo=$(new_repo)
mkdir "$repo/a dir"
printf 'if then\n' >"$repo/a dir/bad.sh"
git -C "$repo" add "a dir/bad.sh"
expect_fail "12 a script with a syntax error" "a dir/bad.sh" \
    run_in "$repo" JUST_BIN=true sh "$SCRIPT"

# 13: a valid script whose name starts with a dash is not read as an option.
repo=$(new_repo)
printf 'true\n' >"$repo/-x.sh"
git -C "$repo" add -- ./-x.sh
expect_out "13 a path that starts with a dash" "pre-commit: sh -n -x.sh" \
    run_in "$repo" JUST_BIN=true sh "$SCRIPT"

# 10: just is missing: the commit is refused and the message says what to install.
repo=$(new_repo)
printf '# Note\n' >"$repo/note.md"
git -C "$repo" add note.md
expect_fail "10 just is not on PATH" "'just' is not on PATH" \
    run_in "$repo" JUST_BIN=no-such-just-command sh "$SCRIPT"
expect_fail "10b the message names the install command" "sh scripts/deps.sh install base" \
    run_in "$repo" JUST_BIN=no-such-just-command sh "$SCRIPT"

finish
