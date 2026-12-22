#!/bin/sh
# Publishes the built release APK as a dated GitHub Release (P-30). It never builds: the workflow
# builds in a step without the token, and this runs in the step that has it.
#
# Usage: sh scripts/publish.sh      (run from apps/android, after just android build-release)
#   NEO_RELEASE_STAMP        names the copy that is published; the rest is read by scripts/release.sh
#   NEO_ANDROID_CERT_SHA256  the release certificate, checked by scripts/check-cert.sh
#
# The APK must be signed with the release key, or nothing is published. It is copied to
# NeO-Gallery-<stamp>.apk, because Gradle's name has no moment in it.
set -eu

release="app/build/outputs/apk/release"
built="$release/app-release.apk"
[ -f "$built" ] || {
    echo "publish.sh: '$built' does not exist; run just android build-release first." >&2
    exit 1
}

sh scripts/check-cert.sh "$built"
asset="$release/NeO-Gallery-${NEO_RELEASE_STAMP:?NEO_RELEASE_STAMP is not set}.apk"
cp "$built" "$asset"
exec sh "../../scripts/release.sh" android "$asset"
