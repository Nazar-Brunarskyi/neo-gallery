# Process: decisions

Decisions about how the repository is documented and run, oldest first. They belong to no single feature. Sources: [the architecture file](../../.agents/ARCHITECTURE.md), the specs in [docs/specs](../specs/2026-12-20-docs-flow-and-commit-harness.md) and git history.

## D-27: Documentation lives in docs/, and the decision log moves there

Status: decided, 2026-12-20
Spec: [Documentation, work flow and commit harness: design](../specs/2026-12-20-docs-flow-and-commit-harness.md)

**Before.** There was no `docs/` folder. The decision log was a table inside `.agents/ARCHITECTURE.md`, which called itself the single record of how NeO Gallery is built and why. Each of its 36 rows held one line, a status and a date. Anything longer lived in the text of that file and in git history.

**Decision.** Documentation lives in `docs/`: per feature a `feature.md` and a `decisions.md`, plus one log of every decision of the project. The log moves there from the architecture file. Three approaches were weighed for where a decision is recorded. A kept the log table in `.agents/ARCHITECTURE.md`, put the long record in `docs/` and added a second dated table in `docs/decisions/`: two tables with the same rows, which drift. B moves the log to `docs/decisions/README.md`, while `ARCHITECTURE.md` keeps the inline `[decided]` and `[proposed]` marks and links to the log. C is one file per decision: the owner asked for a decisions file next to each feature file, and forty small files read worse than one history per feature. B was chosen, with the long records grouped per feature as the owner asked. The owner approved the spec and its design artifact on 2026-12-20.

**Agreed.** The feature catalog is a table, with a status of `planned`, `in progress`, `live` or `removed`. A `feature.md` describes behaviour as it is today, with the headings "How it works", "Rules and edge cases", "Where it runs" and "Decisions", and does not restate a decision. A decision entry has six parts: *Before*, *Decision*, *Agreed*, *Done*, *Changed* and *Outcome*. Ids are never reused or renumbered. A decision has exactly one entry, in the feature whose behaviour it changes, or in a topic file under `docs/decisions/` when it changes no feature or several. *Before*, *Decision* and *Agreed* are not edited after they are written; *Done*, *Changed* and *Outcome* grow with dated lines. A part with nothing to say reads `Nothing yet.` and a part never written down reads `Not recorded.` A reversal is a new decision and the old entry becomes `superseded by D-nn`. A confirmed proposal keeps its entry under the new id. The log is one table in date order. The owner also chose the initial list of eight features: storages, account, upload, folders, android-sync, viewing, thumbnails and metadata.

**Done.** The plan [2026-12-20-docs-flow-and-commit-harness.md](../plans/2026-12-20-docs-flow-and-commit-harness.md) carries it out. Its Tasks 1 to 3 built the checker `scripts/check-docs.sh`, the eight feature folders with their entries, and the log with the topic files, which carry over all 36 earlier decisions and add this one.

**Changed.** The decision log is no longer in `.agents/ARCHITECTURE.md`, which points to `docs/decisions/README.md` instead and keeps the inline marks. `just check-docs` checks the shape of `docs/`.

**Outcome.** Nothing yet.
