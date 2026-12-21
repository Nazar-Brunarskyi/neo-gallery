---
paths:
  - "packages/**"
  - "apps/web/**"
  - "apps/desktop/src/**"
---

# Code style: types, functions, shared code and file length

How types are declared and named, how functions take their arguments, where a helper lives, how a
package is laid out and how long a file may get. React components have their own guide,
[components.md](components.md); this file holds the table of every check behind both.

## Scope

The rules cover the TypeScript of `packages/*/src`, `apps/web/src` and `apps/desktop/src`, tests
and fixtures included. They do not cover:

- `*.d.ts` files;
- generated files: `packages/platform/wasm/`, which `just core wasm` builds from the core;
- `packages/ui/src/shadcn/`, which the shadcn CLI writes in its own layout and style (P-28);
- the Rust under `apps/desktop/src-tauri` ([bindings.md](bindings.md)) and the CDK app
  ([infra.md](infra.md)).

Formatting is the formatter's job and is not repeated here.

## Interfaces and types

- **Prefer `interface` to `type`. Every interface is named `I<Name>`.** `[review]`
- **A type alias or an enum carries no prefix.** `[review]` `type SortOrder`, `enum UploadState`.
- **`type` stays where an interface cannot express the shape.** `[review]` A union, a tuple, a
  mapped or conditional type, a function type, and a type derived with `typeof` or inferred from a
  library.
- **Module augmentation keeps the name the library sets.** `[review]`
- **An interface is not assignable to an index signature** such as `Record<string, string>`,
  where an object `type` was. `[review]` Where that breaks a line, fix it where the value is used,
  never with `any`.

```ts
// before
export type StorageFormValues = {
  bucket: string;
  region: string;
};

// after
export interface IStorageFormValues {
  bucket: string;
  region: string;
}

// a union cannot be an interface
export type ConnectState =
  | { error: string; values: IStorageFormValues }
  | { storageId: string }
  | undefined;
```

## Functions

### Arrow functions

- **Every function is an arrow function assigned to a `const`.** `[review]` A component, a hook,
  a helper and a small function inside a file alike:
  `export const formatBytes = (size: number): string => { … };`. The `function` keyword is used
  neither for a declaration nor for an expression. A method of an object is written
  `name: () => …`. A class keeps its methods and its constructor, and a generator, which no arrow
  can be, is the one place `function*` is written.
- **A small function sits above the function that uses it.** `[review]` The file reads from the
  parts to the whole, and nothing is called above the line that defines it while the module
  loads, which an arrow does not allow. The main function comes last.

### One argument

- **A function takes at most one argument.** `[review]` Two or more become one object, typed by
  an interface named `IProps` above the function. This holds for every function assigned to a name
  and for a class method, in tests too.
- **An object argument is always typed by a named interface**, never by an inline object type.
  `[review]` A single value needs no interface: `formatBytes(size: number)`.
- **When that interface is exported, it is named after the function**: `I<FunctionName>Props`,
  such as `IJoinPathProps` for `joinPath`. `[review]` Only then.
- **When a file holds several functions, `IProps` belongs to its main function.** `[review]`
  Every other one names its interface `I<FunctionName>Props`, exported or not, since two `IProps`
  cannot share a file.
- **A default value stays in the destructuring.** `[review]` `const { separator = '/' } = props;`,
  with `separator?: string` in the interface.

```ts
// before
export const joinPath = (folder: string, name: string): string => { … };

joinPath(folder, name);

// after
interface IProps {
  folder: string;
  name: string;
}

export const joinPath = (props: IProps): string => {
  const { folder, name } = props;
  …
};

joinPath({ folder, name });
```

**Signatures somebody else sets are exempt**, `[review]` because no alternative exists there: an event
handler, a named comparator handed to `sort`, a reducer handed to `reduce`, a callback a library
or the platform calls with its own arguments. A callback written inline at the call is not checked
at all. One assigned to a name keeps its parameters under a comment that names who sets the
signature:

```ts
// eslint-disable-next-line no-restricted-syntax -- Array.prototype.sort calls a comparator with (a, b)
export const byName = (a: IFileEntry, b: IFileEntry): number => { … };
```

Nothing else is exempt.

### One function per folder

- **A helper holds exactly one function, in a folder of its own.** `[review]` A helper is a
  function that knows no component and no platform: `formatBytes`, `joinPath`. Like a component,
  it has a folder named after it in lowercase with hyphens, and the function sits in its
  `index.ts`: `formatBytes` lives in `format-bytes/index.ts`. A small private function that a
  helper calls gets a folder of its own as well. Callbacks written inline inside the function do
  not count.
- **Helpers live in a `utils/` folder.** `[review]` Hooks also hold one function per folder, but
  live where components.md, "Hooks", puts them.
- **Every unit kept one per folder takes this folder form**: a helper, a hook, an error class.
  `[review]` The folder holds `index.ts` and the unit's tests, named after it:
  `format-bytes/format-bytes.test.ts`. These stay files: `interfaces/index.ts`, `types/index.ts`,
  `constants/index.ts`, `enums/index.ts`, a package's root `index.ts` and the subpath entries its
  `package.json` exports.
- **Imports name the folder, never `/index`.** `[review]` `from '../format-bytes'`, and a test
  imports its subject as `from '.'`.
- **Only these keep several functions in one file**: a component file (two or three functions,
  components.md, "Props"); test fixtures (`test/`, `testing/`); a file of `packages/platform`
  that implements several calls of the platform interface. `[review]` Everything in `utils/`,
  hooks and `errors/` is one function per folder.

### Where a helper goes

| Used by | Lives in |
|---|---|
| One project | That project's `src/utils/` |
| Two or more projects | `packages/shared/src/utils/` |

When a second project needs a helper, move it to `packages/shared`; do not copy it. `[review]` A helper copied inside
one project moves to that project's `src/utils/`.

## Package layout

A package is not a flat folder of files: `packages/<name>/src` is sorted into folders by kind.
`[review]`

| Folder | Holds |
|---|---|
| `screens/` | `packages/ui` only: the screens, one folder each |
| `components/` | Components used in several screens, one folder each |
| `hooks/` | Hooks used in several screens, one folder each |
| `utils/` | Helpers, one function per folder |
| `interfaces/` | The `I<Name>` interfaces the package exports |
| `types/` | Unions and derived types |
| `constants/` | Constants and fixed lists the package exports or several of its files use |
| `enums/` | Enums the package exports |
| `errors/` | Error classes, one per folder |
| `index.ts` | The public entry |

`packages/ui/src`, once it has code, is laid out like this:

```
packages/ui/src/
  index.ts
  screens/      storages-screen/, files-screen/
  components/   confirm-dialog/, progress-bar/
  hooks/        use-upload-queue/
  utils/        format-bytes/
  interfaces/   index.ts
  types/        index.ts
  constants/    index.ts
  shadcn/       ui/button.tsx, lib/utils.ts (written by the CLI)
```

- **A constant only one file uses stays in that file.** `[review]`
- **No loose file at the root of `src/`.** `[review]` A package may have folders for a kind of
  thing it needs that the table does not name, such as one per implementation of the platform
  interface in `packages/platform`. At the root of `src/` sit only `index.ts` and the subpath
  entries its `package.json` exports. An app's `src/main.tsx` is the one exception.
- **`packages/ui/src/shadcn/` holds what the shadcn CLI writes** (`ui/` for components, `lib/`
  for `cn`), in its own style. `[review]` The folder is named `ui/`, not `components/`, because a
  `components/` folder is private to its owner (components.md). Files inside it import each other
  by relative paths, which needs no alias in an app; after `add`, a path the CLI writes as an alias
  is made relative by hand, and that is the only edit by hand.
- **A shared component is imported by the package name.** `[review]` An app and `packages/platform`
  import `@neo/ui` and its subpath entries (`@neo/ui/styles.css`, `@neo/ui/tailwind-preset`), and
  `@neo/platform` and its entries; never a path into another package's `src/` and never a relative
  path out of the package. Only `packages/ui` imports from `src/shadcn/`, and a screen's view or
  holder imports it by a relative path.
- **A type a package owns stays in that package**, even when others import it. `[review]` The
  types of the platform calls belong to `packages/platform`.

## `packages/shared`

It does not exist yet. It is created when the first thing appears that two or more projects use
and none of them owns: an interface, a type, a constant, an enum or a helper, in the kind folders
above. The change that creates it adds it to "Components" in
[the architecture file](../ARCHITECTURE.md). `[review]`

- **Something moves in only when two or more projects use it.** `[review]`
- **It imports nothing from React, from Node, from Tauri or from another workspace package**, so
  every project can import it without a cycle. `[review]`
- Every package may also keep helpers of its own, in its `src/utils/`.

```
packages/shared/src/
  interfaces/   I<Name> used by two or more projects
  types/        unions and other aliases, where needed
  constants/
  enums/
  utils/        one function per folder
```

## File length

- **Any file: up to 1000 lines.** `[review]` At that size, split it or move logic out. Tests
  count: a long test file splits along its top-level `describe` blocks, and setup that several
  files need moves to a fixture.
- **A component file: up to 1000 lines, of which up to 700 are JSX.** `[review]` The JSX lines
  are the lines the file's outermost JSX elements and fragments span.

## Checks

Every row below that names a lint rule is wired in the root `eslint.config.mjs`, which
`pnpm exec eslint <paths>` runs over `packages/*/src`, `apps/web/src` and `apps/desktop/src`; the rules
named `local/` are the project's own ESLint plugin, `tools/eslint/`, and `just test-lint-rules`
runs their tests. Ignored: `*.d.ts`, `dist/`, `packages/platform/wasm/`,
`packages/platform/src/core-types/`, `packages/ui/src/shadcn/`, `github-runner/`, `graphify-out/`
and `target/`. Where a rule says `[review]` it stays so, as a backstop for what lint cannot see.
`eslint-plugin-compat` reads the floor from `browserslist` in the root `package.json`, Chrome 109 and
Firefox ESR 115, and `eslint-plugin-react-hooks` checks the rules of hooks. `just web lint` runs ESLint over `apps/web` and `packages/`, then `tsc`; `just desktop lint` does the same for `apps/desktop`, then runs clippy on `src-tauri`. Prettier formats and
`eslint-config-prettier` keeps ESLint out of its way.

| Rule | Lint rule that takes it over (wired) |
|---|---|
| `interface` over `type` | `@typescript-eslint/consistent-type-definitions` |
| Arrow functions | `func-style` set to `expression`, and `no-restricted-syntax` on a function expression that is neither a class method nor a generator |
| No `React.FC` | `@typescript-eslint/no-restricted-types` on `React.FC`, `FC`, `React.FunctionComponent` and `FunctionComponent` |
| `I` prefix | `@typescript-eslint/naming-convention`, `.d.ts` files excluded |
| 1000 lines | `max-lines` |
| One argument | `no-restricted-syntax` on arrow functions assigned to a name and on class methods; inline callbacks are not matched |
| `IProps` and `I<Name>Props` | `local/props-interface` |
| One function per folder | `local/one-function-per-file`, on `utils/` folders and hooks |
| 700 lines of JSX | `local/max-jsx-lines` |
| Component or function in `<name>/index.tsx` | `local/component-folder` |
| Imports never end in `/index` | `@typescript-eslint/no-restricted-imports` (the base rule is off), patterns `**/index`, `**/index.ts`, `**/index.tsx` |
| Nested folders are private | `local/private-components`: no import into `components/` from outside |
| A view calls no stateful hook | `local/view-no-stateful-hooks`: only a `-container` folder, a `use-` folder, a test and an app's `src/main.tsx` may; `useId` and `useRef` are allowed |
| A view imports no value from `packages/platform` | `@typescript-eslint/no-restricted-imports` on `@neo/platform` with `allowTypeImports`, outside `-container` and `use-` folders, tests and an app's `src/main.tsx` |
| A single-use component sits inside its user | Stays `[review]`: components.md, "Reviewed by hand" |
| Holders are replaceable, hooks are reusable | Stays `[review]`: components.md, "Reviewed by hand" |
| Package layout, `errors/` folder form | Stays `[review]`: "Reviewed by hand" below |

**A change never loosens a check to get through.** `[review]` Fix the code, or add an exemption
comment where this file allows one.

## Reviewed by hand

The review of a change these rules cover answers:

1. Is every `type` something an interface cannot express?
2. Does every exemption from the one-argument rule carry a comment that names who sets the signature?
3. Does a new helper sit in the `utils/` folder of the right level: the project's, or `packages/shared`?
4. Does every new file of a package sit in the folder for its kind, with nothing loose next to `index.ts`?
5. Is everything in `packages/shared` used by two or more projects, and is something two projects copy moved there?

## Done means

What [ui.md](ui.md) lists, and the five questions above answered for the files you touched.
