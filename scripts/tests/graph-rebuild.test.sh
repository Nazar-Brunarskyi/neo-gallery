#!/bin/sh
# Tests for scripts/graph-rebuild.sh. Run from the repository root.
#
# Every case runs with GRAPH_REBUILD_DRY_RUN=1 in a throwaway git repository,
# so nothing is started. A stub stands in for the graphify command.
#
# Usage: sh scripts/tests/graph-rebuild.test.sh
set -eu

. scripts/tests/lib.sh

SCRIPT="$(pwd)/scripts/graph-rebuild.sh"

# A throwaway repository with one commit, outside this repository.
new_repo() {
    repo=$(new_root)
    git init -q "$repo"
    git -C "$repo" config user.name "Test"
    git -C "$repo" config user.email "test@example.invalid"
    printf 'x\n' >"$repo/file.txt"
    git -C "$repo" add file.txt
    git -C "$repo" commit -q -m "first"
    printf '%s\n' "$repo"
}

# Adds a graph file and prints the path of a stub that stands in for graphify.
add_graph() { # repo
    mkdir "$1/graphify-out"
    printf '{}\n' >"$1/graphify-out/graph.json"
    printf '#!/bin/sh\nexit 0\n' >"$1/stub-graphify"
    chmod +x "$1/stub-graphify"
    printf '%s\n' "$1/stub-graphify"
}

run_in() { # folder env-assignment... command...
    folder=$1
    shift
    (cd "$folder" && env GRAPH_REBUILD_DRY_RUN=1 "$@")
}

# 1 and 2: an unknown hook name prints usage and still exits 0.
repo=$(new_repo)
if (cd "$repo" && GRAPH_REBUILD_DRY_RUN=1 sh "$SCRIPT" >"$TEST_TMP/o1" 2>"$TEST_TMP/e1"); then
    if grep -qF "usage:" "$TEST_TMP/e1" && [ ! -s "$TEST_TMP/o1" ]; then pass; else fail_case "1 no arguments" "stderr lacks usage or stdout is not empty"; fi
else
    fail_case "1 no arguments" "expected exit 0"
fi
if (cd "$repo" && GRAPH_REBUILD_DRY_RUN=1 sh "$SCRIPT" bogus >"$TEST_TMP/o2" 2>"$TEST_TMP/e2"); then
    if grep -qF "usage:" "$TEST_TMP/e2" && [ ! -s "$TEST_TMP/o2" ]; then pass; else fail_case "2 an unknown hook name" "stderr lacks usage or stdout is not empty"; fi
else
    fail_case "2 an unknown hook name" "expected exit 0"
fi

# 3: no graph.
repo=$(new_repo)
expect_out "3 no graph" "skip: no graph" \
    run_in "$repo" sh "$SCRIPT" post-commit

# 4: graphify is not installed.
repo=$(new_repo)
add_graph "$repo" >/dev/null
expect_out "4 graphify not installed" "skip: graphify not installed" \
    run_in "$repo" GRAPHIFY_BIN=no-such-graphify-command sh "$SCRIPT" post-commit

# 5: paused.
repo=$(new_repo)
stub=$(add_graph "$repo")
expect_out "5 paused" "skip: paused" \
    run_in "$repo" GRAPHIFY_BIN="$stub" GRAPHIFY_SKIP_HOOK=1 sh "$SCRIPT" post-commit

# 6: a checkout of files, not a branch switch.
expect_out "6 not a branch switch" "skip: not a branch switch" \
    run_in "$repo" GRAPHIFY_BIN="$stub" sh "$SCRIPT" post-checkout a b 0

# 7: a rewrite that is not a rebase.
expect_out "7 not a rebase" "skip: not a rebase" \
    run_in "$repo" GRAPHIFY_BIN="$stub" sh "$SCRIPT" post-rewrite amend

# 8 and 9: the two cases that rebuild.
expect_out "8 post-commit rebuilds" "rebuild" \
    run_in "$repo" GRAPHIFY_BIN="$stub" sh "$SCRIPT" post-commit
expect_out "9 post-checkout of a branch rebuilds" "rebuild" \
    run_in "$repo" GRAPHIFY_BIN="$stub" sh "$SCRIPT" post-checkout a b 1

# 10: a rebase in progress (a rebase-merge folder in the git dir).
repo=$(new_repo)
stub=$(add_graph "$repo")
mkdir "$repo/.git/rebase-merge"
expect_out "10 post-commit during a rebase" "skip: operation in progress" \
    run_in "$repo" GRAPHIFY_BIN="$stub" sh "$SCRIPT" post-commit

# 11: a merge in progress (MERGE_HEAD in the git dir).
repo=$(new_repo)
stub=$(add_graph "$repo")
: >"$repo/.git/MERGE_HEAD"
expect_out "11 post-checkout during a merge" "skip: operation in progress" \
    run_in "$repo" GRAPHIFY_BIN="$stub" sh "$SCRIPT" post-checkout a b 1

# 12: HOME is unset, the real (not dry) run: the exit code is still 0.
repo=$(new_repo)
stub=$(add_graph "$repo")
if (unset HOME; cd "$repo" && GRAPHIFY_BIN="$stub" sh "$SCRIPT" post-commit >/dev/null 2>&1); then
    pass
else
    fail_case "12 HOME unset" "expected exit 0"
fi

finish
