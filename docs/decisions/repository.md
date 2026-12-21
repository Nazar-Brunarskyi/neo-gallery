# Repository: decisions

Decisions about how the repository, its tools and its documentation are organised, oldest first. They belong to no single feature. Sources: [the architecture file](../../.agents/ARCHITECTURE.md) and git history.

## D-02: A monorepo on native workspaces plus just

Status: decided, 2026-12-19

**Before.** Nothing was built; this is part of the first design.

**Decision.** The repository is a monorepo. Each ecosystem uses its own workspace (Cargo, pnpm, Gradle), and `just` is the one command runner above them. Nx, moon, Turborepo and Bazel were considered and not chosen. The reason is not recorded.

**Agreed.** Every zone has a `justfile` next to its code: `core`, `desktop`, `web`, `android`, `server` and `aws`. The root `justfile` connects them and holds only recipes that span zones. The verbs are the same in every zone: `dev` or `run`, `build`, `test`, `lint`, `fmt`. `build-android` builds the core for Android and generates Kotlin bindings, then runs Gradle; `build-web` builds the core as WebAssembly, then the site. Invariant I-10, that apps do not depend on each other, is related to this.

**Done.** Commit e391999 created the Cargo and pnpm workspaces and a `justfile` for each zone and the root. The Gradle project is not generated yet.

**Changed.** Nothing yet.

**Outcome.** Nothing yet.

## D-13: All scripts are sh with Linux-style commands

Status: decided, 2026-12-19

**Before.** Nothing was built; this is part of the first design.

**Decision.** Every recipe and script is POSIX sh with Linux-style commands. The reason is not recorded.

**Agreed.** Invariant I-15, that every script is POSIX sh and quotes its paths, is related to this. On Windows the scripts are meant to run in Git Bash, which is still proposed (P-09).

**Done.** Commit e391999 wrote `scripts/deps.sh`, `scripts/check-agents.sh` and the scripts under `infra/aws/scripts` in sh.

**Changed.** Nothing yet.

**Outcome.** Nothing yet.

## D-14: One dependencies file lists the required tools

Status: decided, 2026-12-19

**Before.** Nothing was built; this is part of the first design.

**Decision.** One `dependencies` file lists the tools the project needs, per system and per kind of work. The reason is not recorded.

**Agreed.** `scripts/deps.sh` checks or installs a group of tools. The format of the file is a separate proposal (P-11).

**Done.** Commit e391999 added the `dependencies` file and `scripts/deps.sh`.

**Changed.** Nothing yet.

**Outcome.** Nothing yet.

## D-19: Agent files live in .agents/ and tool-specific folders only link to it

Status: decided, 2026-12-19

**Before.** Nothing was built; this is part of the first design.

**Decision.** Everything a coding agent reads lives in `.agents/`, which is tool-neutral. Tool-specific folders such as `.claude/` only link to it. The alternatives and the reason are not recorded.

**Agreed.** `.agents/` holds the architecture, rules scoped by path, skills and roles. `AGENTS.md` is the entry point, and `CLAUDE.md` only points to it.

**Done.** Commit e391999 created `.agents/` and `AGENTS.md`. `.claude/` holds links to the agent folders and a `settings.json`.

**Changed.** Nothing yet.

**Outcome.** Nothing yet.

## P-09: Git Bash provides sh on Windows

Status: proposed, 2026-12-19

**Before.** Nothing was built; this is part of the first design.

**Decision.** On Windows, recipes and scripts run in Git Bash, which provides `sh`. Proposed, not confirmed by the owner. The alternatives and the reason are not recorded.

**Agreed.** The root `justfile` tells Windows users to run `just` from Git Bash.

**Done.** Nothing yet.

**Changed.** Nothing yet.

**Outcome.** Nothing yet.

## P-11: The dependencies file is a table of group, command, macOS package and Windows package

Status: proposed, 2026-12-19

**Before.** Nothing was built; this is part of the first design.

**Decision.** The `dependencies` file is a table with four columns: group, command, package on macOS, package on Windows. Proposed, not confirmed by the owner; that there is one file is decided (D-14). The alternatives and the reason are not recorded.

**Agreed.** A package is written as an installer and a name, for example `brew:git`.

**Done.** Commit e391999 wrote the file in this format.

**Changed.** Nothing yet.

**Outcome.** Nothing yet.

## D-20: All documentation in the project is written in English

Status: decided, 2026-12-20

**Before.** The architecture file at e391999 already carried this decision, in its "Language" item under Tooling and in the log row. There is no earlier version of the file, so what was written before it is not recorded.

**Decision.** Code, comments, commit messages and all documentation are in English. The alternatives and the reason are not recorded.

**Agreed.** `AGENTS.md` states the rule for every task, and every `README.md` is in English too.

**Done.** Commit e391999 wrote the repository's files in English.

**Changed.** Nothing yet.

**Outcome.** Nothing yet.

## D-45: The rules for React and for the organisation of files are taken from the owner's Hotovo project

Status: decided, 2026-12-21
Spec: "React code style: components, hooks and where files live: design", file `2026-12-21-react-code-style.md`

**Before.** The repository had no React code. `.agents/rules/ui.md` said where the shared UI may run and that it holds no business logic (I-8, I-9); nothing said how a component, a hook or a helper is built, named or placed.

**Decision.** The rules for React and for the organisation of files are taken from another project of the owner, a restaurant-ordering web app named Hotovo at the time, where they were already written down and enforced by lint. Writing new rules for this repository was not considered. The reason is not recorded.

**Agreed.** A component is a view, its logic a holder and hooks; props are typed by `IProps`; every interface is named `I<Name>`; a function takes one argument; a component, a hook and a helper each have a folder of their own; a file sits next to its only user; a file has at most 1000 lines. Which code the rules cover is P-18, so this decision binds no other zone. The owner approved the spec on 2026-12-21 together with the author's calls, which are P-18, P-19 and P-20.

**Done.** `.agents/rules/components.md` and `.agents/rules/code-style.md`, the two rows in `AGENTS.md`, the links in the nested `AGENTS.md` files of `packages/`, `apps/web` and `apps/desktop`, the `ui-engineer` role, and the "Code style" item under "Tooling" in `.agents/ARCHITECTURE.md`. Task 1 of the plan `2026-12-21-react-code-style.md` writes them. 2026-12-21: carried out in commit 7759df5.

**Changed.** 2026-12-21: an agent that writes or reviews React code reads two more guides. No code changed: there is none yet.

**Outcome.** Nothing yet.

## P-18: The React code style is two rule files, changed only where the projects differ

Status: proposed, 2026-12-21
Spec: "React code style: components, hooks and where files live: design", file `2026-12-21-react-code-style.md`

**Before.** D-45 took the rules from a project built on Next.js with a database library and shadcn. This repository has Vite, Tauri and a Rust core behind `packages/platform`, and no React code yet.

**Decision.** Both rule files of the source are carried over whole, as `.agents/rules/components.md` and `.agents/rules/code-style.md`, and their text is changed only where the projects differ. They cover `packages/`, `apps/web` and `apps/desktop/src`; the CDK app is not covered. Not chosen: one file, or adding to `ui.md`, which would put two subjects in one file; a short rewrite, which loses the examples and the edge cases; a copy as is, which describes Next, shadcn and a database that do not exist here. Proposed by the author and approved with the spec, not confirmed by the owner as decided.

**Agreed.** A screen replaces the source's page and lives in `packages/ui/src/screens/`; the source's `_components/` level is dropped. A view imports only types from `packages/platform`; a holder, a hook and an app's entry file may import anything from it. In `packages/platform` one file may implement several platform calls. The split into view and holder holds from the first component. Tests sit beside what they test; the test runner is not chosen here. Dropped, because the repository has no such thing: Next's file names and server actions, `queries/`, the shadcn exemptions, translations beside the component, import aliases. The source's rules on translations, theme, permissions, git and documentation are not taken.

**Done.** The two rule files. Task 1 of the plan `2026-12-21-react-code-style.md` writes them. 2026-12-21: carried out in commit 7759df5. 2026-12-21: the README of apps/web and of apps/desktop also say that generating the project adds to the code style guide the rule on how a shared component is imported, which this decision left out with the import aliases. 2026-12-21: the final review of the branch found the placement table and the fourth question of `components.md` at odds about a component that several components of one screen use; with the owner's approval, the table, that question, the rule on where a hook lives and the rows `components/` and `hooks/` of the package layout in `code-style.md` now say what the dropped `_components/` level meant: it lives in the nearest component or screen that holds all its users, and only what several screens use goes to `packages/ui/src/`.

**Changed.** Nothing yet.

**Outcome.** Nothing yet.

## P-19: The code style is enforced by review until the first React project is generated

Status: proposed, 2026-12-21
Spec: "React code style: components, hooks and where files live: design", file `2026-12-21-react-code-style.md`

**Before.** The repository had no React project and no ESLint. The source enforces the rules with stock ESLint rules and with its own plugin of five rules.

**Decision.** Every rule is tagged `[review]`. "Checks" in `.agents/rules/code-style.md` names the lint rule that takes each one over, and generating the first React project wires them. Not chosen: copying the plugin and wiring a root ESLint now, which adds a JavaScript toolchain to a repository with no JavaScript to check; review only, for good, since the source shows these rules are cheap to check and are broken without a check. Proposed by the author and approved with the spec, not confirmed by the owner as decided.

**Agreed.** The `README.md` of `apps/web` and of `apps/desktop` say that generating the project includes wiring the checks. Two checks are new compared with the source: a view calls no stateful hook, and a view imports no value from `packages/platform`.

**Done.** The table "Checks" in `.agents/rules/code-style.md` and the sentence in the `README.md` of `apps/web` and of `apps/desktop`. Task 1 of the plan `2026-12-21-react-code-style.md` writes them. 2026-12-21: carried out in commit 7759df5.

**Changed.** Nothing yet.

**Outcome.** Nothing yet.

## P-20: packages/shared is created when it is first needed

Status: proposed, 2026-12-21
Spec: "React code style: components, hooks and where files live: design", file `2026-12-21-react-code-style.md`

**Before.** `packages/` held `ui` and `platform`, both empty. The source has a shared library for what two or more of its projects use.

**Decision.** `packages/shared` is not created now. `.agents/rules/code-style.md` names it as the place for what two or more projects use and none of them owns, and says that the change which first needs it creates it and adds it to "Components" in the architecture file. Not chosen: creating the empty package now. The reason: most shared things here have an owner, such as the types of the platform calls, which belong to `packages/platform`. Proposed by the author and approved with the spec, not confirmed by the owner as decided.

**Agreed.** It imports nothing from React, from Node, from Tauri or from another workspace package.

**Done.** The section on `packages/shared` in `.agents/rules/code-style.md`. Task 1 of the plan `2026-12-21-react-code-style.md` writes it. The package itself is not created. 2026-12-21: carried out in commit 7759df5.

**Changed.** Nothing yet.

**Outcome.** Nothing yet.

## D-46: Every function is an arrow function, components included

Status: decided, 2026-12-21

**Before.** D-45 took the rules from the owner's other project, where components, hooks and helpers are function declarations, and the two guides and their examples were written so. No rule chose between a declaration and an arrow function.

**Decision.** Every function in the code the two guides cover is an arrow function assigned to a `const`: components, hooks, helpers and the small functions of a component file. Not chosen: declarations, as in the source; arrows for components only, which would leave two forms side by side in one file. The owner asked for arrow components and, on the author's advice, extended it to every function. Why arrows rather than declarations is not recorded.

**Agreed.** A component types its parameter, `props: IProps`, and writes out its return type; it is never typed with `React.FC`. A class keeps its methods and its constructor. In a file of several functions the small ones come above the one that uses them, since an arrow is not hoisted. An exemption from the one-argument rule keeps its comment above the `const`. Lint takes the rule over when the first React project is generated (P-19): `func-style` set to `expression`, `no-restricted-syntax` on a function expression outside a class, and `@typescript-eslint/no-restricted-types` on `React.FC`.

**Done.** The section "Arrow functions" in `.agents/rules/code-style.md`, the section "How a component is written" in `.agents/rules/components.md`, the examples of both guides, two rows of "Checks", and the "Code style" item in `.agents/ARCHITECTURE.md`. 2026-12-21: carried out on the branch `worktree-work+react-code-style`, in the commit that records this decision. 2026-12-21: that commit is 8829a9c.

**Changed.** 2026-12-21: an agent writes every new function as an arrow function. No code changed: there is none yet.

**Outcome.** Nothing yet.
