---
paths:
  - "packages/**"
  - "apps/web/**"
  - "apps/desktop/src/**"
---

# Components: views, holders and where they live

How a React component is built, named and placed, in `packages/ui` and in both apps. The aim is
replaceability: what draws the UI is separate from what holds the logic, so the logic can be
swapped without touching the markup, and logic kept in hooks can be reused.

Types, functions, helpers, the layout of a package and file length are in
[code-style.md](code-style.md), which also holds the table of every check behind both files. Where
the code may run is in [ui.md](ui.md). Generated files are exempt (code-style.md, "Scope").

Every rule here is tagged `[review]` until the first React project is generated. "Checks" in
code-style.md names the lint rule that takes each one over.

## How a component is written

- **A component is an arrow function assigned to an exported `const`**, as every function is
  (code-style.md, "Arrow functions"). `[review]` Its props are typed on the parameter and its
  return type is written out: `export const FileList = (props: IProps): React.JSX.Element => { … };`.
- **A component is never typed with `React.FC`.** `[review]` The typed parameter and the written
  return type already say all it says, and keep one form for every function.

## View and holder

- **A component that draws UI is a view.** `[review]` It takes props and returns markup. It calls
  no hook that keeps state or causes an effect, and it imports no value from `packages/platform`,
  only types.
  It may call `useId`, and `useRef` for focus; everything else arrives through its props.
- **The logic lives in a holder.** `[review]` State, effects and every call to
  `packages/platform`. The holder passes data and functions down to the view and renders it; the
  markup stays in the view. A holder is replaceable: another holder can drive the same view. A
  holder still holds no business logic (ui.md): it asks the platform.
- **Only a component with logic has a holder.** `[review]` A component that only renders its
  props, such as `FileTile`, is a view and nothing more.
- **The holder is a component folder of its own.** `[review]` It is named after its view with the
  suffix `-container`, next to the view wherever the placement rules below put the view:
  `storage-form/` holds `StorageForm`, `storage-form-container/` holds `StorageFormContainer`. The
  holder is never nested in the view's folder, nor the view in the holder's: a second holder could
  not reach it there.
- **What a screen imports is the holder**, or the view when there is no holder. `[review]`

Before, state, a platform call and markup in one function:

```tsx
export const StorageForm = (props: {
  onConnected: (storageId: string) => void;
}): React.JSX.Element => {
  const [bucket, setBucket] = useState('');
  const [pending, setPending] = useState(false);
  // state, the call to the platform and markup in one function
  return <form>…</form>;
};
```

After, the view, `storage-form/index.tsx`:

```tsx
interface IProps {
  bucket: string;
  pending: boolean;
  onBucketChange: (bucket: string) => void;
  onSubmit: () => void;
}

export const StorageForm = (props: IProps): React.JSX.Element => {
  // markup only
};
```

And its holder, `storage-form-container/index.tsx`:

```tsx
interface IProps {
  onConnected: (storageId: string) => void;
}

export const StorageFormContainer = (props: IProps): React.JSX.Element => {
  const form = useStorageForm({ onConnected: props.onConnected });
  return <StorageForm {...form} />;
};
```

On disk, for a form used by one screen:

```
screens/storages-screen/
  index.tsx
  components/
    storage-form/             view
      index.tsx
      storage-form.test.tsx
    storage-form-container/   holder
      index.tsx
      use-storage-form/
        index.ts
        use-storage-form.test.ts
```

## Hooks

- **Logic goes into hooks, written to be reusable.** `[review]` A hook takes what it needs as its
  argument and knows nothing of the markup that uses it.
- **One hook per folder.** `[review]` The folder is named `use-<name>`, with the hook in its
  `index.ts` and its tests beside it: `useStorageForm` lives in `use-storage-form/index.ts`, next
  to its user. Imports name the folder (`from './use-storage-form'`), never `/index`
  (code-style.md, "One function per folder").
- **A hook follows the function rules of code-style.md.** `[review]` One argument, and an object
  argument is typed by an interface named `IProps`. Its return shape is an interface named
  `I<HookName>Result`: `IUseStorageFormResult`.
- **Where a hook lives follows its users.** `[review]` A hook with one user sits in that user's
  folder. A hook used by several components of one screen sits in the folder of the nearest
  component or screen that holds them all. A hook used in several screens sits in the
  `src/hooks/` of the project that holds them: `packages/ui/src/hooks/` for the shared screens,
  `apps/<app>/src/hooks/` for what only one app has. Never in `packages/shared`, which imports
  nothing from React.
- **A hook two holders need is moved to the shared place, not copied.** `[review]`

## Props

- **Every component that takes props has an interface named `IProps` above it.** `[review]` A
  component that takes no props has no parameter and no interface.
- **Exported props are named `I<ComponentName>Props`.** `[review]` `IFileTileProps` for
  `FileTile`. Only then. An exported `I…Props` lives in the file that declares its component, or
  in the `types.ts` beside it; it is never named after another function in the file to fit there.
- **A component file may hold two or three functions**, a main component and the small ones it
  uses, above it (code-style.md, "Arrow functions"). `[review]` Their props interfaces sit at the
  top of the same file. `IProps` belongs to the file's main component; every other function names
  its interface `I<FunctionName>Props`, since two `IProps` cannot share a file.
- **When the types outgrow the file, they move to `types.ts` in the component's folder.**
  `[review]` What moves there is exported, so it carries its full name: `I<ComponentName>Props`,
  never `IProps`.

## Folders

- **A component lives in a folder named after it, in the folder's `index.tsx`.** `[review]`
  `FileList` in `file-list/index.tsx`. Folder names are lowercase with hyphens, and the folder
  name in PascalCase is the name of the component the file exports.
- **Its tests sit in the same folder, named after it.** `[review]` `file-list/file-list.test.tsx`.
- **A screen is a component.** `[review]` It lives in `packages/ui/src/screens/<name>/` and stays
  thin: one holder or view. It takes `props: IProps` like any component. `apps/web` and
  `apps/desktop` are entry points: they mount
  screens and hold no screen of their own.
- **Vite's entry keeps its name.** `[review]` An app's `src/main.tsx` exports no component and
  needs no folder; it is where the app picks its implementation of the platform. Any other `.tsx`
  file that exports no component, such as a test helper, needs no folder either.

## Placement follows use

A component lives as close to its users as it can. `[review]`

| Used by | Lives in |
|---|---|
| One component or one screen | That component's `components/<name>/` |
| Several components of one screen | `components/<name>/` of the nearest component or screen that holds them all |
| Several screens | `packages/ui/src/components/<name>/` |
| Several places in one app's own code, outside the screens | `apps/<app>/src/components/<name>/` |

A nested component may have a `components/` folder of its own. A view and its holder sit side by
side at the level their users put them; the holder does not count as the view's one user.

Used by one component:

```
file-list/
  index.tsx            FileList
  components/
    file-tile/
      index.tsx        FileTile
```

Used in several screens:

```
packages/ui/src/components/
  confirm-dialog/
    index.tsx          ConfirmDialog
  progress-bar/
    index.tsx          ProgressBar
```

**When a second user appears, the component moves** to the level its users now call for.
`[review]` Its tests move with it.

**Nested folders are private.** `[review]` Nothing outside a component imports from its
`components/`. A user imports its nested component by a relative path (`./components/file-tile`).

## Reviewed by hand

The review of a change these rules cover answers:

1. Does a component with state, effects or platform calls have a holder, and is its view free of them?
2. Does the view get everything through `IProps`, so that another holder could drive it?
3. Is the logic in hooks, and is a hook two holders need shared instead of copied?
4. Does a component live as close to its users as it can: inside its one user, in the
   `components/` of the nearest component or screen that holds all its users, and in
   `src/components/` only when they are in several screens?

## Done means

What [ui.md](ui.md) lists, and the four questions above answered for the components you touched.
