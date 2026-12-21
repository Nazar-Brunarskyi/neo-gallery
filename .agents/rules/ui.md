---
paths:
  - "packages/**"
  - "apps/web/**"
  - "apps/desktop/src/**"
---

# Shared React UI

The same screens run inside the Tauri desktop app and as the web version.

- **Screens do not know where they run.** `[review]` No Tauri API and no browser-only API in
  `packages/ui`. Call `packages/platform`. (I-9)
- **Only an app's entry file picks the implementation.** `[review]` `src/main.tsx` of `apps/web`
  and `apps/desktop` imports the web or the Tauri implementation of `packages/platform`; nothing
  else outside `packages/platform` does, and no screen or app code checks at run time where it runs (`isTauri`, `window.__TAURI__`, the user
  agent). What a platform cannot do comes from the interface's capabilities. (D-51)
- **No business logic in components.** `[review]` Upload order, bucket paths, key refresh and sync
  rules live in the Rust core. (I-8)
- **Chrome 109 and Firefox ESR 115 are the floor.** `[review]` The web version targets Windows 7.
  Tailwind v3, not v4. Look up any CSS feature or browser API newer than early 2023 before using it. (I-11)
- **Safari's engine too.** `[review]` The desktop app on macOS runs the UI in WKWebView.
- **Light on memory.** `[review]` The web version must work with 2 GB of memory: render long lists
  in parts, upload two or three files at a time, load nothing that is not shown.
- **No long-lived keys in the browser.** `[review]` On the web a storage is reachable only through an account. (I-12)
- **Say "viewing" or "thumbnail", never "preview".** `[review]` The word has meant both in this project.

## Done means

`just web lint`, `just web test`, `just desktop lint` and `just desktop test` pass for what you
touched, and you say in which browsers or engines you checked the change, or that you did not.
