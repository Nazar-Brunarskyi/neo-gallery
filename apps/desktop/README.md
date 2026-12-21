# Desktop app

A Tauri app for macOS and Windows 10+ (64-bit). Not generated yet.

Create the project with the official Tauri template (`pnpm create tauri-app`, React + TypeScript). Keep the `justfile` in this folder, and add `src-tauri` to `members` in the root `Cargo.toml`.

Screens come from `packages/ui`, and anything platform-specific goes through `packages/platform`. The Rust side only forwards calls to the core.

Generating the project includes wiring the checks listed under "Checks" in
[the code style guide](../../.agents/rules/code-style.md), so that `lint` runs them for this app and
for `packages/`, and adding to that guide the rule on how a shared component is imported, once the
package names and aliases exist.
