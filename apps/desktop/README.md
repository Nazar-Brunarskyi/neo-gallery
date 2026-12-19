# Desktop app

A Tauri app for macOS and Windows 10+ (64-bit). Not generated yet.

Create the project with the official Tauri template (`pnpm create tauri-app`, React + TypeScript). Keep the `justfile` in this folder, and add `src-tauri` to `members` in the root `Cargo.toml`.

Screens come from `packages/ui`, and anything platform-specific goes through `packages/platform`. The Rust side only forwards calls to the core.
