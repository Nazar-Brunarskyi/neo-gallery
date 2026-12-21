# Platforms: decisions

Decisions about where the app runs and what it is built with, oldest first. They belong to no single feature. Sources: [the architecture file](../../.agents/ARCHITECTURE.md) and git history.

## D-01: Platforms are macOS and Windows 10+ desktop, Android and the web, with no iOS

Status: decided, 2026-12-19

**Before.** Nothing was built; this is part of the first design.

**Decision.** The app runs as a desktop app on macOS and Windows 10 and later, as an Android app, and as a web version. It is not built for iOS. The alternatives and the reason are not recorded.

**Agreed.** The web version uses the same React code as the desktop app. Windows 7 is not a platform of its own: it is served by the web version only (D-04). The architecture file lists "Not on iOS" among the things the app is not.

**Done.** Commit e391999 created the zones for the desktop, web and Android apps and the account server, each with a `justfile`. The apps themselves are not generated yet.

**Changed.** Nothing yet.

**Outcome.** Nothing yet.

## D-03: The desktop app is built on Tauri

Status: decided, 2026-12-19

**Before.** Nothing was built; this is part of the first design.

**Decision.** The desktop app is built on Tauri, with a Rust back end and a React front end. The alternatives and the reason are not recorded.

**Agreed.** `just desktop build` builds for the system it runs on: the macOS app on macOS, the Windows app on Windows. Invariant I-5, that the wrapper `src-tauri` only forwards calls to the core, is related to it.

**Done.** Commit e391999 created `apps/desktop` with a README and a `justfile`. The app is not generated yet.

**Changed.** Nothing yet.

**Outcome.** Nothing yet.

## D-04: No native Windows 7 build; Windows 7 is served by the web version

Status: decided, 2026-12-19

**Before.** Nothing was built; this is part of the first design.

**Decision.** There is no native build for Windows 7. Windows 7 is served by the web version. The reason recorded is that Tauri and stable Rust both dropped Windows 7. The alternatives are not recorded.

**Agreed.** The web version must run on Windows 7, including a 2010-2011 machine with 2 GB of memory and a dual-core CPU. It is not a priority, but the bar is set from the start. Target browsers are Chrome 109 and Firefox ESR 115, the last ones released for Windows 7; invariant I-11 is related to this. A folder is chosen with `<input type="file" webkitdirectory>` or by drag and drop. Two or three files upload at a time, and long lists are rendered in parts. Related, not part of what was agreed here: the owner deferred thumbnail speed on that machine on 2026-12-19, to be built as if there is no problem (see "Deferred" in the architecture file).

**Done.** Commit e391999 recorded the section "The web version on Windows 7" and invariant I-11 in the architecture file. The web version is not built.

**Changed.** Nothing yet.

**Outcome.** Nothing yet.

## D-05: The Windows desktop app is 64-bit only

Status: decided, 2026-12-19

**Before.** Nothing was built; this is part of the first design.

**Decision.** The Windows desktop app is 64-bit only. The alternatives and the reason are not recorded.

**Agreed.** The platform table of the architecture file reads "Windows 10+, 64-bit only".

**Done.** Nothing yet.

**Changed.** Nothing yet.

**Outcome.** Nothing yet.

## P-01: The Android app is written in Kotlin with Jetpack Compose

Status: proposed, 2026-12-19

**Before.** Nothing was built; this is part of the first design.

**Decision.** The Android app is written in Kotlin with Jetpack Compose. Proposed, not confirmed by the owner. That Android is a native app is decided; the language and the UI toolkit are the proposal. The alternatives and the reason are not recorded.

**Agreed.** Android is a standalone Gradle project. Invariant I-8, that UI code holds no business logic, is related to it. What stays on the phone, such as noticing new photos, background work, permissions and the Keystore, is part of the core proposal P-05 (proposed, P-05).

**Done.** Commit e391999 created `apps/android` with a README and a `justfile`. The app is not generated yet.

**Changed.** Nothing yet.

**Outcome.** Nothing yet.

## P-10: Shared UI is built on Tailwind v3 with eslint-plugin-compat

Status: proposed, 2026-12-19

**Before.** Nothing was built; this is part of the first design.

**Decision.** The shared UI stays within the browser bar of the Windows 7 target (Chrome 109 and Firefox ESR 115) by using Tailwind v3 and adding `eslint-plugin-compat` to the lint. Proposed, not confirmed by the owner. The alternatives are not recorded.

**Agreed.** Invariant I-11 says shared UI runs in Chrome 109 and Firefox ESR 115; it is caught by review for now, and a lint is planned.

**Done.** Nothing yet.

**Changed.** Nothing yet.

**Outcome.** Nothing yet.

## D-23: The desktop app supports macOS 15 and later

Status: decided, 2026-12-20

**Before.** The architecture file at e391999 listed the platform as "macOS" with no minimum version. Open question 3 asked for the minimum macOS version and said it sets the version of Safari's engine that runs the desktop UI on macOS.

**Decision.** The desktop app supports macOS 15 and later. The alternatives and the reason are not recorded. Context, not a reason: the minimum version sets the version of Safari's engine that runs the desktop UI on macOS.

**Agreed.** The platform table reads "macOS 15 and later".

**Done.** Commit 217fcdc changed the platform row and removed open question 3.

**Changed.** The architecture file states a minimum macOS version instead of an open question.

**Outcome.** Nothing yet.

## D-24: No app signing for now

Status: decided, 2026-12-20

**Before.** The architecture file at e391999 listed this as open question 4: macOS needs an Apple Developer account if other people install the app.

**Decision.** The apps are not signed for now. The alternatives and the reason are not recorded. The log row notes that only the owner installs the apps.

**Agreed.** The decision is to be revisited before an app is given to anyone else.

**Done.** Commit 217fcdc added the "Signing" item under Tooling in the architecture file and removed open question 4.

**Changed.** The architecture file states the position instead of an open question. 2026-12-21: the owner decided the release channels: the desktop app (D-37) and the Android app (D-38) are released through GitHub Releases and update themselves. The keys are proposed (P-16): one permanent Android signing key, because a phone refuses an update signed with another key, and a key of the Tauri updater's own. The desktop app stays unsigned for the operating system.

**Outcome.** Nothing yet.
