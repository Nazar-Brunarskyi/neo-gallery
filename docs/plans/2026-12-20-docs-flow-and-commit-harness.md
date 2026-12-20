# Documentation, Work Flow and Commit Harness Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Give the repository a `docs/` folder with a feature catalog and a full decision history, a fixed path from spec to code, checks that run before every commit, and a local Graphify knowledge graph.

**Architecture:** Plain Markdown under `docs/`, verified by one POSIX sh checker. The mechanical checks are tracked git hooks that call sh scripts and `just` recipes; the review is a skill agents follow. Graphify stays outside git and is refreshed by the same hooks.

**Tech Stack:** POSIX sh and awk, `just`, git hooks through `core.hooksPath`, Markdown, Graphify 0.9.40, the Superpowers plugin.

**Spec:** [docs/specs/2026-12-20-docs-flow-and-commit-harness.md](../specs/2026-12-20-docs-flow-and-commit-harness.md). Read it before any task: the plan names sections of it instead of repeating them.

**Status:** carried out on 2026-12-20.

## Global Constraints

- Everything written into the repository is in English (D-20).
- Scripts are POSIX sh: no bash-only syntax. Each starts with `set -eu` unless the task says otherwise, quotes every path, and uses no absolute path. The repository folder is `NeO Gallery`, with a space.
- Scripts are called as `sh path/to/script.sh`, never by bare path. Every `just` recipe has a one-line comment above it.
- Agent files live under `.agents/` (D-19). `.claude/` holds links and `settings.json` only. `CLAUDE.md` stays the single line `@AGENTS.md`.
- `scripts/check-agents.sh` checks every relative Markdown link in every `.md` file, **including links inside code blocks**. Never write a Markdown link whose target does not exist relative to that file. In a template or an example, describe the link in words.
- Say *viewing* or *thumbnail*, never *preview*.
- Decision ids are never reused or renumbered. The next free id is D-27.
- Never run `graphify install`, `graphify hook install` or `graphify claude install`, and never commit with `--no-verify`.
- Nothing is pushed. Merging into `main` is asked of the owner at the end.

## How each task ends

The session that runs the plan commits; implementer subagents do not commit and do not start reviewers. For every task:

1. Stage the task's files by name.
2. Run the checks that exist at that point: `just check-agents` always; `just test-scripts` from Task 1; `just check-docs` from Task 3; `just pre-commit` from Task 5 (it then replaces the first and third).
3. The repository's review: the `architecture-reviewer` role reads `git diff --cached` (spec section 7, step 3).
4. Commit as staged. A secret in the change, or a conflict with a `[decided]` item, stops the commit and goes to the owner.
5. Findings are fixed in a second commit, `Fix review findings: <subject>`, which the reviewer reads once.
6. Superpowers' task review runs over the task's commits. What it finds is fixed and committed the same way.

Commit messages are plain English sentences and end with the attribution trailer the session provides.

## What approving this plan authorises

- Installing `just` with `sh scripts/deps.sh install base` (Task 0).
- Creating the branch `work/docs-flow-and-commit-harness`.
- The nine commits listed in the tasks, and their fix commits.
- Setting `core.hooksPath` in this clone and building the local graph.

## Review Focus

1. **A path with a space.** Every script must work from a root whose name contains a space. Pinned by the fixture root in Tasks 1, 5 and 7.
2. **A template inside a code block.** A fenced example of an entry or of a feature file must not be read as a real heading or a real id. Pinned in Task 1 (case 19).
3. **A staged deletion or rename.** `pre-commit.sh` must not run `sh -n` on a file that no longer exists. Pinned in Task 5 (case 9).
4. **`just` missing from `PATH`** (a graphical git client has a short one). The hook must say what to install and refuse the commit, not fail with "command not found". Pinned in Task 5 (case 10).
5. **A graph refresh must never fail a git command**: no graph, no `graphify`, an unknown hook name. Pinned in Task 7 (cases 1 to 4).

---

### Task 0: Tools, branch, spec and plan

**Files:**
- Commit: `docs/specs/2026-12-20-docs-flow-and-commit-harness.md`, `docs/plans/2026-12-20-docs-flow-and-commit-harness.md`

- [x] **Step 1: Install `just`**

Run: `sh scripts/deps.sh install base`, then `sh scripts/deps.sh check base`
Expected: every row reads `ok`.

- [x] **Step 2: Record the baseline**

Run: `just check-agents`, `just lint`, `just test`
Expected: `check-agents: ok (7 rules, 5 skills, 6 roles)`; lint and test pass. If lint or test fails before any change, stop and tell the owner: it is not this plan's to fix.

- [x] **Step 3: Create the branch**

Run: `git switch -c work/docs-flow-and-commit-harness`

- [x] **Step 4: Commit the spec and the plan**

Subject: `Add the spec and plan for docs, the work flow and the commit harness`

---

### Task 1: The documentation checker

**Files:**
- Create: `scripts/check-docs.sh`
- Create: `scripts/tests/lib.sh`, `scripts/tests/run.sh`, `scripts/tests/check-docs.test.sh`
- Modify: `justfile` (recipes `check-docs`, `test-scripts`; `test` gains `test-scripts`)

**Interfaces:**
- Produces: `sh scripts/check-docs.sh [root]`. `root` defaults to the repository root (the script's folder, one level up). On success it prints `check-docs: ok (<F> features, <E> entries, <S> specs)` and exits 0. On failure it prints one `FAIL  <message>` line per problem to stderr, then `check-docs: <N> problem(s)`, and exits 1. It reports every problem, not only the first.
- Produces: `scripts/tests/lib.sh`, sourced by every test file:
  - `new_root` prints the path of a fresh folder named `a root with spaces` inside a temporary folder that is removed on exit.
  - `expect_ok <label> <command...>` passes when the command exits 0.
  - `expect_fail <label> <stderr substring> <command...>` passes when the command exits non-zero and its stderr contains the substring.
  - `finish` prints `<passed> passed, <failed> failed` and exits 1 if any case failed.
- Produces: `sh scripts/tests/run.sh` runs every `scripts/tests/*.test.sh`, prints `ok    <file>` or `FAIL  <file>` for each, and exits 1 if any failed.
- Produces: recipes `just check-docs` (`sh scripts/check-docs.sh`) and `just test-scripts` (`sh scripts/tests/run.sh`), both in group `check`.

**What the checker reads.** All of it skips fenced code blocks (lines between a pair of lines that start with three backticks).

| Area | Rule | Message (after `FAIL  `) |
|---|---|---|
| `docs/features/<name>/` | has `feature.md` | `docs/features/<name>: feature.md is missing` |
| | has `decisions.md` | `docs/features/<name>: decisions.md is missing` |
| `docs/features/README.md` | contains `(<name>/feature.md)` for every folder | `docs/features/README.md: no row for '<name>'` |
| | every `(<x>/feature.md)` in it has a folder | `docs/features/README.md: row '<x>' points to no folder` |
| `feature.md` | has a line `Status: <v>`, `<v>` one of `planned`, `in progress`, `live`, `removed` | `<file>: Status must be one of planned, in progress, live, removed` |
| | has `## How it works`, `## Rules and edge cases`, `## Where it runs`, `## Decisions` | `<file>: heading '<heading>' is missing` |
| entry files: `docs/features/*/decisions.md`, `docs/decisions/*.md` except `README.md` | every `## ` heading is `## D-nn: <title>` or `## P-nn: <title>` (two or more digits) | `<file>: heading '<text>' is not '## D-nn: title' or '## P-nn: title'` |
| an entry (from its heading to the next) | has a line starting `Status: ` | `<file>: <id> lacks 'Status:'` |
| | a `D-` id has `Status: decided, ` or `Status: superseded by ` | `<file>: <id>: a D- id must be 'decided' or 'superseded by'` |
| | a `P-` id has `Status: proposed, ` | `<file>: <id>: a P- id must be 'proposed'` |
| | has a line starting with each of `**Before.**`, `**Decision.**`, `**Agreed.**`, `**Done.**`, `**Changed.**`, `**Outcome.**` | `<file>: <id> lacks '**Done.**'` (the missing part) |
| all entries | an id appears once | `<id> has two entries: <file> and <file>` |
| `docs/features/README.md`, `docs/decisions/README.md` | exist | `<file> is missing` |
| `docs/decisions/README.md` | a log row is a table row whose first cell is the id written as a Markdown link, and the link's target is the entry's file; every entry has one | `<id> (<file>) has no row in docs/decisions/README.md` |
| | every log row has an entry | `log row <id> has no entry` |
| | the link's target, resolved from `docs/decisions/`, is the file that holds the entry | `log row <id> points to <target> but the entry is in <file>` |
| | the fourth column is a date `YYYY-MM-DD`, never earlier than the row above | `log rows are not in date order at <id>` |
| `docs/specs/*.md` | has a line `| Status | <v>`, `<v>` starting with `draft`, `approved`, `implemented` or `superseded` | `<file>: no '| Status |' row with draft, approved, implemented or superseded` |
| `AGENTS.md`, `.agents/**/*.md` | every `D-nn` or `P-nn` not preceded by a letter or digit is in the log | `<file>: cites <id>, which is not in the log` |

A `decisions.md` with no entries is valid.

- [x] **Step 1: Write `scripts/tests/lib.sh` and `scripts/tests/run.sh`** to the interfaces above.

- [x] **Step 2: Write the failing tests in `scripts/tests/check-docs.test.sh`**

A function `good_tree <root>` writes the smallest valid tree: a catalog with one row for `viewing`; `docs/features/viewing/feature.md` and `decisions.md` with one entry `D-16`; `docs/decisions/README.md` with rows for `D-16` (2026-12-19) and `P-01` (2026-12-19); `docs/decisions/platforms.md` with the entry `P-01`; `docs/specs/2026-01-01-x.md` with `| Status | approved |`; an `AGENTS.md` that cites `D-16`; `.agents/rules/a.md` that cites `P-01`. Each case starts from a fresh `good_tree`, makes one change and asserts:

```sh
root=$(new_root); good_tree "$root"
rm "$root/docs/features/viewing/feature.md"
expect_fail "feature.md missing" "docs/features/viewing: feature.md is missing" \
    sh scripts/check-docs.sh "$root"
```

| # | Change to the good tree | Expectation |
|---|---|---|
| 1 | none | exit 0, stdout `check-docs: ok (1 features, 2 entries, 1 specs)` |
| 2 | delete `feature.md` | `feature.md is missing` |
| 3 | delete `decisions.md` | `decisions.md is missing` |
| 4 | add `docs/features/upload/` with both files, no catalog row | `no row for 'upload'` |
| 5 | add a catalog row linking `ghost/feature.md` | `row 'ghost' points to no folder` |
| 6 | `Status: done` in `feature.md` | `Status must be one of planned, in progress, live, removed` |
| 7 | remove `## Where it runs` | `heading '## Where it runs' is missing` |
| 8 | add `## Notes` to `decisions.md` | `is not '## D-nn: title' or '## P-nn: title'` |
| 9 | remove the `**Done.**` line of D-16 | `D-16 lacks '**Done.**'` |
| 10 | remove the `Status:` line of D-16 | `D-16 lacks 'Status:'` |
| 11 | `Status: decided, 2026-12-19` under P-01 | `P-01: a P- id must be 'proposed'` |
| 12 | `Status: proposed, 2026-12-19` under D-16 | `D-16: a D- id must be 'decided' or 'superseded by'` |
| 13 | copy the D-16 entry into `platforms.md` | `D-16 has two entries` |
| 14 | remove the D-16 log row | `has no row in docs/decisions/README.md` |
| 15 | add a log row for `D-99` | `log row D-99 has no entry` |
| 16 | point the D-16 log row at `platforms.md` | `log row D-16 points to` |
| 17 | date the first log row 2026-12-21 | `log rows are not in date order at` |
| 18 | remove the status row of the spec | `no '| Status |' row` |
| 19 | add a fenced block holding `## Example` and `D-88` to `decisions.md` and to `.agents/rules/a.md` | exit 0 |
| 20 | cite `D-77` in `AGENTS.md` | `AGENTS.md: cites D-77, which is not in the log` |
| 21 | replace the entries of `decisions.md` with `No decisions recorded yet.`, and remove the D-16 row and the D-16 citation | exit 0 |
| 22 | two problems at once (cases 2 and 15) | stderr holds both messages and `check-docs: 2 problem(s)` |
| 23 | delete `docs/decisions/README.md` | `docs/decisions/README.md is missing` |

- [x] **Step 3: Run the tests and see them fail**

Run: `sh scripts/tests/run.sh`
Expected: `FAIL  scripts/tests/check-docs.test.sh`, because `scripts/check-docs.sh` does not exist.

- [x] **Step 4: Write `scripts/check-docs.sh`** in the style of `scripts/check-agents.sh`: a `fail` function that appends to a temporary file, one block per area of the table, a result block at the end.

- [x] **Step 5: Run the tests and see them pass**

Run: `sh -n scripts/check-docs.sh && sh scripts/tests/run.sh`
Expected: `ok    scripts/tests/check-docs.test.sh`.

- [x] **Step 6: Add the recipes** `check-docs` and `test-scripts` to the root `justfile`, and add `test-scripts` to the `test` recipe.

Run: `just --list --list-submodules` and `just test-scripts`
Expected: both recipes are listed with their descriptions; the tests pass. `just check-docs` fails on the repository until Task 3; that is expected and it is not yet part of `ci`.

- [x] **Step 7: Commit**

Subject: `Add check-docs, the checker for the shape of docs/`

---

### Task 2: The feature catalog and the eight features

**Files:**
- Create: `docs/features/README.md`
- Create: `docs/features/<name>/feature.md` and `docs/features/<name>/decisions.md` for `storages`, `account`, `upload`, `folders`, `android-sync`, `viewing`, `thumbnails`, `metadata`

**Interfaces:**
- Consumes: the formats that `scripts/check-docs.sh` enforces (Task 1).
- Produces: the entry files that Task 3's log rows point to.

The catalog is a table with the columns Feature, Status, What the user can do. Every status is `planned`.

| Folder | Name | What the user can do | Source in `.agents/ARCHITECTURE.md` | Entries |
|---|---|---|---|---|
| `storages` | Storages | Connect an S3 bucket to the app, directly with keys or through an account. | "Storages", I-2, I-12 | D-06, D-07, P-07 |
| `account` | Account | Sign in to get the account's storages on this device; sign out to remove them. | "Storages", "The account server", I-1 | none |
| `upload` | Upload | Send photos and videos, or a whole folder with its subfolders, to a storage. | "What the app does", "The core", "The web version on Windows 7" | none |
| `folders` | Folders | Create a folder in a storage and add files to it. | "What the app does", I-6 | none |
| `android-sync` | Android sync | New photos on the phone upload by themselves into the phone's own folder. | "What the app does", "Storages" (assumptions) | D-26 |
| `viewing` | Viewing | Open a photo or play a video inside the app on every client. | "What the app does", "The core", "Thumbnails in detail" (viewing copies, HEVC) | D-16, D-21 |
| `thumbnails` | Thumbnails | See a small image for each file in a list instead of its name. | "Thumbnails in detail", "Deferred" | D-17, P-06 |
| `metadata` | Metadata | Albums, tags and search, kept as files in the bucket. Not built in the first version. | "What the app does", "Open questions" | D-18, D-22 |

- [x] **Step 1: Write the catalog and the eight `feature.md` files** to the template of spec section 2. Each describes the behaviour as designed, says under its status line that nothing is built yet, links to the sections and invariants of the architecture file instead of copying them, and lists its decision ids under `## Decisions` with a link to `decisions.md`.

- [x] **Step 2: Write the eight `decisions.md` files** to the entry format of spec section 3, with the sources and rules of spec section 5. A file with no entries holds a title and the line `No decisions recorded yet.`

The decisions of 2026-12-19 (D-06, D-07, D-16, D-17, D-18, P-06, P-07) have `**Before.** Nothing was built; this is part of the first design.` For D-21, D-22 and D-26, *Before* is what the architecture file said before commit `217fcdc`: read it with `git show e391999:.agents/ARCHITECTURE.md`. D-26's status line is `Status: decided, 2026-12-20 (was P-08, proposed 2026-12-19)`. *Done* names commit `e391999` (the skeleton) or `217fcdc` only where that commit really carried the decision out; otherwise it is `Nothing yet.` A part with no source is `Not recorded.`

- [x] **Step 3: Verify**

Run: `just check-agents`
Expected: `ok`. Then run `just check-docs` and read its output: the only failures allowed are `docs/decisions/README.md is missing`, `has no row in docs/decisions/README.md` (one per entry, ten in all), and `cites <id>, which is not in the log`. All three go away in Task 3.

- [x] **Step 4: Commit**

Subject: `Add the feature catalog and the eight feature folders`

---

### Task 3: The decision log moves to `docs/`

**Files:**
- Create: `docs/README.md`, `docs/decisions/README.md`
- Create: `docs/decisions/platforms.md`, `core.md`, `infrastructure.md`, `repository.md`, `process.md`
- Modify: `.agents/ARCHITECTURE.md` (the "Decision log" section, the sentence under the status list, "Components")
- Modify: `justfile` (`ci` gains `check-docs`)

**Interfaces:**
- Consumes: the entries of Task 2.
- Produces: the log, a table with five columns: the id as a Markdown link to the file that holds its entry; the decision in one line; `decided` or `proposed`; the date; and where it is recorded (`features/<name>` or `decisions/<topic>`, as plain text).

- [x] **Step 1: Write the four topic files** with the entries that spec section 5 assigns to them, by the same rules as Task 2. The one-line decisions and the dates come from the table in `.agents/ARCHITECTURE.md`.

- [x] **Step 2: Write `docs/decisions/process.md` with the entry D-27** (spec section 11): status `decided, 2026-12-20`, a `Spec:` line linking to the spec, *Before* describing the log table inside the architecture file and the absence of `docs/`, *Decision* naming the approaches A, B and C of the spec's first table and why B, *Agreed* listing the rules of spec sections 2 to 4, *Done* naming this plan and Tasks 1 to 3, *Changed* and *Outcome* as they stand.

- [x] **Step 3: Write `docs/decisions/README.md`**: two sentences on what the log is and how an entry is shaped (linking to `docs/README.md`), then the table with all 37 rows in date order: D-01 to D-19, P-01 to P-07 and P-09 to P-11 (2026-12-19), then D-20 to D-27 (2026-12-20).

- [x] **Step 4: Write `docs/README.md`**: what lives in `docs/` (the tree of spec section 1), how to read it, the two templates (feature file, decision entry) in fenced blocks with links described in words, the rules of spec section 3, and the table of spec section 8.

- [x] **Step 5: Change `.agents/ARCHITECTURE.md`**

- The sentence "The full list is in the decision log" links to `../docs/decisions/README.md`.
- The "Decision log" section keeps its heading and becomes a pointer of two or three lines: where the log is, where the full records are, and that the inline marks in this file stay.
- "Components" gains `docs/` with one line.
- The first paragraph no longer calls the file the single record of *why*; it describes the system as it is and links to `docs/` for the history.

- [x] **Step 6: Add `check-docs` to the `ci` recipe.**

- [x] **Step 7: Verify**

Run: `just check-docs` and `just check-agents`
Expected: `check-docs: ok (8 features, 37 entries, 1 specs)` and `check-agents: ok (7 rules, 5 skills, 6 roles)`.

- [x] **Step 8: Commit**

Subject: `Move the decision log to docs/ and record all 37 decisions in full`

---

### Task 4: The agent files learn about `docs/`

**Files:**
- Create: `.agents/rules/docs.md`, `docs/AGENTS.md`
- Modify: `AGENTS.md`, `.agents/README.md`, `README.md`
- Modify: `.agents/skills/recording-architecture-decisions/SKILL.md`, `.agents/agents/architecture-reviewer.md`

Load the skill `maintaining-agent-files` first.

- [x] **Step 1: Write `.agents/rules/docs.md`** with `paths:` frontmatter `docs/**`. One line per constraint, each tagged `[check: just check-docs]` or `[review]`:
  - a feature has `feature.md` and `decisions.md` and a catalog row `[check]`;
  - `feature.md` describes behaviour as it is today, is rewritten in the commit that changes the behaviour, and copies nothing from a decision or from the architecture file `[review]`;
  - a decision has one entry and one log row `[check]`;
  - *Before*, *Decision* and *Agreed* are never edited after they are written; *Done*, *Changed* and *Outcome* only gain dated lines `[review]`;
  - nothing is invented: `Nothing yet.` or `Not recorded.` `[review]`;
  - a reversal is a new decision `[review]`;
  - specs and plans are named `YYYY-MM-DD-<topic>.md`; a spec has the header table `[check]`;
  - no link syntax to a target that does not exist, also in examples `[check: just check-agents]`.
  It links to `docs/README.md` for the templates and ends with a "Done means" paragraph like the other rule files.

- [x] **Step 2: Write `docs/AGENTS.md`** in the shape of `apps/server/AGENTS.md`: the link to the rule and the commands `just check-docs`, `just check-agents`.

- [x] **Step 3: Change `AGENTS.md`**
  - The first core rule says: the architecture file describes the system as it is and marks every choice `[decided]` or `[proposed]`; every decision is listed in `docs/decisions/README.md` and recorded in full under `docs/`. The two sentences about what an agent does with each status stay.
  - A new core rule: a change that alters how a feature behaves updates that feature's files under `docs/` in the same commit.
  - The guides table gains the row for `.agents/rules/docs.md` (read it before you write or review `docs/`).
  - Commands gain `just check-docs` and `just test-scripts`.
  - The line "Everything agents read lives in `.agents/`" gains a sentence that the project's documentation lives in `docs/`.

- [x] **Step 4: Change the skill `recording-architecture-decisions`**: its opening names the log in `docs/` as the list and the entry as the record; every row of "What to do" also writes or updates the entry and the log row; a confirmed proposal keeps its entry and takes the new id as spec section 3 says; the last line runs `just check-docs` as well.

- [x] **Step 5: Change the role `architecture-reviewer`**: it also reads the approved spec when the change has one, checks that `docs/` was brought up to date (spec section 8), and runs `just check-docs`.

- [x] **Step 6: Change `.agents/README.md` and the root `README.md`**: one short paragraph each that introduces `docs/` and links to `docs/README.md`.

- [x] **Step 7: Verify**

Run: `just check-agents` and `just check-docs`
Expected: `check-agents: ok (8 rules, 5 skills, 6 roles)`; `check-docs: ok`.

- [x] **Step 8: Commit**

Subject: `Teach the agent files where documentation and decisions live`

---

### Task 5: The commit harness

**Files:**
- Create: `scripts/pre-commit.sh`, `scripts/tests/pre-commit.test.sh`, `.githooks/pre-commit`
- Create: `.agents/skills/committing-changes/SKILL.md`
- Modify: `justfile` (recipes `pre-commit`, `hooks-install`), `AGENTS.md`, `.agents/ARCHITECTURE.md`
- Modify: `docs/decisions/process.md`, `docs/decisions/README.md` (D-29)

**Interfaces:**
- Produces: `sh scripts/pre-commit.sh`. It finds the repository root with `git rev-parse --show-toplevel`, reads the staged paths with `git diff --cached --name-only --diff-filter=ACMR`, prints `pre-commit: <check>` before each check, runs every check that applies even after one fails, and exits 1 if any failed. With nothing to check it prints `pre-commit: nothing to check` and exits 0.
- Produces: `sh scripts/pre-commit.sh --list` reads paths from stdin, one per line, and prints the checks it would run, one per line, without running them.
- Produces: the check lines, in this order, each `just` line at most once:

| Path | Check line |
|---|---|
| ends in `.sh`, or is under `.githooks/` | `sh -n <path>` |
| ends in `.md`, is under `.agents/`, or is `AGENTS.md` or `CLAUDE.md` | `just check-agents` |
| is under `docs/`, or is `.agents/ARCHITECTURE.md` | `just check-docs` |
| is under `crates/`, or is `Cargo.toml` or `Cargo.lock` | `just core lint` |
| is under `apps/server/` | `just server lint` |

- Produces: the `just` command is taken from the variable `JUST_BIN` (default `just`), so that a test can name a command that does not exist. When a `just` check applies and that command is not on `PATH`, stderr gets `pre-commit: 'just' is not on PATH. Install it with: sh scripts/deps.sh install base` and the exit code is 1.
- Produces: recipes `just pre-commit` (`sh scripts/pre-commit.sh`, group `check`) and `just hooks-install` (`git config core.hooksPath .githooks`, group `setup`).

- [x] **Step 1: Write the failing tests in `scripts/tests/pre-commit.test.sh`**

Cases 1 to 8 pipe paths into `--list` and compare the whole output. Cases 9 and 10 run the script inside a throwaway git repository created under `new_root`.

| # | Input | Expected output |
|---|---|---|
| 1 | `scripts/deps.sh` | `sh -n scripts/deps.sh` |
| 2 | `.githooks/pre-commit` | `sh -n .githooks/pre-commit` |
| 3 | `README.md` | `just check-agents` |
| 4 | `docs/features/README.md` | `just check-agents`, `just check-docs` |
| 5 | `.agents/ARCHITECTURE.md` | `just check-agents`, `just check-docs` |
| 6 | `crates/core/src/lib.rs` and `Cargo.lock` | `just core lint` once |
| 7 | `apps/server/src/main.rs` | `just server lint` |
| 8 | `package.json` and `docs/a b.md` | `just check-agents`, `just check-docs` |
| 9 | a repository whose only staged change is the deletion of `old.sh` | exit 0, `pre-commit: nothing to check` |
| 10 | a repository with `note.md` staged, run with `JUST_BIN=no-such-just-command` | exit 1, stderr holds `'just' is not on PATH` |

- [x] **Step 2: Run the tests and see them fail**

Run: `just test-scripts`
Expected: `FAIL  scripts/tests/pre-commit.test.sh`.

- [x] **Step 3: Write `scripts/pre-commit.sh`** to the interface.

- [x] **Step 4: Run the tests and see them pass**

Run: `sh -n scripts/pre-commit.sh && just test-scripts`
Expected: both test files `ok`.

- [x] **Step 5: Write `.githooks/pre-commit`**: a shebang line and `exec sh scripts/pre-commit.sh`. Make it executable (`chmod +x`), so that git records the mode.

- [x] **Step 6: Add the two recipes, then turn the hooks on in this clone**

Run: `just hooks-install && git config core.hooksPath`
Expected: `.githooks`.

- [x] **Step 7: Write the skill `committing-changes`**

Frontmatter description: `Use when about to commit, when a pre-commit check fails, or when a review of a change returns findings.` The body is the seven steps of spec section 7 as a numbered procedure, then: the two findings that stop a commit; that a finding outside the change is a suggestion; that a finding met twice becomes a rule or a command; who may commit (an approved plan authorises its commits and their fix commits, outside a plan ask, pushing always asks); never `--no-verify`; in a project the session that runs the plan commits and Superpowers' task review follows (spec section 6).

- [x] **Step 8: Change `AGENTS.md`**
  - "Ask the owner first": committing, unless an approved plan lists the commit; pushing, always; merging a `work/` branch into `main`.
  - A core rule: every commit goes through the skill `committing-changes`; never `--no-verify`.
  - The skills table gains `committing-changes`.
  - Commands gain `just pre-commit` and `just hooks-install`.

- [x] **Step 9: Change `.agents/ARCHITECTURE.md`**: "Components" gains `.githooks/` and names the new scripts on the `scripts/` line; "Tooling" gains a bullet for the hooks and the review, marked `[decided]`.

- [x] **Step 10: Record D-29** in `docs/decisions/process.md` and in the log: *Before* is "checks were run by hand before reporting, and every commit was asked of the owner"; *Decision* names approaches A and B of the spec's second and third tables; *Agreed* lists what blocks a commit, the fix commit, the single re-read, and who may commit; *Done* names this task.

- [x] **Step 11: Verify the hook end to end**

Run: `just pre-commit` with this task's files staged.
Expected: it prints the `sh -n` lines, `just check-agents` and `just check-docs`, and exits 0. `check-agents` reports 6 skills.

- [x] **Step 12: Commit**

Subject: `Add the commit harness: a pre-commit hook and the commit procedure`

Expected: the hook runs by itself during `git commit` and prints the same lines.

---

### Task 6: The work flow

**Files:**
- Create: `.agents/skills/planning-a-change/SKILL.md`
- Modify: `AGENTS.md`, `.agents/ARCHITECTURE.md`, `.agents/README.md`
- Modify: `docs/decisions/process.md`, `docs/decisions/README.md` (D-28)

- [x] **Step 1: Write the skill `planning-a-change`**

Frontmatter description: `Use when starting any change to the repository, before the first edit, and when writing a spec, a design artifact or a plan.` The body holds, from spec section 6: the sizing table and the rule that the size is stated in one line and the owner can override it; the project path with its two stops and the small-change path with its one; that no stop is skipped or inferred; the table of where the repository overrides Superpowers; the design artifact (one per piece of work, the same page on revision, its address in the spec's header, written in the language of the conversation, the fallback for a tool that cannot publish one); the spec header and the plan's first lines; branches; who commits and the two reviews. It links to `committing-changes` and to `.agents/rules/docs.md` instead of repeating them. It says in one line what a tool without Superpowers does: the same steps by hand.

- [x] **Step 2: Change `AGENTS.md`**: a short section "How work flows" of five or six lines (size the change; a project goes spec and design artifact, approval, plan, approval, implementation; a small change gets its design in the chat and one approval; the skill has the procedure); the skills table gains `planning-a-change`.

- [x] **Step 3: Change `.agents/ARCHITECTURE.md`** ("Tooling": the flow and the branches, `[decided]`) **and `.agents/README.md`** ("Plugins": what Superpowers runs here, with a link to the skill).

- [x] **Step 4: Record D-28** in `docs/decisions/process.md` and in the log: *Before* is "no fixed path; Superpowers was enabled with its defaults"; *Decision* names the spec's fourth table (where specs and plans live) and the owner's choice of two reviews; *Agreed* lists the two sizes, the stops, the artifact rules and the branch rule; *Done* names this task and this plan as the first project run this way.

- [x] **Step 5: Verify**

Run: `just pre-commit` with the files staged.
Expected: exit 0; `check-agents` reports 7 skills.

- [x] **Step 6: Commit**

Subject: `Add the work flow: sizing, spec with design artifact, plan, two approvals`

---

### Task 7: Graphify

**Files:**
- Create: `scripts/graph-rebuild.sh`, `scripts/tests/graph-rebuild.test.sh`
- Create: `.githooks/post-commit`, `.githooks/post-checkout`, `.githooks/post-merge`, `.githooks/post-rewrite`
- Create: `.graphifyignore`, `.agents/skills/using-the-code-graph/SKILL.md`
- Modify: `dependencies`, `scripts/deps.sh`, `scripts/check-agents.sh`, `justfile`, `.gitignore`, `.claude/settings.json`
- Modify: `AGENTS.md`, `.agents/ARCHITECTURE.md`, `.agents/README.md`
- Modify: `docs/decisions/process.md`, `docs/decisions/README.md` (D-30)

**Interfaces:**
- Produces: `sh scripts/graph-rebuild.sh <post-commit|post-checkout|post-merge|post-rewrite> [git's hook arguments]`. It always exits 0 and uses `set -u` without `-e`. It starts `graphify update .` detached and appends its output to `$HOME/.cache/graphify-rebuild.log`. With `GRAPH_REBUILD_DRY_RUN=1` it starts nothing and prints one line: `rebuild` or `skip: <reason>`. The `graphify` command is taken from the variable `GRAPHIFY_BIN` (default `graphify`).
- Produces: the guards, checked in this order:

| Condition | Reason |
|---|---|
| the first argument is not one of the four hook names | usage on stderr, no line |
| `graphify-out/graph.json` does not exist | `no graph` |
| the `graphify` command is not found | `graphify not installed` |
| `GRAPHIFY_SKIP_HOOK=1` | `paused` |
| the checkout is a linked worktree (git dir differs from the common dir) | `linked worktree` |
| `post-commit` during a rebase; `post-checkout` during a rebase, merge or cherry-pick | `operation in progress` |
| `post-checkout` whose third hook argument is not `1` | `not a branch switch` |
| `post-rewrite` whose first hook argument is not `rebase` | `not a rebase` |

- Produces: recipe `just graph` (`graphify update .`, group `graph`).

- [x] **Step 1: Write the failing tests in `scripts/tests/graph-rebuild.test.sh`**

Every case runs with `GRAPH_REBUILD_DRY_RUN=1` inside a throwaway git repository under `new_root`. Where a case needs the tool, `GRAPHIFY_BIN` names a stub (an executable sh file under `new_root` that exits 0); the tests never change `PATH`.

| # | Setup | Expected |
|---|---|---|
| 1 | no arguments | exit 0, stderr holds `usage:` |
| 2 | `bogus` | exit 0, stderr holds `usage:` |
| 3 | `post-commit`, no graph | exit 0, `skip: no graph` |
| 4 | `post-commit`, graph present, `GRAPHIFY_BIN=no-such-graphify-command` | exit 0, `skip: graphify not installed` |
| 5 | `post-commit`, graph and stub, `GRAPHIFY_SKIP_HOOK=1` | `skip: paused` |
| 6 | `post-checkout a b 0`, graph and stub | `skip: not a branch switch` |
| 7 | `post-rewrite amend`, graph and stub | `skip: not a rebase` |
| 8 | `post-commit`, graph and stub | `rebuild` |
| 9 | `post-checkout a b 1`, graph and stub | `rebuild` |

- [x] **Step 2: Run the tests and see them fail**

Run: `just test-scripts`
Expected: `FAIL  scripts/tests/graph-rebuild.test.sh`.

- [x] **Step 3: Write `scripts/graph-rebuild.sh`** to the interface.

- [x] **Step 4: Run the tests and see them pass**

Run: `sh -n scripts/graph-rebuild.sh && just test-scripts`
Expected: three test files `ok`.

- [x] **Step 5: Write the four hooks.** Each is a shebang line and `exec sh scripts/graph-rebuild.sh <its own name> "$@"`, and is executable.

- [x] **Step 6: The tool**
  - `dependencies`: a new group `agents` with two rows: command `uv`, packages `brew:uv` and `winget:astral-sh.uv` (the winget id cannot be checked on macOS; confirm it with `winget search uv` on the first Windows run); command `graphify`, package `uv:graphifyy==0.9.40` on both systems. The header comment names `uv` among the installers.
  - `scripts/deps.sh`: the installer `uv` runs `uv tool install "$package"`; the usage comment names the group `agents`.
  - `justfile`: the comments of `deps-install` and `deps-check` name `agents`.

Run: `sh scripts/deps.sh check agents`
Expected: `ok` for `uv` and `graphify`.

- [x] **Step 7: Keep the graph out of git and out of the link check**
  - `.gitignore`: a section `# Knowledge graph (local, rebuilt by just graph)` with `graphify-out/`.
  - `.graphifyignore`: `target/`, `node_modules/`, `Cargo.lock`, `pnpm-lock.yaml`, `graphify-out/`, `.claude/`, `.agents/skills/`, `.agents/agents/`, `docs/plans/`, each with a comment line that says why.
  - `scripts/check-agents.sh`: the `find` at the end also prunes `graphify-out`.

- [x] **Step 8: Add the recipe `graph` and build the graph**

Run: `just graph`, then `ls graphify-out/graph.json`, then `git status --short`, then `just check-agents`
Expected: the file exists; `git status` shows nothing under `graphify-out/`; `check-agents` is `ok`.

- [x] **Step 9: Add the session guards to `.claude/settings.json`**, next to the existing keys:

```json
"hooks": {
  "PreToolUse": [
    { "matcher": "Bash",
      "hooks": [{ "type": "command", "command": "command -v graphify >/dev/null 2>&1 || exit 0; exec graphify hook-guard search" }] },
    { "matcher": "Read|Glob",
      "hooks": [{ "type": "command", "command": "command -v graphify >/dev/null 2>&1 || exit 0; exec graphify hook-guard read" }] }
  ]
}
```

Run: `node -e "JSON.parse(require('fs').readFileSync('.claude/settings.json', 'utf8'))"`
Expected: no output and exit 0 (`node` is already a required tool).

- [x] **Step 10: Write the skill `using-the-code-graph`**

Frontmatter description: `Use when a question is about where something lives or what connects to what in the code or the documentation, or when the graph in graphify-out is missing or stale.` The body: the four commands (`graphify query`, `explain`, `path`, `affected`) with one example each; the graph locates, `docs/` and the code are the authority; an `INFERRED` edge is confirmed in its source file before it is stated; `just graph` builds it and the hooks refresh it; the model-based pass is the owner's manual step; `GRAPHIFY_SKIP_HOOK=1` pauses the refresh; the three commands that are never run here and why.

- [x] **Step 11: Change the agent files**: `AGENTS.md` (skills table row, `just graph` under Commands, `agents` among the dependency groups); `.agents/ARCHITECTURE.md` ("Tooling": the graph, `[decided]`; "Components": the scripts line); `.agents/README.md` ("Plugins" names the two guards in `settings.json`).

- [x] **Step 12: Record D-30** in `docs/decisions/process.md` and in the log: *Before* is "an agent found its way by reading files again in each session"; *Decision* says the graph is local and outside git, refreshed by hooks, with no installer of Graphify's own; *Agreed* lists the rules of spec section 9; *Done* names this task; *Outcome* notes, dated, that the graph holds little while the crates are stubs.

- [x] **Step 13: Verify**

Run: `just pre-commit` with the files staged.
Expected: exit 0; `check-agents` reports 8 skills; `check-docs` reports 40 entries.

- [x] **Step 14: Commit**

Subject: `Add the Graphify knowledge graph: local build, refresh hooks, usage skill`

Expected: after the commit, `tail -1 "$HOME/.cache/graphify-rebuild.log"` shows a refresh.

---

### Task 8: Close the loop

**Files:**
- Modify: `docs/specs/2026-12-20-docs-flow-and-commit-harness.md` (status), `docs/decisions/process.md` (*Done* of D-27 to D-30)

- [x] **Step 1: Run everything**

Run: `just ci`
Expected: lint, `check-wasm`, tests (including `test-scripts`), `check-agents` and `check-docs` all pass. Put the output in the report.

- [x] **Step 2: Read the result as a newcomer.** Open `AGENTS.md`, follow its links to the three new skills, the docs rule, `docs/README.md` and the log. Every link resolves, no file says the opposite of another, and the word *preview* is used nowhere: every line that `grep -rni preview AGENTS.md .agents docs` returns is a line that forbids the word (the glossary, the rules, and the constraint lines of this plan).

- [x] **Step 3: Set the spec's status** to `implemented on <date>`, and add to *Done* of D-27 to D-30 the ids of the commits that carried each out.

- [x] **Step 4: Commit**

Subject: `Mark the docs, flow and harness spec as implemented`

- [ ] **Step 5: Superpowers' review of the whole branch**, then report to the owner: the commits, what each review found, what was not fixed and why.

- [ ] **Step 6: Ask the owner** whether to merge `work/docs-flow-and-commit-harness` into `main` with a fast-forward, and separately whether to push.
