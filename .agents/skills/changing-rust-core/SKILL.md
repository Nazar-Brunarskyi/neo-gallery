---
name: changing-rust-core
description: Use when adding or changing code or dependencies under crates/ (neo-core, neo-ffi, neo-wasm, neo-api), when deciding whether logic belongs in the core or in a platform, or when a wasm32 build of the core fails.
---

# Changing the Rust core

The constraints are in [.agents/rules/core.md](../../rules/core.md) and
[.agents/rules/bindings.md](../../rules/bindings.md). This skill is the procedure.

One core serves three clients: desktop calls it directly, Android through UniFFI, the web
through WebAssembly. A change that works for one and breaks another is not done.

## Where does the code go

| The code... | Goes to |
|---|---|
| decides what to upload, where it lives in the bucket, what a storage is | `crates/core` |
| reads a file, opens a socket, stores a key, keeps local state | a trait in `crates/core`, implemented by each platform |
| turns a core call into a Tauri command, a Kotlin function or a JS function | `src-tauri`, `crates/core-ffi`, `crates/core-wasm` |
| is a request or response of the account server | `crates/api` |
| draws something or reacts to a tap | the platform's UI, not Rust |

## Steps

1. Put the logic in `crates/core`. If it needs the outside world, add or extend a trait instead
   of calling the outside world.
2. Before adding a dependency to `crates/core`, confirm it builds for `wasm32-unknown-unknown`.
   Threads, `std::fs`, native C libraries and full async runtimes do not.
3. Expose a new public function through all three wrappers. If one client must not have it,
   say why in a comment at the function. Data it passes out follows the rule "Data passed out
   fits JSON on every client" in `.agents/rules/core.md` (D-53, D-56).
4. If you changed the bucket layout, existing buckets must still be readable. Record the change
   with the skill `recording-architecture-decisions`.
5. Run, and report the output of:

```
just core lint
just core check-wasm
just core test
```

## Common mistakes

- Adding a convenient crate that pulls in threads or the file system: `check-wasm` fails later, far from the cause.
- Putting a small rule in a wrapper "because only Android needs it". The other clients need it next month.
- Building a bucket path in Kotlin or TypeScript. Only the core knows the layout.
- Passing out data that breaks the JSON rule in `core.md`: it works on desktop and Android and
  fails on the web (D-56).
- Editing generated bindings. They are rebuilt by `just core bindings` and `just core wasm`.
