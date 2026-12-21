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

## D-36: The repository is public, and its GitHub Releases carry the apps

Status: decided, 2026-12-21
Spec: "Delivery: deploying the service and releasing the apps: design", `2026-12-21-delivery-deploys-and-releases.md`, kept out of git by D-31

**Before.** The repository on GitHub was private. The architecture file at e5bd7f1 said nothing about where the apps are published; under "Tooling" it said "**Signing.** None for now: only the owner installs the apps."

**Decision.** The owner decided on 2026-12-21 that the repository becomes public and that releases are published in it. Three approaches were weighed for where releases live. A is this repository, made public: one place, and GitHub Actions minutes are free, but the code and its history are public. B is a separate public repository that holds only releases: the code stays private, at the price of two repositories and a token between them. C is a token inside the app that reads a private repository: the token gives read access to the code to anyone with the binary, and it expires. The owner chose A.

**Agreed.** The owner chose public and releases in it, and, answering the spec's open question, that the switch is the first task of the work. The rest is the author's. The switch comes first because the GitHub environment `aws` (P-13) and free Actions minutes both depend on it. Before the switch, the history is checked again over every branch and tag that exists on GitHub: no key, no `.env`, no personal address or path. Once public, the history stays public. The apps and their update files are published as GitHub Releases of this repository; how is recorded in [the release decisions](releases.md) (D-37, D-38, D-42, D-43, D-44, P-16).

**Done.** 2026-12-21: the history of every branch and tag on GitHub was checked and held no key, no `.env` and no personal address or path, and the repository was made public; `gh repo view` confirmed it.

**Changed.** 2026-12-21: the code and its whole history are public, including the commits that `refs/pull/1/head` still keeps (see *Outcome* of D-31 in [the process decisions](process.md)).

**Outcome.** Nothing yet.

## D-39: The folder infra/ is named infrastructure/

Status: decided, 2026-12-21
Spec: "Delivery: deploying the service and releasing the apps: design", `2026-12-21-delivery-deploys-and-releases.md`, kept out of git by D-31

**Before.** The infrastructure lived in `infra/aws/`. The architecture file at e5bd7f1 showed `infra/aws/` under "Components", with `permissions/`, `app/` and `scripts/`, and named the zone `aws` (`infra/aws/`) under "Tooling".

**Decision.** The owner decided on 2026-12-21 that the folder `infra/` is renamed `infrastructure/`. The alternatives and the reason are not recorded.

**Agreed.** The owner chose the rename. The rest is the author's, from the spec and the plan, and restates the documentation rule where it says so. Only the folder changes. The zone is still called `aws` and the recipes are still `just aws ...`. The names `infra` that are not the folder stay: the tool group `infra` in `dependencies`, the rule file `infra.md`, the skill `deploying-aws-infra` and the role `infra-engineer`. The decision entries written before the rename keep the old path `infra/` in their text, because *Before*, *Decision* and *Agreed* are never edited. The rename is its own commit, the first of the work, so that every later diff is readable.

**Done.** 2026-12-21: commit df92689 moved the folder with `git mv` and replaced the path in the root `justfile`, `pnpm-workspace.yaml`, `.env.example`, `README.md`, `AGENTS.md`, `.agents/ARCHITECTURE.md`, the rules `infra.md`, `server.md` and `tooling.md`, the skills `adding-just-recipes` and `deploying-aws-infra`, the role `infra-engineer`, and the files `AGENTS.md`, `scripts/common.sh` and `scripts/permissions-up.sh` inside the folder.

**Changed.** 2026-12-21: the infrastructure lives in `infrastructure/aws/`; the zone and its recipes keep the name `aws`.

**Outcome.** Nothing yet.

## D-40: Every GitHub Actions workflow is started by hand

Status: decided, 2026-12-21
Spec: "Delivery: deploying the service and releasing the apps: design", `2026-12-21-delivery-deploys-and-releases.md`, kept out of git by D-31

**Before.** The repository had no `.github/` folder and no workflow. The architecture file at e5bd7f1 put the checks on the owner's machine: under "Tooling", the `pre-commit` hook runs `scripts/pre-commit.sh`, and the tests run in the commit procedure and in `just ci`.

**Decision.** The owner decided on 2026-12-21 that every workflow is started by hand: none runs on a push, a pull request, a tag or a schedule. The alternatives and the reason are not recorded. The check that enforces it is the author's call P-17.

**Agreed.** The owner chose that every workflow is started by hand and none runs on a push, a pull request, a tag or a schedule. The rest is the author's: the mechanics, which follow from GitHub, and the check and the pinning of actions, which are P-17. Every workflow has one trigger, `workflow_dispatch`: the owner opens Actions, picks the workflow, picks the branch and presses "Run workflow". GitHub shows that button only for a workflow file that is on `main`. Because nothing runs on a pull request, GitHub cannot refuse a merge for failing checks; the checks before a merge stay where they were: the pre-commit hook and `just ci` on the machine, and `validate` (D-41) when the owner starts it. The check of P-17 and an invariant I-16, "Every GitHub Actions workflow is started by hand", are added with it.

**Done.** 2026-12-21: `scripts/check-workflows.sh` behind `just check-workflows` fails on any trigger but `workflow_dispatch`; its tests are under `scripts/tests/`, it runs in `just ci` and in the pre-commit script, and invariant I-16 records it.

**Changed.** 2026-12-21: the rule holds for the workflow files of this repository. A pull request from a fork can still bring a workflow file of its own, which GitHub runs with a read-only token and no secrets; see P-17 and open question 4 of the architecture file. 2026-12-21: only collaborators may open a pull request now (D-46), so a fork cannot bring a workflow file in a pull request, and open question 4 is closed; a pull request is checked by starting `validate` by hand on its branch.

**Outcome.** Nothing yet.

## D-41: A workflow validate, started by hand on any branch, runs the tests and builds what a deploy builds

Status: decided, 2026-12-21
Spec: "Delivery: deploying the service and releasing the apps: design", `2026-12-21-delivery-deploys-and-releases.md`, kept out of git by D-31

**Before.** The repository had no workflow. The architecture file at e5bd7f1 left every check to the owner's machine: the pre-commit hook, and `just ci`.

**Decision.** The owner decided on 2026-12-21 that a workflow `validate`, started by hand on any branch, runs all the tests and builds everything a deploy or a release would build, so that the owner can look before deploying. The alternatives are not recorded.

**Agreed.** The owner chose what the workflow does and why. How it does it is the author's (P-14): `.github/workflows/validate.yml` runs on the branch the owner picked. It installs the tools, runs `just ci`, builds the Lambda zip and runs `cdk synth`. It uses no secret and changes nothing anywhere. As the apps appear, it builds them too. There are no Docker images to build, because the Lambda is a zip (D-10). The deploy workflow does not run `validate` first; the owner runs it when they want to look before deploying. How the workflows install tools is left to the builder.

**Done.** 2026-12-21: `.github/workflows/validate.yml` runs `just install`, `just ci`, `just server build` and `just aws build` on `ubuntu-latest`, with no secret and no environment. It has not run yet.

**Changed.** 2026-12-21: validate runs on the self-hosted runner on the owner's Mac, by the label `neo-validate`, and uses the Mac's tools instead of installing them (D-57, P-25).

**Outcome.** 2026-12-21: the first run, on `main` at commit 35e0dbb, on the owner's Mac, passed in 61 seconds for the whole job: `just ci`, the Lambda zip and `cdk synth` of both stacks.

## P-17: A check fails when a workflow has a trigger other than a start by hand

Status: proposed, 2026-12-21
Spec: "Delivery: deploying the service and releasing the apps: design", `2026-12-21-delivery-deploys-and-releases.md`, kept out of git by D-31

**Before.** The repository had no workflow and no check of workflow files. The commit hook ran `sh -n`, `check-agents`, `check-docs` and the lint of the touched zones.

**Decision.** A call of the author, which the owner may overturn: a check fails when a workflow file has any trigger other than a start by hand, and it runs in `just ci` and in the pre-commit hook. D-40 is then enforced for the workflow files of this repository, not remembered. The check does not reach a pull request from a fork: GitHub runs the workflow files of the pull request itself, so a fork that adds its own file gets a run here, with a read-only token and no secrets, and by default only a first-time contributor needs approval. The owner therefore makes every external contributor need approval, and a self-hosted runner (D-44) is not safe on this check alone. No other approach is recorded.

**Agreed.** `scripts/check-workflows.sh`, behind a recipe `just check-workflows`, fails when a file under `.github/workflows/` names any trigger other than `workflow_dispatch`. It joins `just ci` and the pre-commit hook, and has tests under `scripts/tests/`. A new invariant records it: "I-16: Every GitHub Actions workflow is started by hand." The script, the recipe and the invariant are added with it. Every third-party action in a workflow is pinned to a commit. The owner sets the repository setting Settings, Actions, General, "Approval for running fork pull request workflows from contributors" to "Require approval for all external contributors". The self-hosted runner of D-44, when it is built, is registered to this repository alone and used by one workflow; before it is added, it must be closed to pull requests from forks, and how is an open question for stage 3.

**Done.** 2026-12-21: the script `scripts/check-workflows.sh` behind `just check-workflows` was built with its tests under `scripts/tests/`, in `just ci` and in the pre-commit script; it also fails on an action not pinned to a full commit SHA. Invariant I-16 was added. 2026-12-21: the check also reads workflow files whose name starts with a dot and every `action.yml` under `.github/actions/`, and fails on a form it does not know: a quoted or repeated top-level key, a second YAML document, and `uses` written in any form but `uses: <ref>`.

**Changed.** 2026-12-21: the owner set the approval for all external contributors and, beyond it, let only collaborators open a pull request (D-46); the open question about the self-hosted runner is closed by that for now. 2026-12-21: the self-hosted runner is built (D-47); it is online only while the owner runs it, and since it exists, keeping it closed to pull requests from forks is a standing condition rather than a step before adding it.

**Outcome.** Nothing yet.

## D-46: Only collaborators may open a pull request, and a run from an outside contributor waits for approval

Status: decided, 2026-12-21

**Before.** The repository was public (D-36) with GitHub's defaults: anyone could open a pull request, and a workflow run from a fork's pull request waited for approval only when the contributor was new. P-17 asked the owner to require approval for all external contributors, and open question 4 of the architecture file asked how the self-hosted runner of D-44 is closed to pull requests from forks. GitHub does not let a public repository of a personal account forbid forks, and a fork with no pull request runs nothing in this repository.

**Decision.** The owner decided on 2026-12-21 that only collaborators may open a pull request, and that a workflow run from a pull request of an outside contributor waits for the owner's approval. The owner first asked to forbid forks altogether, which GitHub does not allow here. No other alternative and no reason are recorded. The owner restated the rule that no workflow runs on a pull request: a pull request is checked by starting `validate` by hand on its branch (D-40, D-41).

**Agreed.** Two repository settings, set through the GitHub API on 2026-12-21 at the owner's request: `pull_request_creation_policy` is `collaborators_only` (Settings, General, Pull requests, "Collaborators only"), and the approval policy for fork pull request workflows is `all_external_contributors` (Settings, Actions, General, "Require approval for all external contributors"). The author's calls, which the owner may overturn: the second setting is kept as a second lock in case pull requests are opened to everyone again; and this closes open question 4 for now, so both settings must still hold when the self-hosted runner of D-44 is added.

**Done.** 2026-12-21: both settings were set through the GitHub API, and the architecture file and `infrastructure/aws/README.md` describe them.

**Changed.** Nothing yet.

**Outcome.** Nothing yet.

## D-50: The server's tests sit in their own file beside the code, and each feature is a module of its own

Status: decided, 2026-12-21
Spec: "Server code layout: a folder per feature, tests in their own file beside the code: design", `2026-12-21-server-test-files.md`, kept out of git by D-31

**Before.** The account server had one file of routes, `apps/server/src/app.rs`, with its four tests in an inline `mod tests` block at the bottom. There was no rule on where tests or features go.

**Decision.** The owner decided on 2026-12-21 that the tests of a Rust file are in a separate file named `<name>_test.rs`, in the same folder as the file they test, and that a feature of the server, such as sign-in, is a folder of its own (`src/auth/`) with its tests inside it. The options not taken are tests inline at the bottom of the file, tests in a separate `tests/` folder, and the name `auth.test.rs`. The reason is that everything of a feature, its tests included, is in one place.

**Agreed.** The scope is `apps/server` only. The mechanics are the author's calls, recorded as P-23.

**Done.** 2026-12-21: `/health` moved to `health.rs`, its tests to `health_test.rs` and `app_test.rs`, and the shared request helper to `testing.rs`, in commit 4872f64. The rule is in `.agents/rules/server.md`. Built in a linked worktree by subagents, as the owner asked.

2026-12-21: the branch was rebased on `main` before the merge, so 4872f64 is now 0a9dd76. The entries and the rule are in cdc29fb, with the review fixes in 18856fa and 50b33bd. The plan was "Server Code Layout Implementation Plan", `2026-12-21-server-test-files.md`, kept out of git by D-31.

2026-12-21: the branch was rebased again, after the deploy commands were merged into `main`. The ids are now c9bbea6 for the code, f953cbb for the entries and the rule, and e6d3208 and 5f66cf9 for the review fixes.

**Changed.** Every server feature is added as a module with its test files beside it.

**Outcome.** Nothing yet.

## P-23: How the server's test files and feature modules are written

Status: proposed, 2026-12-21
Spec: "Server code layout: a folder per feature, tests in their own file beside the code: design", `2026-12-21-server-test-files.md`, kept out of git by D-31

**Before.** D-50 fixed where tests and features go, not how they are written. The server had no test file and no feature module.

**Decision.** The author's calls, which the owner may overturn:

- (a) A test file is declared at the end of the file it tests as `#[cfg(test)] #[path = "<name>_test.rs"] mod tests;`. `#[path]` makes the test module a child of the tested module, so it sees private items with `use super::*`; a sibling module would see only `pub(crate)` items. `#[cfg(test)]` keeps it out of the Lambda package.
- (b) The name `auth.test.rs` is not used. A dot is not allowed in a module name, so it would work only through `#[path]` and would read as a mistake.
- (c) A feature with one file stays one file, `src/<name>.rs`, and becomes a folder when it gets a second file. The folder's root is `mod.rs`, not `<name>.rs` beside the folder. `mod.rs` keeps everything of the feature inside its folder, which the owner asked for.
- (d) `mod.rs` holds only module declarations and `pub fn router()`. The HTTP tests of the feature's routes go in `router_test.rs`, because a file named `mod_test.rs` says nothing.
- (e) Each feature exposes `pub fn router() -> Router`, and `src/app.rs` only joins the routers. One place then shows every route, and each feature owns its own.
- (f) Helpers that several test files share live in `src/testing.rs`, declared `#[cfg(test)] mod testing;` in `main.rs`. The request helper `call` moves there, so it is not copied into each test file.
- (g) There is no `src/lib.rs` and no `tests/` folder. Tests inside the crate reach `app()` directly, and a `tests/` folder would need a `lib.rs` and is what the owner chose against.
- (h) The rule covers `apps/server` only. `crates/` is another zone with its own role, and its crates are empty stubs, so a rule for them now would describe nothing.
- (i) The rule is tagged `[review]`, with no automated check now. A check for an inline `mod tests {` block can be added later as a `just` recipe, when there is more than one file to check.
- (j) The names inside a feature folder (handlers, service, repository, extractors) are not fixed now. They are designed with sign-in, the first feature that has them.

**Agreed.** The owner approved the design with these calls and may overturn any of them.

**Done.** 2026-12-21: `/health` was the first feature moved to this layout, in commit 4872f64.

2026-12-21: after the rebase on `main`, 4872f64 is 0a9dd76. This entry is in cdc29fb, with the review fixes in 18856fa and 50b33bd.

2026-12-21: after a second rebase on `main`, the code is c9bbea6, this entry f953cbb, and the review fixes e6d3208 and 5f66cf9.

**Changed.** 2026-12-21: in (c), "a second file" means a second file of code; test files do not count. The rule in `.agents/rules/server.md` says so.

**Outcome.** Nothing yet.

## D-45: The rules for React and for the organisation of files are taken from the owner's Hotovo project

Status: decided, 2026-12-21
Spec: "React code style: components, hooks and where files live: design", file `2026-12-21-react-code-style.md`

**Before.** The repository had no React code. `.agents/rules/ui.md` said where the shared UI may run and that it holds no business logic (I-8, I-9); nothing said how a component, a hook or a helper is built, named or placed.

**Decision.** The rules for React and for the organisation of files are taken from another project of the owner, a restaurant-ordering web app named Hotovo at the time, where they were already written down and enforced by lint. Writing new rules for this repository was not considered. The reason is not recorded.

**Agreed.** A component is a view, its logic a holder and hooks; props are typed by `IProps`; every interface is named `I<Name>`; a function takes one argument; a component, a hook and a helper each have a folder of their own; a file sits next to its only user; a file has at most 1000 lines. Which code the rules cover is P-18, so this decision binds no other zone. The owner approved the spec on 2026-12-21 together with the author's calls, which are P-18, P-19 and P-20.

**Done.** `.agents/rules/components.md` and `.agents/rules/code-style.md`, the two rows in `AGENTS.md`, the links in the nested `AGENTS.md` files of `packages/`, `apps/web` and `apps/desktop`, the `ui-engineer` role, and the "Code style" item under "Tooling" in `.agents/ARCHITECTURE.md`. Task 1 of the plan `2026-12-21-react-code-style.md` writes them. 2026-12-21: carried out in commit 7759df5. 2026-12-21: merged into `main` in commit 9add063, with the fix 35e0dbb.

**Changed.** 2026-12-21: an agent that writes or reviews React code reads two more guides. No code changed: there is none yet.

**Outcome.** Nothing yet.

## P-18: The React code style is two rule files, changed only where the projects differ

Status: proposed, 2026-12-21
Spec: "React code style: components, hooks and where files live: design", file `2026-12-21-react-code-style.md`

**Before.** D-45 took the rules from a project built on Next.js with a database library and shadcn. This repository has Vite, Tauri and a Rust core behind `packages/platform`, and no React code yet.

**Decision.** Both rule files of the source are carried over whole, as `.agents/rules/components.md` and `.agents/rules/code-style.md`, and their text is changed only where the projects differ. They cover `packages/`, `apps/web` and `apps/desktop/src`; the CDK app is not covered. Not chosen: one file, or adding to `ui.md`, which would put two subjects in one file; a short rewrite, which loses the examples and the edge cases; a copy as is, which describes Next, shadcn and a database that do not exist here. Proposed by the author and approved with the spec, not confirmed by the owner as decided.

**Agreed.** A screen replaces the source's page and lives in `packages/ui/src/screens/`; the source's `_components/` level is dropped. A view imports only types from `packages/platform`; a holder, a hook and an app's entry file may import anything from it. In `packages/platform` one file may implement several platform calls. The split into view and holder holds from the first component. Tests sit beside what they test; the test runner is not chosen here. Dropped, because the repository has no such thing: Next's file names and server actions, `queries/`, the shadcn exemptions, translations beside the component, import aliases. The source's rules on translations, theme, permissions, git and documentation are not taken.

**Done.** The two rule files. Task 1 of the plan `2026-12-21-react-code-style.md` writes them. 2026-12-21: carried out in commit 7759df5. 2026-12-21: the README of apps/web and of apps/desktop also say that generating the project adds to the code style guide the rule on how a shared component is imported, which this decision left out with the import aliases. 2026-12-21: the final review of the branch found the placement table and the fourth question of `components.md` at odds about a component that several components of one screen use; with the owner's approval, the table, that question, the rule on where a hook lives and the rows `components/` and `hooks/` of the package layout in `code-style.md` now say what the dropped `_components/` level meant: it lives in the nearest component or screen that holds all its users, and only what several screens use goes to `packages/ui/src/`. 2026-12-21: merged into `main` in commit 9add063, with the fix 35e0dbb.

**Changed.** 2026-12-21: "a holder, a hook and an app's entry file may import anything from it" is narrowed by D-51, which was decided on `main` while this entry was on its branch: a holder and a hook use the interface's calls and types, and only an app's `src/main.tsx` imports the web or the Tauri implementation.

**Outcome.** Nothing yet.

## P-19: The code style is enforced by review until the first React project is generated

Status: proposed, 2026-12-21
Spec: "React code style: components, hooks and where files live: design", file `2026-12-21-react-code-style.md`

**Before.** The repository had no React project and no ESLint. The source enforces the rules with stock ESLint rules and with its own plugin of five rules.

**Decision.** Every rule is tagged `[review]`. "Checks" in `.agents/rules/code-style.md` names the lint rule that takes each one over, and generating the first React project wires them. Not chosen: copying the plugin and wiring a root ESLint now, which adds a JavaScript toolchain to a repository with no JavaScript to check; review only, for good, since the source shows these rules are cheap to check and are broken without a check. Proposed by the author and approved with the spec, not confirmed by the owner as decided.

**Agreed.** The `README.md` of `apps/web` and of `apps/desktop` say that generating the project includes wiring the checks. Two checks are new compared with the source: a view calls no stateful hook, and a view imports no value from `packages/platform`.

**Done.** The table "Checks" in `.agents/rules/code-style.md` and the sentence in the `README.md` of `apps/web` and of `apps/desktop`. Task 1 of the plan `2026-12-21-react-code-style.md` writes them. 2026-12-21: carried out in commit 7759df5. 2026-12-21: merged into `main` in commit 9add063, with the fix 35e0dbb. 2026-12-21: wired, with the root ESLint config, the plugin in `tools/eslint/` and `just test-lint-rules`, by Task 7 of the plan `2026-12-21-app-skeletons-and-deploys.md`.

**Changed.** Nothing yet.

**Outcome.** Nothing yet.

## P-20: packages/shared is created when it is first needed

Status: proposed, 2026-12-21
Spec: "React code style: components, hooks and where files live: design", file `2026-12-21-react-code-style.md`

**Before.** `packages/` held `ui` and `platform`, both empty. The source has a shared library for what two or more of its projects use.

**Decision.** `packages/shared` is not created now. `.agents/rules/code-style.md` names it as the place for what two or more projects use and none of them owns, and says that the change which first needs it creates it and adds it to "Components" in the architecture file. Not chosen: creating the empty package now. The reason: most shared things here have an owner, such as the types of the platform calls, which belong to `packages/platform`. Proposed by the author and approved with the spec, not confirmed by the owner as decided.

**Agreed.** It imports nothing from React, from Node, from Tauri or from another workspace package.

**Done.** The section on `packages/shared` in `.agents/rules/code-style.md`. Task 1 of the plan `2026-12-21-react-code-style.md` writes it. The package itself is not created. 2026-12-21: carried out in commit 7759df5. 2026-12-21: merged into `main` in commit 9add063, with the fix 35e0dbb.

**Changed.** Nothing yet.

**Outcome.** Nothing yet.

## D-58: Every function is an arrow function, components included

Status: decided, 2026-12-21

**Before.** D-45 took the rules from the owner's other project, where components, hooks and helpers are function declarations, and the two guides and their examples were written so. No rule chose between a declaration and an arrow function.

**Decision.** Every function in the code the two guides cover is an arrow function assigned to a `const`: components, hooks, helpers and the small functions of a component file. Not chosen: declarations, as in the source; arrows for components only, which would leave two forms side by side in one file. The owner asked for arrow components and, on the author's advice, extended it to every function. Why arrows rather than declarations is not recorded.

**Agreed.** A component types its parameter, `props: IProps`, and writes out its return type; it is never typed with `React.FC`. A class keeps its methods and its constructor. In a file of several functions the small ones come above the one that uses them, since an arrow is not hoisted. An exemption from the one-argument rule keeps its comment above the `const`. Lint takes the rule over when the first React project is generated (P-19): `func-style` set to `expression`, `no-restricted-syntax` on a function expression outside a class, and `@typescript-eslint/no-restricted-types` on `React.FC`.

**Done.** The section "Arrow functions" in `.agents/rules/code-style.md`, the section "How a component is written" in `.agents/rules/components.md`, the examples of both guides, two rows of "Checks", and the "Code style" item in `.agents/ARCHITECTURE.md`. 2026-12-21: carried out on the branch `worktree-work+react-code-style`, in the commit that records this decision. 2026-12-21: that commit is 8829a9c. 2026-12-21: merged into `main` in commit 9add063, with the fix 35e0dbb.

**Changed.** 2026-12-21: an agent writes every new function as an arrow function. No code changed: there is none yet. 2026-12-21: numbered D-46 on its branch and renumbered D-58 when the branch was merged into `main`, where D-46 was already taken.

**Outcome.** Nothing yet.

## P-28: The React toolchain: shadcn in its Tailwind v3 form in a folder of its own, the lint rules wired with the project's plugin, packages @neo/ui and @neo/platform

Status: proposed, 2026-12-21
Spec: "App skeletons: one button through the core on web, desktop and Android, and a deploy for each: design", `2026-12-21-app-skeletons-and-deploys.md`, kept out of git by D-31

**Before.** The architecture file at 95161c3 said, under "The web version on Windows 7": "Shared UI stays within that bar: Tailwind v3, and `eslint-plugin-compat` in the lint. `[proposed]`" and, under "Tooling", that review catches a violation of the code style "until the first React project is generated, which wires the lint rules (P-19)". The repository had no React project and no ESLint, and P-18 had dropped the source project's shadcn exemptions because the repository had no shadcn.

**Decision.** Three calls of the author, approved with the spec, which the owner may overturn; they carry out D-60. (k) shadcn is used in its Tailwind v3 form: the CLI pinned to the release that still writes v3, the `new-york` style, colours as HSL variables. The reason: Tailwind v4 and the colours shadcn now writes (`oklch`, `color-mix`) need Chrome 111, and the floor is Chrome 109 and Firefox ESR 115 (I-11). (l) The files the shadcn CLI writes live in `packages/ui/src/shadcn/`, in the CLI's own layout and style, exempt from the code-style rules; everything written by hand follows them. Two approaches were weighed. A, in their own folder, exempt. B, rewritten to the house style: each component moved to `<name>/index.tsx`, arrow functions, `IProps`, and every `shadcn add` and every update then rewritten by hand again. A was chosen: the CLI rewrites those files, the source project of the rules exempts them the same way, and a folder of their own keeps the exemption one line. (m) The lint rules of "Checks" in `.agents/rules/code-style.md` are wired in this project: a root ESLint config and the project's own plugin, ported from the source project with its tests, plus the one rule that project does not have, that a view calls no stateful hook. The reason: the `README.md` of `apps/web` and of `apps/desktop` and P-19 say that generating the first React project wires them. The packages are named `@neo/ui` and `@neo/platform`; no reason or other name is recorded for that.

**Agreed.** The ESLint config is a flat config at the root. The plugin of local rules lives in `tools/eslint/`, which joins the pnpm workspace; `eslint-plugin-compat` is set to the two floor browsers; Prettier formats, and Vitest with Testing Library tests. `just web lint` and `just desktop lint` run ESLint and `tsc` over their app and over `packages/`. "Checks" in the code-style guide stops saying that nothing in it is wired, P-19 gains its *Done*, and the guide gains the import rule that the two `README.md` files ask for. The first shadcn component is `Button`. The Prettier settings are left to the builder.

**Done.** 2026-12-21: the lint rules of (m) are wired, with the root `eslint.config.mjs`, the plugin in `tools/eslint/` with its tests, and the recipe `just test-lint-rules`, by Task 7 of the plan `2026-12-21-app-skeletons-and-deploys.md`. (k), (l) and the packages are not done yet. `just web lint` and `just desktop lint` will run ESLint when those zones exist; no `just` recipe runs it yet, so today the command is `pnpm exec eslint <paths>`. 2026-12-21: the root pins TypeScript 6.0.3 because typescript-eslint 8.76 accepts only versions below 6.1; the CDK app keeps 7.0.2, isolated by pnpm; the pin goes when typescript-eslint supports TypeScript 7. 2026-12-21: (k) and (l) are done: `shadcn@2.3.0` wrote `Button` into `packages/ui/src/shadcn/ui/`, in the CLI's layout, and the folder is ignored by ESLint. The CLI's `components` folder is named `ui/` there, because `local/private-components` treats any `components/` folder as private. The theme is HSL variables with no `oklch` and no `color-mix`. The package `@neo/ui` exists, by Task 9 of the plan; `@neo/platform` was added by Task 8. The code-style guide gained the import rule of the two `README.md` files.

**Changed.** Nothing yet.

**Outcome.** Nothing yet.
