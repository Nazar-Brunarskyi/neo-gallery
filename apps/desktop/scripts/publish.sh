#!/bin/sh
# Publishes the built macOS .dmg as a dated GitHub Release.
#
# Usage: sh scripts/publish.sh      (run from apps/desktop, after scripts/build.sh)
#   NEO_VERSION        the version the bundle was built with; it names the .dmg that Tauri wrote
#   NEO_RELEASE_STAMP  names the copy that is published; the rest is read by scripts/release.sh
#
# The bundle is copied to NeO-Gallery-<stamp>-macos-arm64.dmg, because Tauri's file name has a
# space and no moment in it.
set -eu

bundle="../../target/aarch64-apple-darwin/release/bundle/dmg"
built="$bundle/NeO Gallery_${NEO_VERSION:?NEO_VERSION is not set}_aarch64.dmg"
[ -f "$built" ] || {
    echo "publish.sh: '$built' does not exist; run just desktop build with this NEO_VERSION first." >&2
    exit 1
}

asset="$bundle/NeO-Gallery-${NEO_RELEASE_STAMP:?NEO_RELEASE_STAMP is not set}-macos-arm64.dmg"
cp "$built" "$asset"
exec sh "../../scripts/release.sh" desktop-macos "$asset"
