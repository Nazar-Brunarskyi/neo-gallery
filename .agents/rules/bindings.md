---
paths:
  - "crates/core-ffi/**"
  - "crates/core-wasm/**"
  - "apps/desktop/src-tauri/**"
---

# Wrappers

`neo-ffi` (Kotlin, through UniFFI), `neo-wasm` (the browser) and `src-tauri` (the desktop shell)
are three entrances to the same core.

- **Wrappers only forward.** `[review]` No branching on business rules, no bucket paths, no retry
  logic. If you need a decision here, it belongs in `neo-core`. (I-5)
- **Same surface for every client.** `[review]` A function added to one wrapper is added to the
  others in the same change, unless a comment says why not.
- **Generated code is never edited or committed.** `[check: git status]` Kotlin bindings, `.so`
  files and the WebAssembly package are rebuilt by `just core bindings` and `just core wasm`; they are in `.gitignore`.
- **The platform implements the core's traits here.** `[review]` Key storage, files and network
  for one client are wired in its wrapper or its app, never in the core.
- **File bytes never cross the Tauri IPC.** `[review]` A command takes a file's path, and
  `src-tauri` opens the path and reads the file, implementing the core's file trait (I-3). No command takes or returns the
  contents of a user's file. On the web `neo-wasm` implements the same trait over a browser `File`
  and reads it in parts. (D-52)
- **`neo-wasm` hands data to JavaScript with `Serializer::json_compatible()`.** `[review]` The
  serializer's default gives `undefined` and `Map`, which the generated types do not describe. Binary
  data does not go through this path. (D-56)

## Done means

`just core lint` and `just core test` pass. If you changed `neo-wasm`, `just core check-wasm` passes too.
