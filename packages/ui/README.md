# packages/ui

`@neo/ui`: React screens and components shared by the desktop app and the web version, with
Tailwind v3 and shadcn.

Code here does not know where it runs: anything platform-specific is called through `@neo/platform`,
whose `PlatformProvider` an app mounts above a screen. Everything must run in Chrome 109 and
Firefox ESR 115.

## Entry points

- `@neo/ui`: `RandomScreen({ clientName, buildMoment })`, the one screen of the skeletons, and the
  type `RandomNumberState`. `buildMoment` is `''` for a development build.
- `@neo/ui/styles.css`: the Tailwind layers and the theme as HSL variables. An app imports it once.
- `@neo/ui/tailwind-preset`: the theme as a Tailwind v3 preset, and `uiContent`, the glob of this
  package's files. Tailwind v3 does not take `content` from a preset, so an app puts `uiContent`
  into its own `content`.

## shadcn

`src/shadcn/` holds what the shadcn CLI writes (`shadcn@2.3.0`, the last release that writes
Tailwind v3 and HSL colours): the `new-york` style, in the CLI's own layout and style. It is exempt
from ESLint and from the code style rules; everything else in `src/` follows them. Add a component
with `pnpm dlx shadcn@2.3.0 add <name>`, run in `packages/ui`. The CLI's `components` folder is
`ui/` here, because a folder named `components/` is private to its owner (components.md). Imports
inside `src/shadcn/` are relative: after `add`, change any import the CLI wrote as an alias, such as
`src/shadcn/lib/utils`, to a relative path (`../lib/utils`).

## Commands

`pnpm test`, `pnpm lint` and `pnpm typecheck` in this folder. `@neo/platform` needs its generated
inputs first (see its README).
