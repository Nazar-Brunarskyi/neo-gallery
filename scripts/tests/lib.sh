# Test helpers, sourced by every scripts/tests/*.test.sh. POSIX sh.
#
#   new_root                       prints a fresh folder named "a root with spaces"
#   new_repo                       prints a fresh git repository in such a folder,
#                                  with one commit of the file old.sh
#   expect_ok <label> <cmd...>     passes when the command exits 0
#   expect_fail <label> <text> <cmd...>
#                                  passes when the command exits non-zero and
#                                  its stderr contains <text>
#   expect_out <label> <expected> <cmd...>
#                                  passes when the command exits 0 and its stdout
#                                  is exactly <expected> (a trailing newline is ignored)
#   finish                         prints the totals; exits 1 if a case failed
#
# Run the tests from the repository root (scripts/tests/run.sh does this).

# Git gives a hook GIT_INDEX_FILE, and GIT_DIR in a linked worktree: with them set,
# a git command in a throwaway repository would act on the enclosing one. The
# scripts' own variables are unset too, so each case sets what it needs.
unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE GIT_PREFIX
unset GRAPHIFY_SKIP_HOOK GRAPH_REBUILD_DRY_RUN GRAPHIFY_BIN JUST_BIN

TEST_TMP=$(mktemp -d)
trap 'rm -rf "$TEST_TMP"' EXIT
PASSED=0
FAILED=0

new_root() {
    base=$(mktemp -d "$TEST_TMP/root.XXXXXX")
    mkdir "$base/a root with spaces"
    printf '%s\n' "$base/a root with spaces"
}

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

pass() {
    PASSED=$((PASSED + 1))
}

fail_case() { # label detail
    FAILED=$((FAILED + 1))
    printf 'FAIL  %s\n' "$1" >&2
    [ -z "${2:-}" ] || printf '      %s\n' "$2" >&2
}

expect_ok() { # label command...
    label=$1
    shift
    if "$@" >"$TEST_TMP/out" 2>"$TEST_TMP/err"; then
        pass
    else
        fail_case "$label" "expected exit 0, got failure: $(head -n 3 "$TEST_TMP/err" | tr '\n' ' ')"
    fi
}

expect_fail() { # label stderr-substring command...
    label=$1
    text=$2
    shift 2
    if "$@" >"$TEST_TMP/out" 2>"$TEST_TMP/err"; then
        fail_case "$label" "expected a non-zero exit, got 0"
    elif grep -qF -- "$text" "$TEST_TMP/err"; then
        pass
    else
        fail_case "$label" "stderr lacks '$text': $(head -n 3 "$TEST_TMP/err" | tr '\n' ' ')"
    fi
}

expect_out() { # label expected-stdout command...
    label=$1
    want=$2
    shift 2
    if ! "$@" >"$TEST_TMP/out" 2>"$TEST_TMP/err"; then
        fail_case "$label" "expected exit 0, got failure: $(head -n 3 "$TEST_TMP/err" | tr '\n' ' ')"
        return 0
    fi
    got=$(cat "$TEST_TMP/out")
    if [ "$got" = "$want" ]; then
        pass
    else
        fail_case "$label" "stdout differs: wanted '$(printf '%s' "$want" | tr '\n' '|')', got '$(printf '%s' "$got" | tr '\n' '|')'"
    fi
}

finish() {
    printf '%s passed, %s failed\n' "$PASSED" "$FAILED"
    [ "$FAILED" -eq 0 ] || exit 1
}
