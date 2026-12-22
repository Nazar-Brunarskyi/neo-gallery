#!/bin/sh
# Makes NeO Gallery's Android release key, once, outside the repository (P-30). Every release is
# signed with this key: a phone refuses an update signed with another (D-65).
#
# Usage: sh scripts/keystore.sh      (just android keystore-create, which finds a JDK 21 first)
#   NEO_ANDROID_KEYSTORE_FILE      the file to make; default $HOME/.neo-gallery/android-release.jks
#   NEO_ANDROID_KEYSTORE_PASSWORD  when set, keytool reads the password from it; when unset, keytool
#                                  asks for it, and once more to read the certificate
#   NEO_ANDROID_KEY_PASSWORD       optional; the store is PKCS12, where the key's password is the
#                                  store's, so it must equal NEO_ANDROID_KEYSTORE_PASSWORD
#
# It refuses when the file exists, so a key is never replaced. The key is RSA 4096 with the alias
# neo-gallery, valid 100 years. It then prints the certificate's SHA-256 and the names of what goes
# into the GitHub environment android-release. It prints no password and no key.
set -eu

fail() {
    echo "keystore.sh: $1" >&2
    exit 1
}

store=${NEO_ANDROID_KEYSTORE_FILE:-}
[ -n "$store" ] || store="${HOME:?HOME is not set}/.neo-gallery/android-release.jks"
[ ! -e "$store" ] || fail "'$store' already exists. A release key is made once and never replaced: a phone refuses an update signed with another key."

# keytool takes a password from an environment variable by its name, so no value is on a command line.
password_options=""
if [ -n "${NEO_ANDROID_KEYSTORE_PASSWORD:-}" ]; then
    key_variable=NEO_ANDROID_KEYSTORE_PASSWORD
    if [ -n "${NEO_ANDROID_KEY_PASSWORD:-}" ]; then
        [ "$NEO_ANDROID_KEY_PASSWORD" = "$NEO_ANDROID_KEYSTORE_PASSWORD" ] ||
            fail "NEO_ANDROID_KEY_PASSWORD and NEO_ANDROID_KEYSTORE_PASSWORD must be the same: in a PKCS12 store the key's password is the store's."
        key_variable=NEO_ANDROID_KEY_PASSWORD
    fi
    password_options="-storepass:env NEO_ANDROID_KEYSTORE_PASSWORD -keypass:env $key_variable"
elif [ -n "${NEO_ANDROID_KEY_PASSWORD:-}" ]; then
    fail "NEO_ANDROID_KEY_PASSWORD is set without NEO_ANDROID_KEYSTORE_PASSWORD: set both to the same value, or neither, and keytool asks."
fi
list_options=""
[ -z "$password_options" ] || list_options="-storepass:env NEO_ANDROID_KEYSTORE_PASSWORD"

# The JDK that scripts/env.sh found comes first, since the keytool on PATH may not be a JDK's.
[ -z "${JAVA_HOME:-}" ] || PATH="$JAVA_HOME/bin:$PATH"
command -v keytool >/dev/null 2>&1 || fail "keytool is missing: it comes with a JDK 21. Install it with: just deps-install android"

# The folder holds a key, so only its owner reads it; umask does not narrow a folder that exists.
umask 077
mkdir -p "$(dirname -- "$store")"
chmod 700 "$(dirname -- "$store")"

# The options are words without spaces, so they are split on purpose.
# shellcheck disable=SC2086
keytool -genkeypair -keystore "$store" -storetype PKCS12 -alias neo-gallery \
    -keyalg RSA -keysize 4096 -validity 36525 -dname "CN=NeO Gallery" $password_options

[ -n "$list_options" ] || echo "keytool asks for the password once more, to read the certificate."
# shellcheck disable=SC2086
sha256=$(keytool -list -v -keystore "$store" -storetype PKCS12 -alias neo-gallery $list_options |
    sed -n 's/^[[:space:]]*SHA256:[[:space:]]*//p')
[ -n "$sha256" ] || fail "keytool printed no SHA-256 for the key in '$store'."

cat <<EOF

The release key is in '$store'. Keep a copy of it somewhere safe: without it no update can be
released to a phone that has the app.

The certificate's SHA-256: $sha256

Put these into the GitHub environment android-release (apps/android/README.md shows how):
  secret   ANDROID_KEYSTORE_BASE64    the file '$store', in base64
  secret   ANDROID_KEYSTORE_PASSWORD  the password you gave
  secret   ANDROID_KEY_ALIAS          neo-gallery
  secret   ANDROID_KEY_PASSWORD       the same password
  variable ANDROID_CERT_SHA256        $sha256
EOF
