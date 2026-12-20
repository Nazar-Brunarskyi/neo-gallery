---
name: planning-a-change
description: Use when starting any change to the repository, before the first edit, and when writing a spec, a design artifact or a plan.
---

# Planning a change

The flow is D-28, and D-31 keeps specs and plans out of git; both are in
[the process decisions](../../../docs/decisions/process.md). This skill is the procedure. Commits go through [committing-changes](../committing-changes/SKILL.md); the shape of
specs, plans and decisions is in [the docs rule](../../rules/docs.md).

## 1. Size the change

State the size in one line before anything else. The owner can override it.

| | Small change | Project |
|---|---|---|
| What it is | A fix, a text or config change, or a change with one obvious shape inside existing files | A new feature, command, hook, skill, script or public contract; a change with more than one reasonable shape; anything uncertain |
| Design | A few lines in the chat | A spec in `docs/specs/` and a design artifact, written together |
| Plan | None | `docs/plans/YYYY-MM-DD-<topic>.md` |
| Stops for the owner | One, on the chat design | Two: the spec with its artifact, then the plan |
| Branch | `main` | `work/<topic>` |

When unsure, it is a project.

## 2. Follow the path

- **Small change:** state the design in the chat, wait for one explicit approval, make the change,
  then ask before committing: the design approval does not authorise the commit
  ([committing-changes](../committing-changes/SKILL.md)).
- **Project:** brainstorm, write the spec and the design artifact, stop for approval, write the
  plan, stop for approval, implement task by task, then bring `docs/` up to date, as the table "Keeping it true" in
  [docs/README.md](../../../docs/README.md) says, with
  [recording-architecture-decisions](../recording-architecture-decisions/SKILL.md).

No stop is skipped, and approval is never inferred from silence, from a "keep going" about
something else, or from the size of the change. Nothing but the spec (and, for a project, its plan
after the first approval) is written before the approval that covers it. A spec and a plan are
never committed: `docs/specs/` and `docs/plans/` are in `.gitignore`, and no tracked file links to
one. Name it in words, with its file name.

Superpowers runs the steps: `brainstorming`, `writing-plans`, `subagent-driven-development`. A tool
without it follows the same steps by hand.

## 3. Where the repository overrides Superpowers

| Superpowers default | Here |
|---|---|
| Spec in `docs/superpowers/specs/` | `docs/specs/YYYY-MM-DD-<topic>.md` |
| Plan in `docs/superpowers/plans/` | `docs/plans/YYYY-MM-DD-<topic>.md` |
| The design is approved from the written document | The owner approves the design artifact and the spec together |
| The spec is committed as soon as it is written | Specs and plans are never committed; they stay out of git |
| "A quick, clear task: do it" | Nothing is edited before one explicit approval |
| Implementers commit per task | The session that runs the plan commits, through `committing-changes` |
| A task is reviewed once, after its commit | That review stays, and the repository's review runs before each commit as well |
| Work happens in a linked worktree | A `work/<topic>` branch in the current checkout |

## 4. The spec, the artifact and the plan

- The spec's header is a table: status (`draft`, `approved`, `implemented`, `superseded`), date,
  design artifact, features, plan. The plan's first lines name its spec.
- The design artifact is one web page that presents the design for reading: structure, flows,
  examples, the calls the author made and the open questions. It is written in the language the
  owner uses in the conversation; it is not a repository file.
- One artifact per piece of work: a revision updates the same page. Its address goes in the spec's
  header.
- A tool that cannot publish an artifact writes a self-contained HTML file outside the repository
  and gives the owner its path.
- Keep decisions the owner made apart from calls you made. List the second kind as such, so the
  owner can overturn them.

## 5. Branches

A project is built on `work/<topic>`, in the current checkout. A linked worktree is used only when
two sessions work on the repository at once. When the final review of the whole branch is clean,
ask the owner, and merge into `main` with a fast-forward only when the owner says so. Pushing always asks.

## 6. Who commits and the two reviews

Who commits, and what the repository's review reads, is in
[committing-changes](../committing-changes/SKILL.md). Each task gets two reviews, in this order:
the repository's, inside that procedure before the commit; then Superpowers' task review after the
task's commits (the task against the plan and the spec, and code quality). Its review of the whole
branch at the end also stays.

## When to stop and ask the owner

- The size is in doubt, or the owner has not approved the spec or the plan.
- A task conflicts with a `[decided]` item in [the architecture file](../../ARCHITECTURE.md).
- A commit is not listed in an approved plan (its fix commits are covered), a push, or the merge
  into `main`. [committing-changes](../committing-changes/SKILL.md) has the rule.
