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
