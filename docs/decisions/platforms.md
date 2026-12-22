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

2026-12-21: the macOS bundle carries an ad-hoc signature, the identity `-`, with no certificate, no Apple account and no notarisation; the owner confirmed that this is within this decision (D-67).

**Outcome.** Nothing yet.

## D-51: One shared React UI reaches the core through one platform interface with a Tauri and a web implementation

Status: decided, 2026-12-21

**Before.** The architecture file at 1bc753f listed `packages/platform` as the "what the platform can do" interface with Tauri and web implementations, and I-9 said React code reaches the platform only through it. How the two clients are told apart was not written down, and no code existed.

**Decision.** The screens in `packages/ui` are one set for desktop and web. They call one TypeScript interface in `packages/platform`, which has two implementations: Tauri, which calls `src-tauri` through `invoke`, and web, which calls `neo-wasm`; both end in `neo-core`. Each app picks its implementation once, in its entry file. Not chosen: shared views with separate logic components written for each app, because that logic would be nearly the same twice and the business logic lives in the core anyway (I-8). The reason: the difference between the clients sits in one package, and the screens do not know where they run.

**Agreed.** A screen never asks which platform it runs on; what a platform cannot do, such as a native folder picker, long-lived keys or HEIC decoding on the web, the interface reports as a capability. The web build carries no Tauri code and the desktop build carries no WebAssembly. The interface's methods are written together with the first feature that needs them, not ahead of it.

**Done.** 2026-12-21: recorded in the architecture file, section "The platform interface", in commit e10459d, with the review fixes in 063f84e. The rule that only an app's entry file picks the implementation is in `.agents/rules/ui.md`, in commit a8b9318 with the fix 02e6672. `packages/platform` is not created yet.

**Changed.** 2026-12-21: the owner confirmed that the desktop app carries its UI inside the bundle and calls the core natively, and does not load the deployed web version: decision 6 of the spec "App skeletons: one button through the core on web, desktop and Android, and a deploy for each: design", `2026-12-21-app-skeletons-and-deploys.md`, kept out of git by D-31.

**Outcome.** Nothing yet.

## D-52: On desktop a local file reaches the core by its path

Status: decided, 2026-12-21

**Before.** The architecture file at 1bc753f said, in I-3, that files reach the core through traits the platform implements. It did not say what the desktop app hands over for a local file.

**Decision.** The desktop implementation of the platform interface hands over a file's path. `src-tauri`, which implements the core's file trait (I-3), opens the path and reads the file from disk for the core. File bytes never cross the Tauri IPC. Not chosen: sending the bytes through `invoke`, which is slow for large videos. On the web, `neo-wasm` implements the same trait over a browser `File` and reads it in parts. The interface passes a local file as one opaque type that each implementation defines.

**Agreed.** The screens pass a local file on without looking inside it. The core itself opens no path and touches no browser object: it reads only through the trait (I-3).

**Done.** 2026-12-21: recorded in the architecture file in commits e10459d and 063f84e. The rule for `src-tauri` is in `.agents/rules/bindings.md`, in commit a8b9318 with the fix 02e6672.

2026-12-21: the web half, `neo-wasm` reading a browser `File` in parts, is added to `bindings.md`, and the opaque file type to `.agents/rules/ui.md` and the upload feature, in commit bd08e27, the documentation sync of 20 and 21 December.

**Changed.** Nothing yet.

**Outcome.** Nothing yet.

## D-53: The TypeScript types of the core's data are generated from Rust

Status: decided, 2026-12-21

**Before.** The architecture file at 1bc753f did not say where the TypeScript types of the data the core returns come from.

**Decision.** They are generated from the Rust types by one Rust-to-TypeScript generator, which serves both implementations; `wasm-bindgen` makes only the glue for the web's function calls, because it gives no TypeScript type for plain data. Not chosen: writing them by hand in `packages/platform`, because they could drift from Rust; and a generator per implementation, because the same Rust type would then get two TypeScript shapes, for example `null` against `undefined` for a missing value. The reason: both implementations then match the core and each other.

**Agreed.** The interface itself, the signatures of the platform calls, is written in `packages/platform`, which owns it; only the data types are generated. Which generator, for example `ts-rs` or `specta`, is chosen when the first call is built.

**Done.** 2026-12-21: recorded in the architecture file in commits e10459d and 063f84e. The rule is added to `.agents/rules/ui.md`, `.agents/rules/core.md` cites it, and the skill `changing-rust-core` names it, in commit bd08e27, the documentation sync of 20 and 21 December. No generator was chosen then.

**Done.** 2026-12-21: the generator is `ts-rs`, run by the recipe `just core types`, which writes the types into a git-ignored folder of `packages/platform`.

**Changed.** Nothing yet.

**Outcome.** Nothing yet.

## D-54: On the web the core runs in the main thread and thumbnails are made in a Web Worker

Status: decided, 2026-12-21

**Before.** The architecture file at 1bc753f said that on the web thumbnails are made one at a time, in the background, after the file has uploaded. Where the WebAssembly core runs was not written down.

**Decision.** The WebAssembly core runs in the page's main thread, and making thumbnails, the heavy work, runs in a Web Worker so the screen does not stall. Not chosen: the whole core in a Worker from the start, which needs messaging for every call; and everything in the main thread, which stalls the screen while a thumbnail is made. The reason: the simplest arrangement that keeps the screen responsive.

**Agreed.** Network calls stay in the main thread, because they wait without using the processor. More work moves into a Worker only when it is shown to stall the screen. A Worker has no video element, so the frame of a video is taken in the main thread and handed to the Worker. The Worker loads its own copy of the WebAssembly core, which counts against the 2 GB the web version must fit in. The core still decides which thumbnail is made and when (I-8); the Worker is only where its thumbnail code runs.

**Done.** 2026-12-21: recorded in the architecture file in commit e10459d; the review fixes in 063f84e also put the web thumbnails of P-06 and of the thumbnails feature in a Web Worker. The rule is added to `.agents/rules/ui.md` in commit bd08e27, the documentation sync of 20 and 21 December.

**Changed.** Nothing yet.

**Outcome.** Nothing yet.

## D-56: The web passes the core's data to JavaScript in the same JSON form as Tauri

Status: decided, 2026-12-21

**Before.** D-53 said the TypeScript types of the core's data are generated from Rust by one generator for both implementations. Tauri passes a command's result as JSON. How `neo-wasm` turns the same data into JavaScript was not written down.

**Decision.** `neo-wasm` turns the core's data into JavaScript in the same shape as Tauri's JSON: with `serde-wasm-bindgen` that is `Serializer::json_compatible()`. A missing value is then `null` and a map is a plain object on both clients. Not chosen: the serializer's default, which gives `undefined` for a missing value and a JavaScript `Map` for a map, so the one set of generated types would be wrong on the web. The reason: one generated type has to describe what both implementations really return.

**Agreed.** A 64-bit integer, such as a file size or a time, crosses as a JavaScript `number`, and the generator is set to emit `number` for it; a value outside JavaScript's safe integer range, ±(2^53 − 1), is an error on the web, so the core does not pass one out. A map the core passes out has string keys, because the web refuses any other key where JSON would turn it into a string. Binary data does not go through this path: in this form bytes become an array of numbers, and file bytes already stay off it (D-52).

**Done.** 2026-12-21: recorded in the architecture file in commit ad359ad, with the review fix in 5f908b1. The rule for `neo-wasm` is in `.agents/rules/bindings.md`, in commit a8b9318 with the fix 02e6672, and the rule for the data the core passes out in `.agents/rules/core.md`, in 02e6672. The skill `changing-rust-core` names it since commit bd08e27, the documentation sync of 20 and 21 December.

**Changed.** Nothing yet.

**Outcome.** Nothing yet.

## D-59: The first apps are skeletons with one button that asks the server for a random number

Status: decided, 2026-12-21
Spec: "App skeletons: one button through the core on web, desktop and Android, and a deploy for each: design", `2026-12-21-app-skeletons-and-deploys.md`, kept out of git by D-31

**Before.** The architecture file at 95161c3 said: "The desktop, web and Android apps are not generated yet." Of the account server it said that it "does three things and only these": it signs a user in, remembers which storages are attached to an account, and issues keys to a storage that last one hour. The server answered `GET /health` and nothing else.

**Decision.** The owner decided on 2026-12-21 that the web version, the desktop app (Tauri, macOS for now) and the Android app are built now, as apps with no functionality but one button, and that the button calls the Lambda, which returns a random number from 1 to 100. The reason, as the approved spec states it: the point is the path, not the number; one press runs through every layer the product will use, screen, platform interface, wrapper, `neo-core`, the network, the Lambda and back, so that every later feature is added to a path already proven in three shipped apps. The alternatives are not recorded.

**Agreed.** The owner chose the three apps and the one button that asks the Lambda. Two calls of the author, approved with the spec, which the owner may overturn. (c) The endpoint is `GET /random`, answering JSON `{"value": 42}`, a number uniform over 1 to 100 inclusive. It is scaffolding, like `/health`: the one stated exception to the server doing three things and nothing else, with an end, since it goes when the first real feature replaces it. (s) The screens are in English, because everything in the repository is, no language of the UI is decided, and a skeleton is not where to decide it. How the button reaches the server is P-26, and how a client learns the server's address P-27. The skeletons carry no product behaviour, so no feature file describes them. No Windows build of the desktop app is made: a Mac cannot build its installer, and where it is built is a question for a spec of its own.

**Done.** 2026-12-21: the server answers `GET /random` and `neo-api` holds `RandomNumber`; the server stack outputs the function URL as `ServerUrl`.

**Changed.** Nothing yet.

**Outcome.** Nothing yet.

## D-60: The React UI uses shadcn

Status: decided, 2026-12-21
Spec: "App skeletons: one button through the core on web, desktop and Android, and a deploy for each: design", `2026-12-21-app-skeletons-and-deploys.md`, kept out of git by D-31

**Before.** The architecture file at 95161c3 said, under "The web version on Windows 7": "Shared UI stays within that bar: Tailwind v3, and `eslint-plugin-compat` in the lint. `[proposed]`" It named no component library, and no React code existed.

**Decision.** The owner decided on 2026-12-21 that the React UI uses shadcn. The alternatives and the reason are not recorded.

**Agreed.** The owner chose shadcn only. How it is used, in its Tailwind v3 form and in a folder of its own in `packages/ui`, is the author's (P-28), which the owner may overturn. The shared UI still runs in Chrome 109 and Firefox ESR 115 (I-11).

**Done.** 2026-12-21: `packages/ui` holds the shadcn `Button` and the theme in Tailwind v3 form, used by the random number screen, by Task 9 of the plan `2026-12-21-app-skeletons-and-deploys.md`.

**Changed.** Nothing yet.

**Outcome.** Nothing yet.

## D-64: The apps are identified as com.neogallery.app on Android and com.neogallery.desktop on macOS

Status: decided, 2026-12-21
Spec: "App skeletons: one button through the core on web, desktop and Android, and a deploy for each: design", `2026-12-21-app-skeletons-and-deploys.md`, kept out of git by D-31

**Before.** The architecture file at 95161c3 named no identifier for either app. The desktop and Android apps were not generated yet.

**Decision.** The owner decided on 2026-12-21, answering yes to question 1 of the spec, that the Android app is identified as `com.neogallery.app` and the macOS app as `com.neogallery.desktop`. The spec gives why it asked: an identifier cannot change after the first install without a reinstall, and self-update is tied to it. The alternatives are not recorded.

**Agreed.** The owner chose the two identifiers. The rest is the author's, from the plan "App Skeletons and Deploys Implementation Plan", `2026-12-21-app-skeletons-and-deploys.md`, kept out of git by D-31, which the owner may overturn: on Android `com.neogallery.app` is both the `applicationId` and the namespace, and the Kotlin bindings of the core are in the package `com.neogallery.core`; on macOS `com.neogallery.desktop` is the Tauri identifier; the app's name is "NeO Gallery".

**Done.** 2026-12-21: the macOS app is identified as `com.neogallery.desktop` in `apps/desktop/src-tauri/tauri.conf.json`, with the product name "NeO Gallery", by Task 14 of the plan `2026-12-21-app-skeletons-and-deploys.md`. The Android identifier is not done yet.

2026-12-22: the Android app is identified as `com.neogallery.app`, both its `applicationId` and its namespace, in `apps/android/app/build.gradle.kts`, with the name "NeO Gallery"; the Kotlin bindings of the core are in the package `com.neogallery.core`, by Task 16 of the plan `2026-12-21-app-skeletons-and-deploys.md`.

**Changed.** Nothing yet.

**Outcome.** Nothing yet.

## D-67: The macOS bundle carries an ad-hoc signature, within D-24

Status: decided, 2026-12-21
Spec: "App skeletons: one button through the core on web, desktop and Android, and a deploy for each: design", `2026-12-21-app-skeletons-and-deploys.md`, kept out of git by D-31

**Before.** The architecture file at 95161c3 said, under "Tooling": "**Signing.** No operating-system signing of the desktop app for now: only the owner installs the apps. Revisit before giving an app to anyone else. (D-24) `[decided]`" and, under "Releases": "**Keys.** The desktop app stays unsigned for the operating system. (D-24) `[decided]`". The desktop app was not generated yet.

**Decision.** The owner decided on 2026-12-21, answering yes to question 6 of the spec, that the macOS bundle carries an ad-hoc signature, the identity `-`: no certificate, no Apple account, no notarisation; and that this is within D-24. The reason, the author's call v: Apple silicon runs no code without at least that, and a downloaded bundle without it is reported as damaged with no way to open it. No other approach is recorded.

**Agreed.** D-24 stands: the app is not signed with a certificate for the operating system, and the question is revisited before an app is given to anyone else. The first opening of a downloaded bundle needs "Open Anyway" in the system settings. The bundle is built for Apple silicon only (P-30).

**Done.** 2026-12-21: `tauri.conf.json` sets the signing identity `-` and the bundle targets `app` and `dmg`; a built `.app` reports `Signature=adhoc` in `codesign`, by Task 14 of the plan `2026-12-21-app-skeletons-and-deploys.md`. The bundle is for Apple silicon only; no certificate and no notarisation.

**Changed.** Nothing yet.

**Outcome.** Nothing yet.

## P-27: A client learns the server's address and its build moment at build time, and the server sets the cross-origin header itself

Status: proposed, 2026-12-21
Spec: "App skeletons: one button through the core on web, desktop and Android, and a deploy for each: design", `2026-12-21-app-skeletons-and-deploys.md`, kept out of git by D-31

**Before.** The architecture file at 95161c3 said nothing about how a client learns the server's address or the moment it was built. The server answered only `GET /health`, behind a public function URL (P-14). D-43 said that the app shows the owner the date of its release.

**Decision.** Two calls of the author, approved with the spec, which the owner may overturn. (i) Each client learns the server's address at build time from `NEO_SERVER_URL`: a GitHub repository variable in the workflows, a line of `.env` on the machine. The reason: the function URL is public in every shipped app, so it is no secret, and a release workflow then needs no AWS key to look it up. Three approaches were weighed. A, a build-time value. B, looked up at build time from the server stack's output, for which the release workflows would need the deployer's keys. C, through CloudFront, which would route `/api/*` to the Lambda: the web needs no address and no cross-origin rule, but the desktop and Android apps still need one baked in. A was chosen. (j) The server itself answers `GET /random` with `Access-Control-Allow-Origin: *`, without credentials, and the function URL's own cross-origin setting stays off. The reason: only the browser needs it, and it then works the same against `just server dev` and against the Lambda; the endpoint is public and holds nothing. No other approach is recorded for (j).

**Agreed.** The cross-origin rule is narrowed when sign-in arrives. The moment a client is built reaches the UI as a build-time value, like the address; the line at the bottom of the screen names the client and that moment in Kyiv time, or says that it is a dev build when there is no moment. On desktop `src-tauri` reads `NEO_SERVER_URL` when it is compiled, so the address never passes through the UI; on Android the address and the moment are build-config values. The server stack gains an output with the function URL, so the log of "Deploy server" shows the value for `NEO_SERVER_URL`.

**Done.** 2026-12-21: the web version reads `NEO_SERVER_URL` and `NEO_BUILD_MOMENT` at build time, through `vite.config.ts` (the default address is `http://127.0.0.1:8787`, the default moment is empty), by Task 10 of the plan `2026-12-21-app-skeletons-and-deploys.md`. The desktop and Android parts are not done yet.

2026-12-21: the desktop app reads `NEO_SERVER_URL` in `apps/desktop/src-tauri/build.rs` when the crate is compiled (default `http://127.0.0.1:8787`, re-run when it changes) and `NEO_BUILD_MOMENT` through `apps/desktop/vite.config.ts` (default empty), by Task 14 of the plan `2026-12-21-app-skeletons-and-deploys.md`. The Android part is not done yet.

2026-12-22: the Android app reads `NEO_SERVER_URL` (default `http://10.0.2.2:8787`, the emulator's address of the machine it runs on) and `NEO_BUILD_MOMENT` (default empty) in `apps/android/app/build.gradle.kts` into the build-config values `SERVER_URL` and `BUILD_MOMENT`; an empty variable counts as unset. `NEO_VERSION_CODE` (default `1`) is the version code and the moment the version name (default `dev`), by Task 16 of the plan `2026-12-21-app-skeletons-and-deploys.md`.

**Changed.** 2026-12-21: the server sets `Access-Control-Allow-Origin: *` on every response of its router, by a layer in `apps/server/src/app.rs`, not on `GET /random` alone: otherwise a 404, 405 or 5xx reads in a browser as a network error. An error AWS Lambda answers itself, such as a 502, still has no header.

**Outcome.** Nothing yet.

## P-29: The Android app is Compose with Material 3 and a ViewModel, with no dependency-injection and no HTTP library, from Android 8.0

Status: proposed, 2026-12-21
Spec: "App skeletons: one button through the core on web, desktop and Android, and a deploy for each: design", `2026-12-21-app-skeletons-and-deploys.md`, kept out of git by D-31

**Before.** The architecture file at 95161c3 listed `apps/android` as "Kotlin + Jetpack Compose, a standalone Gradle project", which is P-01, still proposed. It named no component set, no minimum Android version and no processor architecture. The Android app was not generated yet.

**Decision.** The owner left the Android library to the author on 2026-12-21 (decision 4 of the spec). Two calls of the author, approved with the spec, which the owner may overturn. (o) The Android UI is Jetpack Compose with Material 3, with a `ViewModel` and coroutines, and nothing else: no dependency-injection library and no Kotlin HTTP library. The reason given: Material 3 is Compose's standard component set, the counterpart of shadcn here, and the network is the Rust wrapper's, so Kotlin needs no HTTP client. (t) `minSdk` is 26 (Android 8.0), and the app is built for `arm64-v8a` and `x86_64`. The reason: that covers the phones in use and the emulator, and `crates/justfile` already builds these two. No other approach is recorded.

**Agreed.** Android is a Gradle project in Kotlin with a module `app` and a module `core-bindings`, which holds the generated Kotlin and the native libraries, neither committed. It has one activity, one Compose screen with the same four states and the same bottom line as the React screen, and one `ViewModel` that calls the core (I-8). `rust-toolchain.toml` gains the two Android targets.

**Done.** 2026-12-22: `apps/android` is a Gradle project with the modules `app` and `core-bindings`, the Gradle wrapper committed. The app is Compose with Material 3, one activity, one screen with the four states and the bottom line, and `RandomViewModel` over a `RandomSource`, which is the core in the app and a fake in its unit tests; `minSdk` 26, compiled against Android 17 with its minor release 37.2 (the Compose libraries need 37.1 or later) and targeting 37, for `arm64-v8a` and `x86_64`. No dependency-injection library and no HTTP library: the network is `neo-ffi`'s. By Task 16 of the plan `2026-12-21-app-skeletons-and-deploys.md`.

**Changed.** Nothing yet.

**Outcome.** Nothing yet.
