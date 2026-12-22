#!/bin/sh
# Checks that an APK is signed with NeO Gallery's release key, before it is published: a phone
# refuses an update signed with another key (D-65).
#
# Usage: sh scripts/check-cert.sh <apk>
#   NEO_ANDROID_CERT_SHA256  the SHA-256 of the release certificate that just android
#                            keystore-create printed; case and colons are ignored
#   ANDROID_HOME             the Android SDK; the newest build-tools' apksigner reads the APK
#   JAVA_HOME                optional; its java runs apksigner
#
# Any difference, or an unset NEO_ANDROID_CERT_SHA256, fails and prints both values.
set -eu

fail() {
    echo "check-cert.sh: $1" >&2
    exit 1
}

[ "$#" -eq 1 ] || fail "Usage: sh scripts/check-cert.sh <apk>"
apk=$1
[ -f "$apk" ] || fail "the APK '$apk' does not exist."

# The newest build-tools by number: 37.0.0 comes after 9.0.0.
tools="${ANDROID_HOME:?ANDROID_HOME is not set}/build-tools"
newest=$(for dir in "$tools"/*/; do
    [ -f "${dir}apksigner" ] && basename -- "$dir"
done | sort -t . -k 1,1n -k 2,2n -k 3,3n | tail -n 1)
[ -n "$newest" ] || fail "no apksigner in '$tools'. Install \"Android SDK Build-Tools\" in Android Studio: Settings, Languages & Frameworks, Android SDK, SDK Tools."
apksigner="$tools/$newest/apksigner"

# apksigner runs the java on PATH, so the JDK that scripts/env.sh found comes first.
[ -z "${JAVA_HOME:-}" ] || PATH="$JAVA_HOME/bin:$PATH"
certs=$("$apksigner" verify --print-certs "$apk") ||
    fail "apksigner could not verify '$apk': it is not signed, or its signature is broken."

# One signing certificate, lower case and without colons. apksigner names a signer "Signer #1" or,
# per signature scheme, "V2 Signer:" and "V3 Signer:", which repeat the same certificate; a source
# stamp is not a signer of the APK.
normal() { printf '%s' "$1" | tr -d ':[:space:]' | tr '[:upper:]' '[:lower:]'; }
digests=$(printf '%s\n' "$certs" | grep -v '^Source Stamp' |
    sed -n 's/^.*Signer.*certificate SHA-256 digest:[[:space:]]*//p' | sort -u)
[ "$(printf '%s\n' "$digests" | grep -c .)" -eq 1 ] ||
    fail "'$apk' must be signed with exactly one certificate; apksigner printed: $(printf '%s' "$digests" | tr '\n' ' ')"
actual=$(normal "$digests")
expected=$(normal "${NEO_ANDROID_CERT_SHA256:-}")

[ -n "$expected" ] ||
    fail "NEO_ANDROID_CERT_SHA256 is not set (the APK is signed with '$actual'). The workflow takes it from the variable ANDROID_CERT_SHA256 of the environment android-release."
[ "$actual" = "$expected" ] ||
    fail "the APK is signed with '$actual', but NEO_ANDROID_CERT_SHA256 is '${NEO_ANDROID_CERT_SHA256}'. It is not published: a phone refuses an update signed with another key."
echo "The APK is signed with the release key ($actual)."
