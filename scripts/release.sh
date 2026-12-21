#!/bin/sh
# Publishes a built app as a dated GitHub Release (P-30). Only the release workflows run it.
#
# Usage: sh scripts/release.sh <app> <file>
#        sh scripts/release.sh <app> --check
#   <app>  desktop-macos or android
#   --check  checks everything but the file, and stops; a deploy recipe runs it before it publishes
#
# It refuses unless it runs on GitHub Actions with the workflow's token (a guard against a slip, not
# a wall), and unless the moment of the build (scripts/build-moment.sh) and an https:// server
# address are set. The tag is <app>-<NEO_RELEASE_STAMP>, made from the commit the workflow runs on.
#   GITHUB_ACTIONS, GH_TOKEN, GITHUB_SHA   set by the workflow
#   NEO_RELEASE_STAMP, NEO_BUILD_MOMENT    from scripts/build-moment.sh
#   NEO_SERVER_URL                         the server's address, built into the app
set -eu

fail() {
    echo "release.sh: $1" >&2
    exit 1
}

usage="Usage: sh scripts/release.sh <app> <file>|--check   (<app> is desktop-macos or android)"
[ "$#" -eq 2 ] || fail "$usage"
app=$1
file=$2

case "$app" in
    desktop-macos) title="Desktop macOS" ;;
    android) title="Android" ;;
    *) fail "unknown app '$app'; use desktop-macos or android." ;;
esac

[ "${GITHUB_ACTIONS:-}" = "true" ] || fail "GITHUB_ACTIONS is not true: a release is published by its GitHub Actions workflow only."
[ -n "${GH_TOKEN:-}" ] || fail "GH_TOKEN is not set: the workflow hands over its token in the step that publishes."
[ -n "${GITHUB_SHA:-}" ] || fail "GITHUB_SHA is not set: the release is made from the commit the workflow runs on."
[ -n "${NEO_RELEASE_STAMP:-}" ] || fail "NEO_RELEASE_STAMP is not set: run scripts/build-moment.sh into \$GITHUB_ENV first."
[ -n "${NEO_BUILD_MOMENT:-}" ] || fail "NEO_BUILD_MOMENT is not set: run scripts/build-moment.sh into \$GITHUB_ENV first."
case "${NEO_SERVER_URL:-}" in
    https://?*) ;;
    *) fail "NEO_SERVER_URL must be the server's address and start with https:// (got '${NEO_SERVER_URL:-}')." ;;
esac

[ "$file" != "--check" ] || exit 0
[ -f "$file" ] || fail "the file '$file' does not exist."

exec gh release create "$app-$NEO_RELEASE_STAMP" \
    --target "$GITHUB_SHA" \
    --title "$title $NEO_BUILD_MOMENT" \
    --notes "Built from commit $GITHUB_SHA." \
    "$file"
