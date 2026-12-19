# Android app

A native app in Kotlin and Jetpack Compose. Not generated yet.

Create the project in Android Studio (the Empty Activity template with Compose) in this folder. Keep the `justfile`. Android Studio is installed separately: the `dependencies` file lists only the JDK and `cargo-ndk`.

The core is used through generated Kotlin bindings: `just build-android` builds the core for Android first, then runs Gradle.
