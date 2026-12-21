#!/bin/sh
# Builds the macOS bundle (the .app and the .dmg) for Apple silicon.
#
# Usage: sh scripts/build.sh      (run from apps/desktop)
#   NEO_VERSION       when set, the bundle carries this version instead of the one in tauri.conf.json;
#                     it must be three numbers separated by dots, as scripts/build-moment.sh prints it
#   NEO_SERVER_URL    read by src-tauri when it is compiled (build.rs)
#   NEO_BUILD_MOMENT  read by vite.config.ts; the screen shows it
set -eu

if [ -n "${NEO_VERSION:-}" ]; then
    # The version goes into a JSON string, so only three numbers separated by dots may pass.
    case "$NEO_VERSION" in
        *[!0-9.]* | .* | *. | *..* | *.*.*.*) valid=no ;;
        *.*.*) valid=yes ;;
        *) valid=no ;;
    esac
    if [ "$valid" = no ]; then
        echo "build.sh: NEO_VERSION must be three numbers separated by dots, like 2026.1221.1230 (got '$NEO_VERSION')." >&2
        exit 1
    fi
    exec pnpm tauri build --target aarch64-apple-darwin --config "{\"version\":\"$NEO_VERSION\"}"
fi
exec pnpm tauri build --target aarch64-apple-darwin
