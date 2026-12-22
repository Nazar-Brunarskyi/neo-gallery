#!/bin/sh
# Tests for the Android release scripts: apps/android/scripts/keystore.sh, check-cert.sh and
# publish.sh. Run from the repository root.
#
# Fakes of keytool, apksigner and gh stand in for the real tools: keytool records its arguments and
# writes a stand-in keystore, apksigner prints a fixed certificate, gh records its arguments. No key
# is made and nothing reaches GitHub. Every folder has a space in its name.
#
# Usage: sh scripts/tests/android-scripts.test.sh
set -eu

. scripts/tests/lib.sh

ROOT=$(pwd)
tmp=$(new_root)
bin="$tmp/bin"
mkdir -p "$bin"

# keytool: logs one line of [arg] per call; -genkeypair writes the -keystore file, -list prints the
# certificate's fingerprint as keytool -list -v does.
cat >"$bin/keytool" <<'EOF'
#!/bin/sh
for a in "$@"; do printf '[%s]' "$a"; done >>"$NEO_TEST_LOG/keytool.log"
echo >>"$NEO_TEST_LOG/keytool.log"
store=""
prev=""
for a in "$@"; do
    [ "$prev" != "-keystore" ] || store=$a
    prev=$a
done
case "$1" in
    -genkeypair) printf 'key\n' >"$store" ;;
    -list) printf 'Alias name: neo-gallery\nCertificate fingerprints:\n\t SHA1: 11:22\n\t SHA256: AB:CD:EF:01\n' ;;
esac
EOF
# gh: logs its arguments.
cat >"$bin/gh" <<'EOF'
#!/bin/sh
for a in "$@"; do printf '[%s]' "$a"; done >>"$NEO_TEST_LOG/gh.log"
echo >>"$NEO_TEST_LOG/gh.log"
EOF
chmod +x "$bin/keytool" "$bin/gh"

logs="$tmp/logs"
mkdir -p "$logs"
reset() { rm -f "$logs/keytool.log" "$logs/gh.log"; }

# ---- keystore.sh ----

home="$tmp/home"
mkdir -p "$home"
keystore() { # [VAR=value]...
    env -i PATH="$bin:$PATH" HOME="$home" NEO_TEST_LOG="$logs" "$@" \
        sh "$ROOT/apps/android/scripts/keystore.sh"
}
password="not-a-real-password-1"

# 1: an existing keystore is never replaced, and keytool is not called.
store="$tmp/a store.jks"
printf 'the old key\n' >"$store"
reset
expect_fail "1 refuses an existing keystore" "already exists" keystore NEO_ANDROID_KEYSTORE_FILE="$store"
if [ "$(cat "$store")" = "the old key" ] && [ ! -e "$logs/keytool.log" ]; then
    pass
else
    fail_case "1b the keystore changed or keytool ran"
fi

# 2: with no password in the environment, keytool asks for it: no password option is passed.
# The default file is $HOME/.neo-gallery/android-release.jks; its folder, which exists here and is
# readable by all, ends up readable by its owner only.
mkdir -p "$home/.neo-gallery"
chmod 755 "$home/.neo-gallery"
reset
expect_ok "2 creates the default keystore" keystore
default="$home/.neo-gallery/android-release.jks"
if [ -f "$default" ]; then pass; else fail_case "2b no file at $default"; fi
mode=$(ls -ld "$home/.neo-gallery" | cut -c 1-10)
if [ "$mode" = "drwx------" ]; then pass; else fail_case "2f the key's folder is the owner's only" "$mode"; fi
want="[-genkeypair][-keystore][$default][-storetype][PKCS12][-alias][neo-gallery][-keyalg][RSA][-keysize][4096][-validity][36525][-dname][CN=NeO Gallery]"
if [ "$(head -n 1 "$logs/keytool.log")" = "$want" ]; then
    pass
else
    fail_case "2c the keytool call" "wanted $want, got $(head -n 1 "$logs/keytool.log")"
fi
if grep -q 'pass' "$logs/keytool.log"; then fail_case "2d a password option without the variables"; else pass; fi
for text in "AB:CD:EF:01" ANDROID_KEYSTORE_BASE64 ANDROID_KEYSTORE_PASSWORD ANDROID_KEY_ALIAS \
    ANDROID_KEY_PASSWORD ANDROID_CERT_SHA256 android-release; do
    if grep -qF -- "$text" "$TEST_TMP/out"; then pass; else fail_case "2e the output names $text"; fi
done

# 3: with the passwords in the environment, keytool reads them from there, and none is printed.
store="$tmp/new store.jks"
reset
expect_ok "3 creates the keystore from the environment" keystore NEO_ANDROID_KEYSTORE_FILE="$store" \
    NEO_ANDROID_KEYSTORE_PASSWORD="$password" NEO_ANDROID_KEY_PASSWORD="$password"
if [ -f "$store" ]; then pass; else fail_case "3b no file at $store"; fi
if grep -qF '[-storepass:env][NEO_ANDROID_KEYSTORE_PASSWORD][-keypass:env][NEO_ANDROID_KEY_PASSWORD]' "$logs/keytool.log" &&
    grep -qF '[-list][-v][-keystore]' "$logs/keytool.log" &&
    [ "$(grep -c -F '[-storepass:env][NEO_ANDROID_KEYSTORE_PASSWORD]' "$logs/keytool.log")" -eq 2 ]; then
    pass
else
    fail_case "3c the passwords are read from the environment" "$(cat "$logs/keytool.log")"
fi
if grep -qF -- "$password" "$TEST_TMP/out" "$TEST_TMP/err" "$logs/keytool.log"; then
    fail_case "3d a password value appears in the output or in keytool's arguments"
else
    pass
fi

# 4: the store password alone serves as the key password too.
store="$tmp/third store.jks"
reset
expect_ok "4 the store password alone" keystore NEO_ANDROID_KEYSTORE_FILE="$store" \
    NEO_ANDROID_KEYSTORE_PASSWORD="$password"
if grep -qF '[-keypass:env][NEO_ANDROID_KEYSTORE_PASSWORD]' "$logs/keytool.log"; then
    pass
else
    fail_case "4b the key password is the store password" "$(cat "$logs/keytool.log")"
fi

# 5 and 6: two different passwords, or a key password alone, are refused before keytool runs.
store="$tmp/fourth store.jks"
reset
expect_fail "5 different passwords" "the same" keystore NEO_ANDROID_KEYSTORE_FILE="$store" \
    NEO_ANDROID_KEYSTORE_PASSWORD="$password" NEO_ANDROID_KEY_PASSWORD="another-one-2"
if [ ! -e "$store" ] && [ ! -e "$logs/keytool.log" ]; then pass; else fail_case "5b keytool ran or a file was made"; fi
reset
expect_fail "6 a key password alone" "NEO_ANDROID_KEYSTORE_PASSWORD" keystore NEO_ANDROID_KEYSTORE_FILE="$store" \
    NEO_ANDROID_KEY_PASSWORD="$password"
if [ ! -e "$store" ] && [ ! -e "$logs/keytool.log" ]; then pass; else fail_case "6b keytool ran or a file was made"; fi

# ---- check-cert.sh ----

# A fake SDK with two build-tools: 9.0.0 prints another certificate, so a test sees which one ran.
# 37.0.0 is the newest by number, though not by the order of the letters. Each prints what the
# apksigner of its time does: "Signer #1" in old ones, one signer per signature scheme in new ones,
# both with the same certificate. Both also print a source stamp, which does not sign the APK, and
# a second signer for an APK whose text holds "second".
sdk="$tmp/sdk"
fake_apksigner() { # version digest signer...
    dir="$sdk/build-tools/$1"
    digest=$2
    shift 2
    mkdir -p "$dir"
    cat >"$dir/apksigner" <<EOF
#!/bin/sh
[ "\$1 \$2" = "verify --print-certs" ] || exit 2
[ -f "\$3" ] || { echo "no such file" >&2; exit 1; }
grep -q unsigned "\$3" && { echo "DOES NOT VERIFY" >&2; exit 1; }
EOF
    for signer in "$@"; do
        printf 'echo "%s certificate DN: CN=NeO Gallery"\n' "$signer"
        printf 'echo "%s certificate SHA-256 digest: %s"\n' "$signer" "$digest"
        printf 'echo "%s certificate SHA-1 digest: 1122"\n' "$signer"
    done >>"$dir/apksigner"
    cat >>"$dir/apksigner" <<'EOF'
echo "Source Stamp Signer: certificate SHA-256 digest: 5555"
if grep -q second "$3"; then echo "Signer #2 certificate SHA-256 digest: 6666"; fi
EOF
    chmod +x "$dir/apksigner"
}
fake_apksigner 9.0.0 0000000000 "Signer #1"
fake_apksigner 37.0.0 abcdef01 "V2 Signer:" "V3 Signer:"
apk="$tmp/the app.apk"
printf 'signed\n' >"$apk"

check() { # [VAR=value]... -- apk
    vars=""
    while [ "$1" != "--" ]; do
        vars="$vars $1"
        shift
    done
    shift
    # shellcheck disable=SC2086
    env -i PATH="$bin:$PATH" ANDROID_HOME="$sdk" $vars sh "$ROOT/apps/android/scripts/check-cert.sh" "$@"
}

# 7: the newest apksigner's certificate matches, ignoring case and colons.
expect_ok "7 AB:CD:EF:01 matches abcdef01" check NEO_ANDROID_CERT_SHA256=AB:CD:EF:01 -- "$apk"

# 8: another certificate fails, and the message prints both.
expect_fail "8 a different certificate" "abcdef01" check NEO_ANDROID_CERT_SHA256=AB:CD:EF:02 -- "$apk"
if grep -qF "AB:CD:EF:02" "$TEST_TMP/err"; then pass; else fail_case "8b the message prints the expected value"; fi

# 9: an unset variable fails and still prints the APK's certificate.
expect_fail "9 no expected certificate" "NEO_ANDROID_CERT_SHA256" check -- "$apk"
if grep -qF "abcdef01" "$TEST_TMP/err"; then pass; else fail_case "9b the message prints the APK's certificate"; fi

# 10 to 13: a missing APK, an APK apksigner rejects, no apksigner, no argument.
expect_fail "10 a missing APK" "does not exist" check NEO_ANDROID_CERT_SHA256=abcdef01 -- "$tmp/none.apk"
printf 'unsigned\n' >"$tmp/unsigned.apk"
expect_fail "11 an APK that does not verify" "apksigner" check NEO_ANDROID_CERT_SHA256=abcdef01 -- "$tmp/unsigned.apk"
mkdir -p "$tmp/empty sdk/build-tools"
expect_fail "12 no apksigner" "apksigner" env -i PATH="$bin:$PATH" ANDROID_HOME="$tmp/empty sdk" \
    NEO_ANDROID_CERT_SHA256=abcdef01 sh "$ROOT/apps/android/scripts/check-cert.sh" "$apk"
expect_fail "13 no argument" "Usage" check NEO_ANDROID_CERT_SHA256=abcdef01 --

# 14: two signing certificates are refused, even when one matches.
printf 'signed, and a second signer\n' >"$tmp/two signers.apk"
expect_fail "14 two signing certificates" "exactly one certificate" \
    check NEO_ANDROID_CERT_SHA256=abcdef01 -- "$tmp/two signers.apk"

# ---- publish.sh ----

# It runs in a copy of the tree, so the real build folder is not touched.
pub="$tmp/pub"
mkdir -p "$pub/apps/android/scripts" "$pub/scripts"
cp apps/android/scripts/publish.sh apps/android/scripts/check-cert.sh "$pub/apps/android/scripts/"
cp scripts/release.sh "$pub/scripts/release.sh"
apkdir="$pub/apps/android/app/build/outputs/apk/release"
publish() { # [VAR=value]...
    (cd "$pub/apps/android" && env -i PATH="$bin:$PATH" ANDROID_HOME="$sdk" NEO_TEST_LOG="$logs" \
        GITHUB_ACTIONS=true GH_TOKEN=token GITHUB_SHA=abc123 NEO_RELEASE_STAMP=21.12.2026-14.30 \
        NEO_BUILD_MOMENT="21.12.2026 14:30" NEO_SERVER_URL=https://x.invalid/ NEO_ANDROID_CERT_SHA256=abcdef01 \
        "$@" sh scripts/publish.sh)
}

# 15: no release APK: it says to build it, and nothing is published.
reset
expect_fail "15 no release APK" "just android build-release" publish
if [ ! -e "$logs/gh.log" ]; then pass; else fail_case "15b gh was called without an APK"; fi

# 16: an APK signed with another key is not published.
mkdir -p "$apkdir"
printf 'signed\n' >"$apkdir/app-release.apk"
reset
expect_fail "16 another key" "abcdef01" publish NEO_ANDROID_CERT_SHA256=0000
if [ ! -e "$logs/gh.log" ] && [ ! -e "$apkdir/NeO-Gallery-21.12.2026-14.30.apk" ]; then
    pass
else
    fail_case "16b an APK with another key was copied or published"
fi

# 17: a good run publishes the copy NeO-Gallery-<stamp>.apk.
reset
expect_ok "17 publishes the APK" publish
if [ -f "$apkdir/NeO-Gallery-21.12.2026-14.30.apk" ]; then pass; else fail_case "17b the copy is missing"; fi
asset="app/build/outputs/apk/release/NeO-Gallery-21.12.2026-14.30.apk"
want="[release][create][android-21.12.2026-14.30][--target][abc123][--title][Android 21.12.2026 14:30][--notes][Built from commit abc123.][$asset]"
if [ "$(cat "$logs/gh.log")" = "$want" ]; then
    pass
else
    fail_case "17c the gh call" "wanted $want, got $(cat "$logs/gh.log" 2>/dev/null)"
fi

finish
