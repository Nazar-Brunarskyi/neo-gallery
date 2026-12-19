---
paths:
  - "apps/android/**"
---

# Android app

Kotlin and Jetpack Compose. Android owns what only Android can do; everything else is the core.

- **Do not reimplement the core in Kotlin.** `[review]` Upload, sync and bucket-layout logic is
  called through the generated bindings. (I-6, I-8)
- **Generated bindings are never edited or committed.** `[check: git status]` Rebuild them with `just core bindings`.
- **A direct storage works with no account and no server.** `[review]` Background sync for it must
  not depend on a sign-in session. (I-2)
- **Keys live in the Android Keystore.** `[review]` Never in plain preferences or files.
- **Sync is one-way, phone to storage.** `[review]` Do not delete from the storage when a photo
  disappears from the phone. This is a proposal (P-08), so ask before relying on the opposite.
- **The phone's folder.** `[review]` Named after the phone model, or a name the user gives; the
  phone's folder structure is mirrored inside it.

## Done means

`just android lint` and `just android test` pass, and you say whether you ran the app on a device or an emulator.
