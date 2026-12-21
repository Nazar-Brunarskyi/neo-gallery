#!/bin/sh
# Builds the macOS bundle (the .app and the .dmg) for Apple silicon.
#
# Usage: sh scripts/build.sh      (run from apps/desktop)
#   NEO_VERSION       when set, the bundle carries this version instead of the one in tauri.conf.json
#   NEO_SERVER_URL    read by src-tauri when it is compiled (build.rs)
#   NEO_BUILD_MOMENT  read by vite.config.ts; the screen shows it
set -eu

if [ -n "${NEO_VERSION:-}" ]; then
    exec pnpm tauri build --target aarch64-apple-darwin --config "{\"version\":\"$NEO_VERSION\"}"
fi
exec pnpm tauri build --target aarch64-apple-darwin
