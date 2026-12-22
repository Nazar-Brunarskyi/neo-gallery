# Core: decisions

Decisions about the shared Rust core that belong to no single feature, oldest first. Sources: [the architecture file](../../.agents/ARCHITECTURE.md) and git history.

## D-08: One Rust core serves every client

Status: decided, 2026-12-19

**Before.** Nothing was built; this is part of the first design.

**Decision.** All clients share one Rust core: it is used directly on desktop, through UniFFI on Android, and as WebAssembly on the web. The alternatives and the reason are not recorded.

**Agreed.** A package cannot be named `core`, because that is the name of Rust's built-in library. Related invariants: the core knows no platform (I-3), it always builds for `wasm32-unknown-unknown` (I-4), wrappers only forward calls to it (I-5), the bucket layout is defined in it only (I-6), and it exchanges only `neo-api` types with the server (I-7).

**Done.** Commit e391999 created the crates `neo-core`, `neo-ffi`, `neo-wasm` and `neo-api` as empty stubs with no external dependencies, and the recipe that checks the core builds for the browser.

**Changed.** Nothing yet.

**Outcome.** Nothing yet.

## P-05: What the core contains

Status: proposed, 2026-12-19

**Before.** Nothing was built; this is part of the first design.

**Decision.** The core holds these parts: storages, account, S3 access, viewing, bucket layout, sync and thumbnails. Proposed, not confirmed by the owner. The alternatives and the reason are not recorded.

**Agreed.** Nothing beyond the proposal itself, which is followed but not treated as settled. Its content: storages (the list of connected storages of both kinds, refreshing temporary keys, removing account storages on sign-out); account (sign-in, the session, fetching the account's storages and keys); S3 access (listing, upload in parts that can resume after an interruption, download); viewing (a short-lived signed link to a file); bucket layout (where folders live, how the phone's folder is named, the reserved `.neo/` folder); sync (comparing local files with the bucket, the queue, retries, local state); thumbnails (scaling a photo or a video frame down to a small JPEG and uploading it next to the file). Everything else stays on the platform: on Android noticing new photos, background work, permissions, the phone's model name, access to files and the Keystore; on desktop the folder picker, drag and drop and the system key storage; on every client the screens, the video player and taking one frame of a video.

**Done.** Nothing yet. The core is an empty stub.

**Changed.** Nothing yet.

**Outcome.** Nothing yet.

## P-26: The server is reached through the core, by a network trait each wrapper implements with an HTTP client, and the types are generated with ts-rs

Status: proposed, 2026-12-21
Spec: "App skeletons: one button through the core on web, desktop and Android, and a deploy for each: design", `2026-12-21-app-skeletons-and-deploys.md`, kept out of git by D-31

**Before.** The architecture file at 95161c3 said, in I-3: "The core knows no platform. Network, files, key storage and local state reach it through traits the platform implements."; in I-5: "Wrappers (`src-tauri`, `neo-ffi`, `neo-wasm`) only forward calls to the core."; and under "The platform interface": "The TypeScript types of the core's data are generated from Rust by one generator for both implementations; `wasm-bindgen` makes only the web's function glue. The interface itself is written in `packages/platform`. (D-53) `[decided]`" D-53 left the generator to be chosen when the first call is built. The crates were empty stubs with no external dependencies.

**Decision.** Two calls of the author, approved with the spec, which the owner may overturn. (b) The call goes through `neo-core` on every client, and the network reaches the core through a trait that each wrapper implements. Two approaches were weighed. A, through the core: the screen calls the platform interface, the wrapper forwards to `neo-core`, and the core asks the server through a network trait; more to build now: the trait, three wrappers, the generated types. B, straight from the UI: `fetch` in React and an HTTP call in Kotlin; a day less work, and it breaks I-8 and I-9 and leaves the core and the wrappers as empty as they are. A was chosen, because it is what the architecture already decides (D-08, D-51, I-3, I-5, I-8, I-9), and a button that calls the Lambda from TypeScript or Kotlin would prove nothing about the path the product uses. (n) The Rust-to-TypeScript generator of D-53 is `ts-rs`. The reason: it is a derive on the Rust type and runs on stable Rust with no runtime; `specta` would also generate the calls, which D-53 keeps hand-written. The generated types are not committed; a recipe `just core types` writes them into `packages/platform`.

**Agreed.** The network trait has one operation, an HTTP `GET` that returns a status and a body, or a network error. The core object is built from the server's address and an implementation of the trait; its one call, `random_number`, asks `GET /random`, reads `RandomNumber`, and refuses a value outside 1 to 100. Its error has three kinds, the same on every client: the network failed, the server answered with an error status, the answer was not understood; each carries a short English message. `RandomNumber { value: u8 }` and the path are in `neo-api`, which the server and the core both use (I-7). The trait is implemented in each wrapper, never in the core: `src-tauri` and `neo-ffi` with a Rust HTTP client over rustls, with bundled root certificates on Android, and `neo-wasm` with the browser's `fetch`. `neo-wasm` exposes the core object and an async `randomNumber`, handing data over in the JSON form of D-56; `src-tauri` exposes one command; `neo-ffi` exposes the object with a `suspend` function through UniFFI, mirrors `RandomNumber` and the error as its own UniFFI types and only converts, so the core takes no UniFFI dependency. `just core types` writes into a git-ignored folder of `packages/platform`, and the recipes that lint, test or build TypeScript run it first. The names of the trait, the core object and the error, and the HTTP crates of the wrappers, are left to the builder.

**Done.** 2026-12-21: `neo-core` has the trait `HttpClient`, the object `Core` with `random_number`, and `CoreError` with its three kinds, with the cargo feature `ts` that generates the types with `ts-rs`. `neo-wasm` has the class `NeoCore` with `randomNumber`, over `reqwest`, which is the browser's `fetch` on `wasm32`, and `just core types` writes `RandomNumber.ts`, `CoreError.ts` and `CoreErrorKind.ts` into `packages/platform/src/core-types/`. `src-tauri` and `neo-ffi` are not built yet.

2026-12-21: `neo-ffi` has the UniFFI object `NeoCore` with a `suspend` `randomNumber`, the records and the error `CoreException` (cases `Network`, `Server`, `BadAnswer`) in the Kotlin package `com.neogallery.core`, over `reqwest` with rustls and bundled root certificates. The generator binary `uniffi-bindgen` is in the crate. `just core bindings` was not run: `cargo-ndk` and the Android NDK are not installed. `src-tauri` is not built yet.

2026-12-21: the TLS of `neo-ffi` is rustls with the ring provider and bundled root certificates (`webpki-roots`), set on the client without a process-wide provider. The Android cross-build (`just core bindings`) is not verified yet, because `cargo-ndk` and the NDK are missing.

2026-12-21: `src-tauri` (the crate `neo-desktop`) holds a `Core` over `reqwest` with rustls, the ring provider and bundled root certificates, in Tauri's state, and exposes the command `random_number`, which returns the core's `RandomNumber` or its `CoreError` unchanged, by Task 14 of the plan `2026-12-21-app-skeletons-and-deploys.md`. Its tests run the command against a `Core` with a fake `HttpClient`. The Android app is not built yet.

2026-12-22: `just core bindings` builds `neo-ffi` for Android with `cargo-ndk` and generates its Kotlin, and the Android app calls `NeoCore` through them, by Task 16 of the plan `2026-12-21-app-skeletons-and-deploys.md`.

**Changed.** 2026-12-22: the error of `neo-ffi` is a flat UniFFI error: in Kotlin each kind is a `CoreException` whose `message` is the core's message, read from `Display`. With fields, UniFFI 0.33 gives each Kotlin case a property `message` beside `Throwable.message`, which does not compile. `crates/core-ffi/uniffi.toml` asks for Android code that runs from Android 8.0 (`android`, `java_8_compatible`): without them the bindings call `Reference.reachabilityFence`, which needs Android 9, on every call. By Task 16 of the plan `2026-12-21-app-skeletons-and-deploys.md`.

2026-12-22: the HTTP clients of `neo-ffi` and `src-tauri` carry two timeouts, the same in both: 10 seconds to open the connection and 30 seconds for the whole request. Without them a stalled network never ended the request, and the desktop and Android screens stayed on "Asking the server…" forever; a request that times out fails, and the core reports it as a network error. A test in each crate sends a request to a local socket that never answers and gets the network error. By the final review of the plan `2026-12-21-app-skeletons-and-deploys.md`.

**Outcome.** Nothing yet.
