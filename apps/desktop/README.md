# Desktop app

A Tauri 2 app for macOS (Apple silicon, macOS 15 and later) that mounts the screens of `@neo/ui`
over the Rust core (`@neo/platform/tauri`). Windows is not built yet: a Mac cannot build its installer.

- `src/main.tsx` is the one place that picks the implementation of the platform (D-51). It mounts
  `RandomScreen` with the client name `Desktop`.
- `vite.config.ts` defines one build-time value (P-27), `__NEO_BUILD_MOMENT__` from
  `NEO_BUILD_MOMENT` (default empty, which the screen shows as a dev build). The server's address
  is not a UI value: `src-tauri/build.rs` reads `NEO_SERVER_URL` (default `http://127.0.0.1:8787`)
  when the crate is compiled, and re-runs when it changes.
- `tailwind.config.ts` lists the files of `@neo/ui` (`uiContent`) in its own `content`, because
  Tailwind v3 does not take `content` from a preset.
- `src-tauri` is the crate `neo-desktop`. It holds a `Core` over `reqwest` with rustls (ring provider,
  bundled root certificates, as in `neo-ffi`) in Tauri's state and exposes one command,
  `random_number`, which returns the core's `RandomNumber` or rejects with its `CoreError` unchanged.
  The window may call nothing else: `capabilities/default.json` grants no plugin permission.
- `tauri.conf.json`: product name "NeO Gallery", identifier `com.neogallery.desktop` (D-64), minimum
  macOS 15.0, ad-hoc signing with the identity `-` (D-67), bundle targets `app` and `dmg`.
- `src-tauri/icons/` was generated with `pnpm tauri icon` from a plain square PNG: a placeholder
  until the app has a real icon. `src-tauri/gen/` is written by Tauri and is not committed.

## Commands

Run `just core types` first; `just core wasm` too for `lint` and `test`, which read all of
`packages/`. Every recipe stops with a message when its input is missing. The bundle itself carries
no WebAssembly (D-51).

- `just desktop dev`: the window over the Vite server on port 1420. Start `just server dev` for the number.
- `just desktop build`: `apps/desktop/scripts/build.sh`, which runs `pnpm tauri build --target aarch64-apple-darwin`
  (and sets the version from `NEO_VERSION` when it is set). The `.app` and the `.dmg` are in
  `target/aarch64-apple-darwin/release/bundle/`. Set `NEO_SERVER_URL` and `NEO_BUILD_MOMENT` to bake them in.
  The `.dmg` step asks Finder to arrange the window; without a Finder session that can answer it
  fails with an AppleEvent timeout, and `CI=true just desktop build` skips that step.
- `just desktop deploy macos`: GitHub Actions only. Publishes the built `.dmg`, copied to `NeO-Gallery-<stamp>-macos-arm64.dmg`, as a dated GitHub Release through `scripts/release.sh` (P-30); it never builds, so run `just desktop build` first. `windows` stops with "The Windows release is not built yet." The workflow "Release desktop macOS" runs both in the GitHub environment `desktop-release`, which exists, is limited to the branch `main` and holds nothing yet; the workflow's first step also stops any run that is not on `main`. `NEO_VERSION` must be three numbers separated by dots; `build.sh` refuses anything else.
- `just desktop lint`: ESLint over this app and `packages/`, `tsc --noEmit` for the app and both packages, then `cargo clippy -p neo-desktop`.
- `just desktop test`: the tests of the app and of both packages, then `cargo test -p neo-desktop`.
