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
the JDK 21 bundled with Android Studio. It stops with a message naming what is missing: the SDK,
Platform 37.2, the NDK or a JDK 21.

## Commands

```
just build-android     # the core for Android, its Kotlin bindings, then the debug APK
just android test      # the unit tests of the app
just android lint      # Android lint on both modules
just android run       # install the debug APK on the connected device or running emulator
```

A local build asks the server at `http://10.0.2.2:8787`, which is how the emulator reaches
`just server dev` on the computer. There is no network security config: the network runs in the
Rust core over its own sockets, which Android's config does not govern. `NEO_SERVER_URL` and `NEO_BUILD_MOMENT` change the address and
the moment shown at the bottom of the screen; `NEO_VERSION_CODE` sets the version code.
