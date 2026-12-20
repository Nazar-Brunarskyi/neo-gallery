# Documentation, work flow and commit harness: design

| | |
|---|---|
| Status | approved by the owner on 2026-12-20 |
| Date | 2026-12-20 |
| Design artifact | https://claude.ai/artifact/XdqmXF5qVk1nMTrDV3PD3F |
| Features | none: this is about how the repository is run |
| Plan | [2026-12-20-docs-flow-and-commit-harness.md](../plans/2026-12-20-docs-flow-and-commit-harness.md) |

## Intent

The owner wants three things to hold from now on:

1. Every feature has one place that says exactly how it works, and next to it the full history of
   the decisions that shaped it: what was decided, what was agreed because of it, what was built,
   what the architecture was at that moment, what the decision changed and whether it made things
   better or worse.
2. Work on anything larger than a small change goes the same way every time: a spec and a design
   artifact the owner can open and read, then a plan, then the implementation. Superpowers runs it.
3. Every commit passes the same checks, and what a review finds is fixed in a separate commit, so
   the history shows the work and the corrections apart.

A knowledge graph (Graphify) sits beside the documentation so that an agent can ask where
something lives and what it connects to without reading the repository again in every session.

## Goals

- `docs/` exists, with a catalog of features, one folder per feature, and a history of every
  decision in date order.
- The 36 decisions already recorded are carried over, none lost and none renumbered.
- An agent in any tool finds the flow and the commit procedure through `AGENTS.md`.
- The mechanical part of the checks runs for every committer, human or agent, without a tool that
  is not already required.
- A command verifies the shape of `docs/`, and it runs before every commit and in `just ci`.

## Non-goals

- No product code. The crates stay empty stubs.
- No CI service (GitHub Actions). `just ci` stays a local command.
- No commit message format. `AGENTS.md` asks only that messages are in English.
- No documentation site, no Obsidian vault, no frontmatter schema.
- No semantic (model-based) graph extraction in any hook. The owner runs it by hand when wanted.

## Anti-goals

- A second place that states a decision. One decision has one full record and one row in one log.
- Feature files that describe module layout. They describe behaviour; the code is readable.
- A harness that only Claude Code obeys. Git hooks and `just` recipes carry the mechanical part.
- A review that silently blocks or silently rewrites a commit.

## Constraints

- D-19: agent files live in `.agents/`; `.claude/` holds links and `settings.json` only.
- D-20: everything in the repository is in English.
- D-13, I-14, I-15: POSIX sh, quoted paths, no absolute paths. The folder name has a space.
- D-02: `just` is the only entry point. A new tool is a row in `dependencies`.
- `.agents/README.md`: one place per fact; every rule says what catches a violation.
- Installing tools, committing and pushing need the owner's say-so (`AGENTS.md`).

## Approaches

### Where a decision is recorded

| | Approach | Trade-off |
|---|---|---|
| A | Keep the log table in `.agents/ARCHITECTURE.md`; put the long record in `docs/`; add a second, dated table in `docs/decisions/` | Two tables with the same rows. They drift. |
| **B** | **Move the log to `docs/decisions/README.md`. `ARCHITECTURE.md` keeps the inline `[decided]` and `[proposed]` marks and links to the log.** | One table. An agent that reads only `ARCHITECTURE.md` follows one link to see the list. |
| C | One file per decision (`docs/decisions/0001-....md`), as in nisha-perfumes | The owner asked for a decisions file next to each feature file; forty small files also read worse than one history per feature. |

Chosen: **B**, with the long records grouped per feature as the owner asked.

### What runs the mechanical checks

| | Approach | Trade-off |
|---|---|---|
| **A** | **Tracked hooks in `.githooks/`, enabled with `git config core.hooksPath .githooks`** | No new tool, plain sh, works in Git Bash. Each clone runs `just hooks-install` once. |
| B | lefthook | Parallel runs and file globs, at the price of a new required tool and a YAML file. Not needed at this size. |
| C | Claude Code hooks only | Other tools and the owner's own commits would bypass them. |

Chosen: **A**.

### When review findings are fixed

| | Approach | Trade-off |
|---|---|---|
| **A** | **Review the staged change, commit it as it is, then fix the findings in a second commit** | The history can hold a commit with known findings for a few minutes; in return it shows what review caught, which is how a repeated finding becomes a rule or a command. This is what the owner asked for. |
| B | Fix before committing, one clean commit | Cleaner history, but the corrections are invisible. |

Chosen: **A**. Mechanical checks still block: a commit that fails formatting, lint or a consistency
check never lands.

### Where specs and plans live

| | Approach | Trade-off |
|---|---|---|
| **A** | **`docs/specs/` and `docs/plans/`, committed** | The spec is the record of what was agreed and the plan of what was to be done; decision entries link to both. |
| B | The Superpowers default, `docs/superpowers/specs` and `docs/superpowers/plans` | The same content under a tool's name. |
| C | Outside git, as in nisha-perfumes | Nothing to link a decision to. |

Chosen: **A**.

## Design

### 1. Layout of `docs/`

```
docs/
├── README.md                what lives here, how to read it, how to write it
├── features/
│   ├── README.md            the feature catalog: one row per feature
│   └── <feature>/
│       ├── feature.md       how the feature works today
│       └── decisions.md     every decision about this feature, oldest first
├── decisions/
│   ├── README.md            the decision log: every decision of the project, in date order
│   └── <topic>.md           decisions that belong to no single feature
├── specs/                   approved designs: YYYY-MM-DD-<topic>.md
└── plans/                   implementation plans: YYYY-MM-DD-<topic>.md
```

Names are lowercase with hyphens and no spaces. Links are relative Markdown links.

### 2. The feature catalog and `feature.md`

`docs/features/README.md` is a table: feature (link to its folder), status, one line on what the
user can do. Status is one of `planned`, `in progress`, `live`, `removed`.

`feature.md` describes behaviour as it is today. For a feature that is not built yet it describes
the behaviour as designed and says so in its status.

```markdown
# <Feature name>

Status: planned

One paragraph: what the user can do with it.

## How it works

The mechanics, step by step: what happens, in what order, on which client.

## Rules and edge cases

What must always hold, and what happens in the cases that are easy to get wrong.

## Where it runs

Which clients have it and what differs between them. Invariants it depends on, by id.

## Decisions

Recorded in decisions.md (a link): D-nn, D-nn.
```

`feature.md` does not restate a decision or copy a section of `ARCHITECTURE.md`; it links to them.
It is rewritten whenever the behaviour changes, in the same commit as the change.

Initial catalog, all `planned`, written from "Storages" and "What the app does" in the
architecture file:
`storages`, `account`, `upload`, `folders`, `android-sync`, `viewing`, `thumbnails`, `metadata`.

### 3. A decision entry

The same shape in `docs/features/<feature>/decisions.md` and in `docs/decisions/<topic>.md`.
Entries are in date order, oldest first.

```markdown
## D-17: The client that uploads a file creates its thumbnail

Status: decided, 2026-12-19
Spec: a link to the spec               (only when there is one)

**Before.** The architecture at that moment, in the part this decision touches.

**Decision.** What was chosen, the options that were not, and the reason.

**Agreed.** What follows from it: the scope, rules and limits agreed on that basis.

**Done.** What was built or changed because of it, with links to the spec, the plan and commits.

**Changed.** What is different in the system afterwards.

**Outcome.** How it turned out, better or worse, with the date of each observation.
```

- Ids are the existing ones: `D-nn` for decided, `P-nn` for proposed. Never reused, never renumbered.
- A decision has exactly one entry, in the feature whose behaviour it changes. If it changes no
  feature or several, it goes to a topic file under `docs/decisions/`.
- *Before*, *Decision* and *Agreed* are written when the decision is made and not edited later.
  *Done*, *Changed* and *Outcome* grow: new lines are added with their date, old lines stay.
- A part with nothing to say yet reads `Nothing yet.` A part of a carried-over decision whose
  content was never written down reads `Not recorded.` Nothing is invented.
- A reversal is a new decision. The old entry's status becomes `superseded by D-nn`.
- A confirmed proposal keeps its entry; its heading takes the new `D-nn` id and the status line
  names the old one: `decided, 2026-12-22 (was P-06, proposed 2026-12-19)`.

### 4. The decision log

`docs/decisions/README.md` holds the one table of all decisions, in date order: id (linked to its
entry), decision in one line, status, date, where it is recorded. It replaces the "Decision log"
table in `.agents/ARCHITECTURE.md`, whose section becomes a short pointer. The inline `[decided]`
and `[proposed]` marks in the architecture file stay, as do "Open questions" and "Deferred".

### 5. Carrying over the existing decisions

All 36 rows (D-01 to D-26, P-01 to P-07, P-09 to P-11) get an entry. P-08 has no row of its own:
it was confirmed as D-26 on 2026-12-20, so D-26's status line reads
`decided, 2026-12-20 (was P-08, proposed 2026-12-19)`.

The sources are the log row, the text of the architecture file, and the git history: the wording
before a change (for *Before*), and commit ids (for *Done*). *Before* for the decisions of
2026-12-19 is "Nothing was built; this is part of the first design." Parts with no source read
`Not recorded.`

| Recorded in | Ids |
|---|---|
| `features/storages` | D-06, D-07, P-07 |
| `features/android-sync` | D-26 |
| `features/viewing` | D-16, D-21 |
| `features/thumbnails` | D-17, P-06 |
| `features/metadata` | D-18, D-22 |
| `features/account`, `upload`, `folders` | none yet |
| `decisions/platforms.md` | D-01, D-03, D-04, D-05, D-23, D-24, P-01, P-10 |
| `decisions/core.md` | D-08, P-05 |
| `decisions/infrastructure.md` | D-09, D-10, D-11, D-12, D-15, D-25, P-02, P-03, P-04 |
| `decisions/repository.md` | D-02, D-13, D-14, D-19, D-20, P-09, P-11 |
| `decisions/process.md` | the decisions this design adds (section 11) |

### 6. The work flow

Every request is sized first, in one line, and the owner can override the size.

| | Small change | Project |
|---|---|---|
| What it is | A fix, a text or config change, or a change with one obvious shape inside existing files | A new feature, command, hook, skill, script or public contract; a change with more than one reasonable shape; anything uncertain |
| Design | A few lines in the chat | A spec in `docs/specs/` and a design artifact, written together |
| Plan | none | `docs/plans/YYYY-MM-DD-<topic>.md` |
| Stops for the owner's approval | one, on the chat design | two: the spec with its artifact, then the plan |

The project path: brainstorm, then spec and design artifact, then the owner's approval, then the
plan, then the owner's approval, then implementation task by task, each commit through the commit
procedure (section 7), then the documentation is brought up to date (section 8).

Superpowers runs the steps: `brainstorming`, `writing-plans`, `subagent-driven-development`. The
plugin is already enabled for the project in `.claude/settings.json`. Where its defaults differ,
the repository wins:

| Superpowers default | Here |
|---|---|
| Spec in `docs/superpowers/specs/` | `docs/specs/YYYY-MM-DD-<topic>.md` |
| Plan in `docs/superpowers/plans/` | `docs/plans/YYYY-MM-DD-<topic>.md` |
| The design is approved from the written document | The owner approves the design artifact and the spec together |
| The spec is committed as soon as it is written | It is committed after the owner approves it |
| "A quick, clear task: do it" | Nothing is edited before one explicit approval |
| Implementers commit per task | The session that runs the plan commits, through the commit procedure |
| A task is reviewed once, after its commit | That review stays, and the repository's own review runs before each commit as well (section 7) |
| Work happens in a linked worktree | A `work/<topic>` branch in the current checkout |

**The design artifact** is one web page that presents the design for reading: structure, flows,
examples, the calls the author made and the open questions. It is written in the language the
owner uses in the conversation; it is not a repository file, so D-20 does not apply to it. One
artifact per piece of work: a revision updates the same page. Its address goes in the spec's
header. A tool that cannot publish an artifact writes a self-contained HTML file outside the
repository and gives the owner its path.

**Branches.** A project is built on a branch named `work/<topic>`, in the current checkout; a
linked worktree is used only when two sessions work on the repository at once. When the final
review of the whole branch is clean, the owner is asked, and the branch is merged into `main` with
a fast-forward. A small change is committed on `main`.

**Who commits during a project.** The session that runs the plan does. Implementer subagents
write the change and report; they do not commit and do not start reviewers.

**Two reviews per task.** Both run, in this order, and they look at different things:

1. The repository's review, inside the commit procedure (section 7), before the commit: the
   rules, the invariants, the `[decided]` items and the documentation loop.
2. Superpowers' task review, after the task's commits, as the plugin defines it: the task against
   the plan and the spec, and the quality of the code.

What the Superpowers review finds is fixed and committed through the commit procedure like any
other change, so the mechanical checks and the repository's review apply to that commit too.
Superpowers' review of the whole branch at the end also stays.

A spec's header is the table at the top of this file: status (`draft`, `approved`,
`implemented`, `superseded`), date, design artifact, features. A plan's first lines name its spec.

### 7. The commit harness

Two layers. The first is mechanical and runs for everyone. The second is a review and is a
procedure agents follow.

**Layer 1: git hooks.** Tracked in `.githooks/`, each a two-line sh file that calls a script.
`just hooks-install` sets `core.hooksPath` for the clone.

| Hook | Runs | On failure |
|---|---|---|
| `pre-commit` | `sh scripts/pre-commit.sh`, which looks at the staged paths and runs what applies | the commit is refused |
| `post-commit`, `post-checkout`, `post-merge`, `post-rewrite` | `sh scripts/graph-rebuild.sh <hook>` in the background | never fails a git command |

What `pre-commit.sh` runs:

| Staged paths | Check |
|---|---|
| any `*.sh`, any file under `.githooks/` | `sh -n` on each |
| any `*.md`, anything under `.agents/`, `AGENTS.md`, `CLAUDE.md` | `just check-agents` |
| anything under `docs/`, or `.agents/ARCHITECTURE.md` | `just check-docs` |
| anything under `crates/`, `Cargo.toml`, `Cargo.lock` | `just core lint` |
| anything under `apps/server/` | `just server lint` |

The same checks are available as `just pre-commit`. Tests are not in the hook: they run in the
commit procedure and in `just ci`. `--no-verify` is never used.

**Layer 2: the commit procedure**, a skill named `committing-changes`:

1. Stage this change's files by name.
2. Run `just pre-commit`, then `just <zone> test` for every touched zone that the root `test`
   recipe lists (today `core` and `server`), and `just core check-wasm` when `crates/` is touched.
   Fix any failure before going on. A zone joins the hook and this step when it joins the root
   `lint` and `test` recipes.
3. Review the staged change. The `architecture-reviewer` role reads `git diff --cached` against
   the rules for the paths touched, the invariants, the `[decided]` items, the approved spec when
   there is one, and the documentation loop (section 8). A tool without subagents does the same
   review itself.
4. Commit the change as staged, whatever the review found. Two findings stop the commit and go to
   the owner instead: a secret in the change, and a conflict with a `[decided]` item.
5. If there are findings, fix them, run step 2 again, and commit the fixes separately. The subject
   is `Fix review findings: <subject of the reviewed commit>`; the body lists each finding and
   what was changed.
6. The reviewer reads the fix commit once. Anything that survives is shown to the owner. There is
   no third round.
7. Report both commit ids, the findings, and anything left unfixed with the reason.

A finding about something the change does not touch is a suggestion: it is reported, not fixed.
A finding that comes up a second time becomes a rule, or a command when a command can catch it.

**Who may commit.** An approved plan authorises the commits it lists and their fix commits.
Outside a plan the agent asks before committing. Pushing always asks.

### 8. Keeping `docs/` true

| When | What is updated, in the same commit |
|---|---|
| The owner decides, confirms or reverses something | The entry (section 3), the log row, and the inline mark in `ARCHITECTURE.md` if the text carries one |
| A change alters how a feature behaves | That feature's `feature.md`, and *Done* and *Changed* of the decisions it carries out |
| A new feature appears | A folder with both files and a catalog row |
| A spec is approved | Its status; when the work ships, `implemented` |
| Something is learned about how a decision turned out | A dated line under *Outcome* |

### 9. Graphify

- **The tool.** `graphify` 0.9.40 is already installed on the owner's machine through `uv`. The
  `dependencies` file gains a group `agents` with `uv` and `graphify`, and `scripts/deps.sh` gains
  the installer `uv` (`uv tool install <package>`). The PyPI package is `graphifyy`, pinned to
  `0.9.40`. This work does not install Graphify. (It does install `just`, which the repository
  already required and the owner's machine lacked.)
- **The graph is local.** `graphify-out/` is added to `.gitignore`. Each clone builds its own.
- **Build.** `just graph` runs `graphify update .`: code and the structure of Markdown files,
  parsed locally, with no model and no network. So `docs/` and `.agents/ARCHITECTURE.md` are in
  the graph from the first build. It is also the first build; the hooks only refresh a graph that
  already exists.
- **Refresh.** `scripts/graph-rebuild.sh` starts `graphify update .` detached after a commit, a
  branch switch, a merge and a rebase. It does nothing when there is no graph yet, when
  `graphify` is not installed, when `GRAPHIFY_SKIP_HOOK=1`, in a linked worktree, after a commit
  made during a rebase, or after a checkout made during a rebase, merge or cherry-pick.
- **Meaning-based links.** Links that come from what a document says, not from its headings and
  links, need the model-based pass (`/graphify .` in a session). It costs tokens, so it is the
  owner's manual step, never a hook.
- **`scripts/check-agents.sh`** skips `graphify-out/` in its link check, as it already skips
  `target` and `node_modules`: the graph writes Markdown of its own.
- **`.graphifyignore`.** `target/`, `node_modules/`, lockfiles, `graphify-out/`, `.claude/`,
  `.agents/skills/`, `.agents/agents/`, `docs/plans/`.
- **Use.** A skill `using-the-code-graph` says: when `graphify-out/graph.json` exists, ask the
  graph first for "where is" and "what connects to" questions (`graphify query`, `explain`,
  `path`, `affected`); the graph locates, `docs/` and the code are the authority; an `INFERRED`
  edge is confirmed in its source file before it is stated as fact.
- **Session guards.** Two `PreToolUse` hooks in `.claude/settings.json` (`graphify hook-guard
  search` before Bash, `graphify hook-guard read` before Read and Glob) add a "query the graph
  first" note. They are silent when the tool or the graph is missing and never block a call.
- **Never** `graphify hook install`, `graphify install` or `graphify claude install` in this
  repository: they write into `.git/hooks`, `CLAUDE.md` and `.claude/`, against D-19 and against
  the hooks in `.githooks/`.

### 10. Changes to the agent files

- `AGENTS.md`: the core rule about decisions names the log in `docs/`; a short "How work flows"
  section; new rows in the guides and skills tables; `just check-docs`, `just pre-commit`,
  `just hooks-install`, `just graph` under Commands.
- `.agents/ARCHITECTURE.md`: the log section becomes a pointer; "Components" gains `docs/`,
  `.githooks/` and the new scripts; "Tooling" gains the flow, the harness and the graph.
- New rule `.agents/rules/docs.md` (paths: `docs/**`): the constraints of sections 2 to 4 and 8,
  each tagged `[check: just check-docs]` or `[review]`.
- New skills: `planning-a-change` (section 6), `committing-changes` (section 7),
  `using-the-code-graph` (section 9).
- Changed skill `recording-architecture-decisions`: every action also writes the entry and the
  log row in `docs/`.
- Changed role `architecture-reviewer`: it also checks the documentation loop and the spec.
- `.agents/README.md` and the root `README.md`: `docs/` is introduced and linked.
- `scripts/check-agents.sh`: its link check skips `graphify-out/`.

### 11. Decisions this design adds

Recorded in `docs/decisions/process.md` as `[decided]` once the owner approves this spec:

| Id | Decision |
|---|---|
| D-27 | Documentation lives in `docs/`: per feature a `feature.md` and a `decisions.md`, plus a log of every decision. The log moves there from the architecture file. |
| D-28 | Work larger than a small change goes spec and design artifact, approval, plan, approval, implementation, on a `work/<topic>` branch. Superpowers runs it, and each task gets two reviews: the repository's and Superpowers' own. |
| D-29 | Every commit passes the mechanical checks; review findings are fixed in a separate commit after the reviewed one. An approved plan authorises its commits. |
| D-30 | A Graphify knowledge graph is kept per clone, outside git, and refreshed by git hooks. |

### 12. `just check-docs`

`scripts/check-docs.sh`, POSIX sh and awk, in the style of `scripts/check-agents.sh`. It fails when:

- a folder under `docs/features/` lacks `feature.md` or `decisions.md`;
- a feature folder has no row in the catalog, or a row points to no folder;
- a `feature.md` has no `Status:` line with an allowed value, or lacks one of its four headings;
- an entry heading is not `## D-nn: ...` or `## P-nn: ...`, or an entry lacks its `Status:` line
  or one of the six bold parts;
- an id has two entries, an entry has no row in the log, or a log row has no entry;
- a file under `docs/specs/` has no header table with a status;
- an id cited in `AGENTS.md` or anywhere under `.agents/` (`D-nn`, `P-nn`) has no row in the log.

Broken links are already caught by `just check-agents`, which reads every Markdown file.
`just ci` gains `check-docs`.

## Decided by the owner

All on 2026-12-20, while reading the draft and its design artifact.

1. **The order of review and commit.** The review runs before the commit, the commit lands as it
   is, and findings are fixed in a second commit. Mechanical failures, a secret in the change and
   a conflict with a `[decided]` item stop the commit (section 7).
2. **Who may commit.** An approved plan authorises the commits it lists and their fix commits.
   Outside a plan the agent asks. Pushing always asks (section 7).
3. **The decision log** moves out of `.agents/ARCHITECTURE.md` into `docs/decisions/README.md`
   (section 4).
4. **The initial feature list** is the eight features of section 2.
5. **Branches.** A `work/<topic>` branch per project, merged into `main` with a fast-forward when
   the owner says so; small changes on `main` (section 6).
6. **Two reviews per task**: Superpowers' own and the repository's (section 6).

## Calls the author made

Not asked of the owner; each can be overturned.

- Specs and plans are committed, under `docs/specs/` and `docs/plans/`.
- Hooks are plain tracked sh files, not lefthook.
- Tests are not in the `pre-commit` hook; they run in the commit procedure and in `just ci`.
- Implementer subagents do not commit; the session that runs the plan does, so that every commit
  passes the commit procedure.
- Carried-over entries may draw on the git history.
- `check-docs` also verifies that every id cited in the agent files exists in the log.
- The Graphify session guards are added to `.claude/settings.json`.
- The design artifact is written in the language of the conversation.

## Left to the builder

- The wording of the eight `feature.md` files, within the template and the architecture file.
- The exact text of the rule, the skills and the changed `AGENTS.md` sections.
- How `pre-commit.sh` maps paths to checks internally, and its output format.
- The order of the work, as long as `just check-agents` passes at every commit, and
  `just check-docs` from the commit that adds the decision log onwards.
