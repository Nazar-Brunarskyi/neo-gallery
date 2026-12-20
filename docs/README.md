# docs

What the product does, why it is built the way it is, and how each decision turned out. The rules agents follow live in [.agents/](../.agents/README.md); the system as it stands is in [the architecture file](../.agents/ARCHITECTURE.md). This folder keeps the history.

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
├── specs/                   designs: YYYY-MM-DD-<topic>.md, working files kept out of git
└── plans/                   implementation plans: YYYY-MM-DD-<topic>.md, kept out of git
```

## How to read it

- To learn what a feature does, open its row in [the feature catalog](features/README.md), then its `feature.md`.
- To learn why something is the way it is, find its id in [the decision log](decisions/README.md) and follow the link to the entry.
- To learn what was agreed before work began, read *Decision* and *Agreed* in its decision entry. Its spec and its plan are working files under `specs/` and `plans/`, kept out of git (D-31 in [the process decisions](decisions/process.md)), so they exist only in the clone where they were written.

## How to write it

Names are lowercase with hyphens and no spaces. Links are relative Markdown links. Everything is in English.

**A feature file** (`docs/features/<feature>/feature.md`) has this shape:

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

Recorded in decisions.md (a link to that file): D-nn, D-nn.
```

**A decision entry** (in `decisions.md` of a feature, or in a topic file under `docs/decisions/`) has this shape:

```markdown
## D-nn: The decision in one line

Status: decided, YYYY-MM-DD
Spec: the title and file name of the spec, without a link, only when there is one

**Before.** The architecture at that moment, in the part this decision touches.

**Decision.** What was chosen, the options that were not, and the reason.

**Agreed.** What follows from it: the scope, rules and limits agreed on that basis.

**Done.** What was built or changed because of it, naming the spec and the plan, with the commit ids.

**Changed.** What is different in the system afterwards.

**Outcome.** How it turned out, better or worse, with the date of each observation.
```

### Rules

- A feature's status is one of `planned`, `in progress`, `live`, `removed`. `feature.md` describes behaviour as it is today, or as designed when the feature is not built; it links to decisions and does not restate them.
- Ids are `D-nn` for decided and `P-nn` for proposed. They are never reused and never renumbered. A decided entry has the status `decided, <date>`; a proposed one has `proposed, <date>`.
- A decision has exactly one entry: in the feature whose behaviour it changes, or in a topic file under `docs/decisions/` if it changes no feature or several. Entries are in date order, oldest first.
- *Before*, *Decision* and *Agreed* are written when the decision is made and are not edited later. *Done*, *Changed* and *Outcome* grow: new lines are added with their date, old lines stay.
- A part with nothing to say yet reads `Nothing yet.` A part of a carried-over decision whose content was never written down says in a sentence what was not recorded, for example "The alternatives and the reason are not recorded."; a part with nothing at all to say about the past reads `Not recorded.` Nothing is invented.
- A reversal is a new decision. The old entry's status becomes `superseded by D-nn`.
- A confirmed proposal keeps its entry. Its heading takes the new `D-nn` id, and the status line names the old one, for example `decided, 2026-12-22 (was P-06, proposed 2026-12-19)`.
- Every entry has one row in the decision log, and every row has an entry.

### Keeping it true

| When | What is updated, in the same commit |
|---|---|
| The owner decides, confirms or reverses something | The entry, the log row, and the inline mark in the architecture file if the text carries one |
| A change alters how a feature behaves | That feature's `feature.md`, and *Done* and *Changed* of the decisions it carries out |
| A new feature appears | A folder with both files and a catalog row |
| A spec is approved | Its status, in the spec file, which is in no commit; when the work ships, `implemented` |
| Something is learned about how a decision turned out | A dated line under *Outcome* |

`just check-docs` checks the shape of this folder.
