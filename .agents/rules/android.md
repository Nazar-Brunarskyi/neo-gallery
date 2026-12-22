---
paths:
  - "apps/android/**"
---

# Android app

Kotlin and Jetpack Compose. Android owns what only Android can do; everything else is the core.

- **Do not reimplement the core in Kotlin.** `[review]` Upload, sync and bucket-layout logic is
  called through the generated bindings. (I-6, I-8)
- **Generated bindings are never edited or committed.** `[check: git status]` Rebuild them with `just core bindings`.
  They live in the module `core-bindings` only; the app depends on it.
- **The screen draws state; a `ViewModel` calls the core.** `[review]` A composable takes the state
  and callbacks and holds no logic. The `ViewModel` reaches the core through an interface such as
  `RandomSource`, so its unit tests run against a fake. (I-8, P-29)
- **No dependency-injection library and no HTTP library.** `[review]` The network is the core's,
  through `neo-ffi`. (P-29)
- **Build values come from the environment.** `[review]` The server's address, the build moment
  and the version code are read in `app/build.gradle.kts` from `NEO_SERVER_URL`,
  `NEO_BUILD_MOMENT` and `NEO_VERSION_CODE`; nothing is typed into the code. (P-27)
- **A direct storage works with no account and no server.** `[review]` Background sync for it must
  not depend on a sign-in session. (I-2)
- **Keys live in the Android Keystore.** `[review]` Never in plain preferences or files.
- **Sync is one-way, phone to storage.** `[review]` Never delete from the storage because a photo
  disappeared from the phone. (D-26)
- **HEIC and RAW get a JPEG viewing copy.** `[review]` Android decodes the photo and the core
  makes the copy at upload. (D-21)
- **The phone's folder.** `[review]` Named after the phone model, or a name the user gives; the
  phone's folder structure is mirrored inside it.

## Done means

`just core bindings`, then `just android lint` and `just android test` pass, and you say whether you ran the app on a device or an emulator.
