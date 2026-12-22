# NeO Gallery

Uploads photos and videos to S3 storage the user owns, and lets them browse and view the files.
Clients: a desktop app (macOS, Windows 10+), an Android app, a web version. One Rust core serves
all three, and each client talks to S3 directly. A small account server only signs users in and
issues one-hour keys.

Everything agents read lives in [.agents/](.agents/README.md): the architecture, rules by area,
skills and roles. This file is the entry point. The project's documentation lives in
[docs/](docs/README.md).

## State of the repo

A skeleton. The Rust crates under `crates/` are stubs, except `neo-api`, `neo-core`, `neo-wasm` and `neo-ffi`, which hold the `GET /random` types, the call and its WebAssembly and UniFFI wrappers. The account
server in `apps/server` is a walking skeleton that answers `GET /health` and `GET /random` (the skeletons' scaffolding endpoint), and nothing else. The CDK
app in `infrastructure/aws/app` exists and describes three stacks, the infrastructure (with the web
version's hosting), the server and the web version; the web stack has not been deployed yet. The
web version in `apps/web` exists: a Vite + React site that mounts the shared random number screen over the
WebAssembly core. The desktop app in `apps/desktop` exists: a Tauri 2 app for macOS (Apple silicon)
whose Rust side, `src-tauri` (crate `neo-desktop`), holds the core and exposes one command, over the same React screen. The Android app in `apps/android` exists: a Gradle project in Kotlin
and Jetpack Compose with one screen over the core's Kotlin bindings, which `just core bindings`
generates; it has not run on a device or an emulator yet. Seven GitHub workflows, Validate, Infrastructure up, Infrastructure
down, Deploy server, Deploy web, Release desktop macOS and Release Android, exist. The first four have run: Validate, and the other three against stage
`dev`, where the server was first deployed on 2026-12-21; Deploy web and the two releases have not run yet. Do not assume code exists: look.

## Core rules

These apply to every task. Rules for one area are in the guides below.

- [.agents/ARCHITECTURE.md](.agents/ARCHITECTURE.md) describes the system as it is and marks every
  choice `[decided]` or `[proposed]`. Every decision is listed in
  [docs/decisions/README.md](docs/decisions/README.md) and recorded in full under `docs/`. Items
  marked `[decided]` are the owner's: if a task conflicts with one, stop and ask. Items marked
  `[proposed]` may be followed, but say that you relied on one.
- A change that alters how a feature behaves updates that feature's files under `docs/` in the same commit.
- When an instruction and the code disagree, follow the code and fix the instruction in the same change.
- Every commit goes through the skill `committing-changes`. Never use `--no-verify`.
- Run everything through `just`. Do not invent a command that is not a recipe; add the recipe.
- Before you report work as done, run `lint` and `test` for every zone you touched, and put the
  output in your report. Say plainly what you could not run and why.
- Keep a change inside the request and the zone it belongs to. No drive-by refactoring.
- Everything in the repository is in English: code, comments, scripts, commit messages and all
  documentation, including every `README.md`.
- Say *viewing* (opening a file) or *thumbnail* (a small image in a list). Never *preview*.

## Ask the owner first

- Anything that changes a real AWS account: `just aws deployer-create`, `deployer-rotate`,
  `deployer-delete`, `up`, `down`, `just server deploy`, `just web deploy`, and any `aws` or `cdk` command that is not read-only.
- Installing tools on the machine (`just deps-install`).
- Registering, starting or removing the self-hosted GitHub runner (`just runner-setup`,
  `just runner-start`, `just runner-remove`): while it runs, its jobs run as the owner's macOS user.
- Committing, unless an approved plan lists the commit; a listed commit's fix commits are covered.
- Pushing, always.
- Merging a `work/` branch into `main`.
- Changing anything marked `[decided]`.

## How work flows

- Size the change in one line first; the owner can override it. The skill
  [planning-a-change](.agents/skills/planning-a-change/SKILL.md) has the procedure.
- A project (a new feature, command, hook, skill or script, or anything with more than one
  reasonable shape) goes: spec and design artifact, approval, plan, approval, implementation, on a
  `work/<topic>` branch.
- A small change gets its design in the chat and one approval, and goes on `main`; the commit is asked of the owner.
- Nothing but the spec (and, for a project, its plan after the first approval) is written before the approval that covers it. No stop is skipped or inferred.

## Commands

`just` with no arguments lists every command.

```
just <zone> <verb>        # zones: core, desktop, web, android, server, aws
                          # verbs: dev or run, build, test, lint, fmt
just install              # install the JavaScript dependencies (pnpm)
just lint                 # every zone that exists
just test
just ci                   # lint, check-wasm, test, check-agents, check-docs, check-workflows: what Validate runs
just core check-wasm      # the core must build for the browser
just core types           # generate the TypeScript types of the core's data (git-ignored)
just core wasm            # build the core as WebAssembly for the web version (git-ignored)
just web dev              # run the web version locally; needs the two recipes above first
just web lint             # ESLint and tsc over apps/web and packages/
just desktop dev          # run the desktop app; needs just core types first, and just server dev for the number
just desktop build        # the macOS bundle, the .app and the .dmg, under target/aarch64-apple-darwin/release/bundle
just desktop deploy macos # GitHub Actions only: publish the built .dmg as a dated GitHub Release
just desktop lint         # ESLint and tsc over apps/desktop and packages/, then clippy on src-tauri
just desktop test         # the tests of apps/desktop and packages/, and cargo test on src-tauri
just core bindings        # build the core for Android and generate its Kotlin bindings (git-ignored)
just build-android        # the bindings, then the debug APK in apps/android/app/build/outputs/apk/debug
just android lint         # Android lint on the app and the bindings
just android test         # the unit tests of the Android app
just android run          # install the debug APK on the connected device or emulator
just android build-release  # the signed release APK; needs the NEO_ANDROID_* signing variables
just android keystore-create  # make the Android release key once, outside the repository
just android deploy       # GitHub Actions only: check the built release APK's key and publish it
just web test             # the tests of apps/web and packages/
just build-web            # types, WebAssembly and the static site in apps/web/dist
just check-agents         # rules, skills, roles and links are consistent
just check-docs           # the shape of docs/: features, decisions, the status row of specs
just check-workflows      # every GitHub Actions workflow is started by hand only
just test-scripts         # the tests of the sh scripts
just pre-commit           # the checks the commit hook runs, on the staged files
just hooks-install        # turn on the tracked git hooks in this clone
just graph                # build or refresh the local knowledge graph (not in git)
just deps-check <group>   # groups: base, web, android, infra, agents, runner, all
just runner-setup         # register this Mac as the self-hosted GitHub runner (once)
just runner-start         # run that runner until Ctrl+C; it never runs in the background
just runner-remove        # unregister it and delete github-runner/
```

## Read the guide for your area first

Before your first edit, plan or review finding, open every guide whose paths the task touches.
Reviewing a change counts: it touches the areas it changes.

| Guide | Read it before you write or review |
|---|---|
| [.agents/rules/core.md](.agents/rules/core.md) | `crates/core`, `crates/api`: shared logic, S3, sync, bucket layout, thumbnails |
| [.agents/rules/bindings.md](.agents/rules/bindings.md) | `crates/core-ffi`, `crates/core-wasm`, `apps/desktop/src-tauri`: the wrappers |
| [.agents/rules/ui.md](.agents/rules/ui.md) | `packages/`, `apps/web`, `apps/desktop/src`: React screens and the platform interface |
| [.agents/rules/components.md](.agents/rules/components.md) | `packages/`, `apps/web`, `apps/desktop/src`: React components, views and holders, hooks, props, where a component lives |
| [.agents/rules/code-style.md](.agents/rules/code-style.md) | `packages/`, `apps/web`, `apps/desktop/src`: TypeScript types, functions, helpers, the layout of a package, file length |
| [.agents/rules/android.md](.agents/rules/android.md) | `apps/android`: Kotlin, Compose, background sync |
| [.agents/rules/server.md](.agents/rules/server.md) | `apps/server`, `crates/api`: the account server |
| [.agents/rules/infra.md](.agents/rules/infra.md) | `infrastructure/aws`: CDK, permissions, deploy scripts |
| [.agents/rules/tooling.md](.agents/rules/tooling.md) | any `justfile`, `scripts/`, `.githooks/`, `dependencies`, `.github/` |
| [.agents/rules/docs.md](.agents/rules/docs.md) | `docs/`: features, decisions, specs, plans |

## Skills

Procedures for one kind of task. If your agent does not load skills by itself, read the file when
its trigger applies.

| Skill | Use it when |
|---|---|
| [changing-rust-core](.agents/skills/changing-rust-core/SKILL.md) | you add or change anything under `crates/` |
| [adding-just-recipes](.agents/skills/adding-just-recipes/SKILL.md) | you add a command, a script or a required tool |
| [deploying-aws-infra](.agents/skills/deploying-aws-infra/SKILL.md) | you deploy, destroy or change AWS infrastructure or its permissions |
| [using-the-code-graph](.agents/skills/using-the-code-graph/SKILL.md) | a question is about where something lives or what connects to what in the code or the documentation, or the graph in `graphify-out` is missing or stale |
| [recording-architecture-decisions](.agents/skills/recording-architecture-decisions/SKILL.md) | the owner decides something, or you propose or change a design |
| [committing-changes](.agents/skills/committing-changes/SKILL.md) | you are about to commit, a pre-commit check fails, or a review of a change returns findings |
| [planning-a-change](.agents/skills/planning-a-change/SKILL.md) | you start any change, before the first edit, or you write a spec, a design artifact or a plan |
| [maintaining-agent-files](.agents/skills/maintaining-agent-files/SKILL.md) | you change a rule, skill, role or this file |

## Roles

A role is a scope of work with its own owner. Take one by reading its file.

| Role | Scope |
|---|---|
| [core-engineer](.agents/agents/core-engineer.md) | `crates/` |
| [ui-engineer](.agents/agents/ui-engineer.md) | `packages/`, `apps/web`, `apps/desktop` |
| [android-engineer](.agents/agents/android-engineer.md) | `apps/android` |
| [backend-engineer](.agents/agents/backend-engineer.md) | `apps/server`, `crates/api` |
| [infra-engineer](.agents/agents/infra-engineer.md) | `infrastructure/aws`, `scripts/`, `.githooks/`, `.github/`, `dependencies`, every `justfile` |
| [architecture-reviewer](.agents/agents/architecture-reviewer.md) | read-only review against the architecture and the rules |
