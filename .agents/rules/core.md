---
paths:
  - "crates/core/**"
  - "crates/api/**"
---

# The Rust core

`neo-core` holds all shared logic and serves three clients at once: desktop directly, Android
through UniFFI, the web through WebAssembly. Invariant ids refer to
[ARCHITECTURE.md](../ARCHITECTURE.md#invariants).

Each rule names what catches a violation: `[check: <command>]`, or `[review]` when only a reader can.

- **No platform in the core.** `[review]` No Tauri, Android, UniFFI or browser API. Network, files,
  key storage and local state reach the core through traits the platform implements. (I-3)
- **The core builds for the browser.** `[check: just core check-wasm]` Add a dependency only if it
  works on `wasm32-unknown-unknown`. Threads, `std::fs`, native C libraries and full async runtimes do not. (I-4)
- **The bucket layout lives here and nowhere else.** `[review]` No other crate, and no Kotlin or
  TypeScript, builds a bucket path. A layout change must keep existing buckets readable. (I-6)
- **Server types come from `neo-api`.** `[check: the compiler]` Do not redefine a request or response in the core. (I-7)
- **A direct storage needs no server.** `[review]` Nothing on the direct-connection path may call the account server. (I-2)
- **Keys from an account are temporary.** `[review]` Never write them to long-lived storage; drop them on sign-out. (I-12)
- **Data passed out fits JSON on every client.** `[review]` A 64-bit integer stays within
  ±(2^53 − 1) and its generated TypeScript type is `number`, and a map has string keys. The web
  refuses anything else. (D-53, D-56)
- **New public function, three wrappers.** `[review]` Expose it through `src-tauri`, `neo-ffi` and
  `neo-wasm`, or say in a comment why one client must not have it.

For the step-by-step procedure use the skill [changing-rust-core](../skills/changing-rust-core/SKILL.md).

## Done means

`just core lint`, `just core check-wasm` and `just core test` pass, and their output is in your report.
