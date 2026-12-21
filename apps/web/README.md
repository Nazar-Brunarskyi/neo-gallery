# Web version

A Vite + React site with the same screens as the desktop app. Not generated yet.

Create the project with the Vite template (`pnpm create vite`, React + TypeScript). Keep the `justfile` in this folder.

It must run in Chrome 109 and Firefox ESR 115, the last browsers released for Windows 7. The core is loaded as WebAssembly: `just build-web` builds it first, then the site.

Generating the project includes wiring the checks listed under "Checks" in
[the code style guide](../../.agents/rules/code-style.md), so that `lint` runs them for this app and
for `packages/`, and adding to that guide the rule on how a shared component is imported, once the
package names and aliases exist.
