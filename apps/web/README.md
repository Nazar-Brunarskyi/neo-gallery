# Web version

A Vite + React site that mounts the screens of `@neo/ui` over the core compiled to WebAssembly
(`@neo/platform/web`). It must run in Chrome 109 and Firefox ESR 115, the last browsers released
for Windows 7.

- `src/main.tsx` is the one place that picks the implementation of the platform (D-51). It builds
  the web platform, mounts `RandomScreen` and, if the WebAssembly core fails to load, shows the
  error's message as plain text.
- `vite.config.ts` defines two build-time values (P-27): `__NEO_SERVER_URL__` from `NEO_SERVER_URL`
  (default `http://127.0.0.1:8787`) and `__NEO_BUILD_MOMENT__` from `NEO_BUILD_MOMENT` (default
  empty, which the screen shows as a dev build). It also sets `build.target` to Chrome 109 and
  Firefox 115. The `.wasm` file is bundled into `dist/assets/`.
- `tailwind.config.ts` lists the files of `@neo/ui` (`uiContent`) in its own `content`, because
  Tailwind v3 does not take `content` from a preset.

## Commands

Run `just core types` and `just core wasm` first; every recipe below stops with a message when
their output is missing. `just lint` and `just test` at the root run them for you.

- `just web dev`: the site on http://localhost:5173. Start `just server dev` for the server.
- `just web build` (or `just build-web`, which also builds the core): the static site in `dist/`.
- `just web lint`: ESLint over this app and `packages/`, then `tsc --noEmit` for the app and both packages.
- `just web test`: the tests of the app and of both packages.
