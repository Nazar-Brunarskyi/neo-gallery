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
