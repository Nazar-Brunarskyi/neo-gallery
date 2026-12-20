#!/bin/sh
# Tests for scripts/graph-rebuild.sh. Run from the repository root.
#
# Every case runs in a throwaway git repository, and all but 12 and 13 with
# GRAPH_REBUILD_DRY_RUN=1, so nothing is started. A stub stands in for the
# graphify command.
#
# Usage: sh scripts/tests/graph-rebuild.test.sh
set -eu

. scripts/tests/lib.sh

SCRIPT="$(pwd)/scripts/graph-rebuild.sh"
HOOKS="$(pwd)/.githooks"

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

# 13: the real (not dry) run starts graphify detached and logs the hook and the
# repository root. HOME is a folder under new_root; the stub writes a marker.
repo=$(new_repo)
add_graph "$repo" >/dev/null
home=$(new_root)
marker="$home/marker"
printf '#!/bin/sh\nprintf "%%s\\n" "$*" >"$STUB_MARKER"\n' >"$repo/stub-graphify"
toplevel=$(cd "$repo" && git rev-parse --show-toplevel)
if (cd "$repo" && HOME="$home" STUB_MARKER="$marker" GRAPHIFY_BIN="$repo/stub-graphify" \
    sh "$SCRIPT" post-commit >/dev/null 2>&1); then
    pass
else
    fail_case "13 real run" "expected exit 0"
fi
i=0
while [ ! -f "$marker" ] && [ "$i" -lt 50 ]; do
    sleep 0.1
    i=$((i + 1))
done
if [ "$(cat "$marker" 2>/dev/null)" = "update ." ]; then
    pass
else
    fail_case "13 graphify was started" "no marker, or the arguments differ"
fi
if grep -qF " post-commit $toplevel" "$home/.cache/graphify-rebuild.log" 2>/dev/null; then
    pass
else
    fail_case "13 the log line names the hook and the root" \
        "got: $(cat "$home/.cache/graphify-rebuild.log" 2>/dev/null)"
fi

# 14: each hook in .githooks exits 0 in a repository without scripts/graph-rebuild.sh.
for hook in post-commit post-checkout post-merge post-rewrite; do
    repo=$(new_repo)
    expect_ok "14 $hook without the script" \
        run_in "$repo" "$HOOKS/$hook" a b 1
done

finish
