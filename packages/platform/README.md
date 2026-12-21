# packages/platform

`@neo/platform`: the "what the platform can do" interface, through which the React screens reach
the Rust core, and its two implementations: one for the browser (WebAssembly) and one for Tauri.

## Entry points

- `@neo/platform`: the `IPlatform` interface, `PlatformProvider`, `usePlatform`, `toCoreError`, and
  the types `RandomNumber`, `CoreError` and `CoreErrorKind`. Every rejection of a call is a
  `CoreError`.
- `@neo/platform/web`: `createWebPlatform({ serverUrl })`, built on the core compiled to WebAssembly.
  It imports nothing from `@tauri-apps`.
- `@neo/platform/tauri`: `createTauriPlatform()`, built on the Tauri command `random_number`. It
  imports nothing from `wasm/`.

Only an app's entry file picks an implementation; screens use `usePlatform`.

## Generated inputs

Neither is committed. Run both recipes before linting, type-checking or testing the package:

- `just core types` writes `src/core-types/`, the TypeScript types of the core's data.
- `just core wasm` writes `wasm/`, the core built as WebAssembly.

## Commands

`pnpm test`, `pnpm lint` and `pnpm typecheck` in this folder. The tests fake the WebAssembly module
and the Tauri `invoke`; they never load the real `.wasm`.
