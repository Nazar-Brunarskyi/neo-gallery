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

**Outcome.** Nothing yet.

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
