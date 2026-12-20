#!/bin/sh
# Refreshes the local knowledge graph after a git operation. Called by the hooks
# in .githooks/. It never fails a git command: the exit code is always 0.
#
# Usage: sh scripts/graph-rebuild.sh <post-commit|post-checkout|post-merge|post-rewrite> [git's hook arguments]
#
# The update runs detached and appends its output to $HOME/.cache/graphify-rebuild.log.
# Nothing is started when a guard says skip.
#
# Environment:
#   GRAPHIFY_BIN           the graphify command (default: graphify)
#   GRAPHIFY_SKIP_HOOK=1   pause the refresh
#   GRAPH_REBUILD_DRY_RUN=1  start nothing; print "rebuild" or "skip: <reason>"
set -u

hook=${1:-}
case "$hook" in
    post-commit | post-checkout | post-merge | post-rewrite) shift ;;
    *)
        printf 'usage: sh scripts/graph-rebuild.sh <post-commit|post-checkout|post-merge|post-rewrite> [hook arguments]\n' >&2
        exit 0
        ;;
esac

GRAPHIFY_BIN=${GRAPHIFY_BIN:-graphify}

# Reports the verdict. A dry run prints it; a real run stays silent.
skip() {
    [ "${GRAPH_REBUILD_DRY_RUN:-}" != 1 ] || printf 'skip: %s\n' "$1"
    exit 0
}

root=$(git rev-parse --show-toplevel 2>/dev/null) || exit 0
cd "$root" || exit 0

[ -f graphify-out/graph.json ] || skip "no graph"
command -v "$GRAPHIFY_BIN" >/dev/null 2>&1 || skip "graphify not installed"
[ "${GRAPHIFY_SKIP_HOOK:-}" != 1 ] || skip "paused"

git_dir=$(git rev-parse --git-dir 2>/dev/null) || exit 0
common_dir=$(git rev-parse --git-common-dir 2>/dev/null) || exit 0
git_dir=$(CDPATH='' cd -- "$git_dir" 2>/dev/null && pwd -P) || exit 0
common_dir=$(CDPATH='' cd -- "$common_dir" 2>/dev/null && pwd -P) || exit 0
[ "$git_dir" = "$common_dir" ] || skip "linked worktree"

rebasing=0
if [ -d "$git_dir/rebase-merge" ] || [ -d "$git_dir/rebase-apply" ]; then rebasing=1; fi
case "$hook" in
    post-commit)
        [ "$rebasing" -eq 0 ] || skip "operation in progress"
        ;;
    post-checkout)
        if [ "$rebasing" -eq 1 ] || [ -f "$git_dir/MERGE_HEAD" ] || [ -f "$git_dir/CHERRY_PICK_HEAD" ]; then
            skip "operation in progress"
        fi
        [ "${3:-}" = 1 ] || skip "not a branch switch"
        ;;
    post-rewrite)
        [ "${1:-}" = rebase ] || skip "not a rebase"
        ;;
esac

if [ "${GRAPH_REBUILD_DRY_RUN:-}" = 1 ]; then
    printf 'rebuild\n'
    exit 0
fi

# Without a home folder there is nowhere to log: do nothing, quietly.
[ -n "${HOME:-}" ] || exit 0
log="$HOME/.cache/graphify-rebuild.log"
mkdir -p "$HOME/.cache" 2>/dev/null || exit 0
# Detached: the git command does not wait for the update.
(
    # Every clone on the machine shares the log: the line names the repository.
    printf '%s %s %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$hook" "$root"
    "$GRAPHIFY_BIN" update .
) </dev/null >>"$log" 2>&1 &
exit 0
