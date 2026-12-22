# Android app

A native app in Kotlin and Jetpack Compose with Material 3: one screen that asks the account
server for a number through the shared Rust core. It is a Gradle project with two modules:

- `app`: the app, `com.neogallery.app`. Its unit tests run on the computer, against a fake core.
- `core-bindings`: the core's Kotlin bindings (package `com.neogallery.core`) and its native
  libraries for `arm64-v8a` and `x86_64`. `just core bindings` generates both into
  `core-bindings/src/main`; they are never committed.

The Gradle wrapper (`gradlew`, `gradlew.bat`, `gradle/wrapper/`) is committed, with the checksum
of its Gradle distribution; library versions are in `gradle/libs.versions.toml`.

## What a build needs

- A JDK 21 and `cargo-ndk`: `just deps-install android`.
- Android Studio, installed separately; it brings the Android SDK. The `dependencies` file does not
  list it.
- The Android NDK, installed through Android Studio: Settings, Languages & Frameworks, Android SDK,
  SDK Tools, "NDK (Side by side)". `cargo-ndk` finds it in the SDK folder.
- SDK Platform 37.2 (Android 17), installed the same way, on the SDK Platforms tab.

`scripts/env.sh`, which every recipe of this folder and `just core bindings` source, sets
`ANDROID_HOME` to Android Studio's SDK folder when it is not set. When `JAVA_HOME` is not set and
the `java` on PATH is not version 21, it sets `JAVA_HOME`, on macOS, to the installed JDK 21 or to
the JDK 21 bundled with Android Studio. It stops with a message naming what is missing: a JDK 21,
the SDK, Platform 37.2 or the NDK. `just deps-check android` counts java as installed when this same
search finds a JDK 21, so the JDK bundled with Android Studio is enough for both.

## Commands

```
just build-android     # the core for Android, its Kotlin bindings, then the debug APK
just android test      # the unit tests of the app
just android lint      # Android lint on both modules
just android run       # install the debug APK on the connected device or running emulator
just android build-release    # the signed release APK; needs the four signing variables below
just android keystore-create  # make the release key, once
just android deploy    # GitHub Actions only: publish the built release APK
```

A local build asks the server at `http://10.0.2.2:8787`, which is how the emulator reaches
`just server dev` on the computer. There is no network security config: the network runs in the
Rust core over its own sockets, which Android's config does not govern. `NEO_SERVER_URL` and `NEO_BUILD_MOMENT` change the address and
the moment shown at the bottom of the screen; `NEO_VERSION_CODE` sets the version code.

## Release key and releases

Every release APK is signed with one permanent key of NeO Gallery's own, because a phone refuses an
update signed with another key. A debug build is signed with Android Studio's debug key and needs
nothing.

`just android keystore-create` makes the key once, with `keytool`, in
`$HOME/.neo-gallery/android-release.jks`, or in `NEO_ANDROID_KEYSTORE_FILE` when that is set: a
PKCS12 store with an RSA 4096 key under the alias `neo-gallery`, valid 100 years. It refuses when
the file exists. `keytool` asks for the password, and once more to read the certificate; to make
the key without a terminal, set `NEO_ANDROID_KEYSTORE_PASSWORD` and `keytool` reads it from there.
In a PKCS12 store the key's password is the store's, so the key password is the same value, and the
script refuses a different `NEO_ANDROID_KEY_PASSWORD`. It prints the certificate's SHA-256 and the
names of what goes into the GitHub environment `android-release`, and no password. Keep a copy of
the file somewhere safe: without it no update can be released.

Into the environment `android-release`, with `gh` (each `gh secret set` without a value asks for it,
so no password goes into the shell's history):

```
base64 < "$HOME/.neo-gallery/android-release.jks" | gh secret set ANDROID_KEYSTORE_BASE64 --env android-release
gh secret set ANDROID_KEYSTORE_PASSWORD --env android-release
gh secret set ANDROID_KEY_PASSWORD --env android-release        # the same password
gh secret set ANDROID_KEY_ALIAS --env android-release --body neo-gallery
gh variable set ANDROID_CERT_SHA256 --env android-release --body "<the SHA-256 it printed>"
```

A release build reads the key from `NEO_ANDROID_KEYSTORE_FILE`, `NEO_ANDROID_KEYSTORE_PASSWORD`,
`NEO_ANDROID_KEY_ALIAS` and `NEO_ANDROID_KEY_PASSWORD`, and stops, naming them, when one is missing.
It runs with no Gradle or Kotlin daemon, so no process that outlives it keeps the passwords.

The GitHub environment `android-release` exists and is limited to the branch `main`; it holds the
four secrets and the variable above. The workflow "Release Android"
(`.github/workflows/release-android.yml`) runs in it and its first step stops any run that is not on
`main`. It writes the key into the run's temporary folder, builds the core and the release APK without the GitHub token, then runs
`just android deploy` with it, and deletes the key, and the signing configuration the Android Gradle
plugin may keep under `app/build/intermediates/`, whether the run passed or failed. Only a runner
killed in the middle of a job, by a crash or a power cut, skips that last step: the key then stays,
protected by its password and readable only by the owner's user, as `neo-android-release.jks` in
the runner's temporary folder until the runner's next job empties it. To remove it at once:
`rm -f github-runner/_work/_temp/neo-android-release.jks`.
`just android deploy` never builds: it refuses outside GitHub Actions, then
`scripts/check-cert.sh` reads the APK's certificate with the newest `apksigner` of the SDK's
build-tools and refuses it unless it matches `NEO_ANDROID_CERT_SHA256`, ignoring case and colons;
then the APK, copied to `NeO-Gallery-<stamp>.apk`, is published by `scripts/release.sh` as the
release `android-<stamp>`.
