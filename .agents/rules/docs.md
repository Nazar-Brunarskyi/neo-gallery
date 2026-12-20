---
paths:
  - "docs/**"
---

# Documentation

`docs/` is the project's memory: what each feature does, and every decision with how it turned out.
Templates and writing rules are in [docs/README.md](../../docs/README.md); this file only says what
is enforced and by what.

- **A feature has `feature.md`, `decisions.md` and a row in the catalog.** `[check: just check-docs]`
  `feature.md` has a `Status:` line with an allowed value and the four headings of the template.
- **`feature.md` describes behaviour as it is today.** `[review]` It is rewritten in the commit that
  changes the behaviour, and it copies nothing from a decision or from the architecture file: it links.
- **A decision has one entry and one log row.** `[check: just check-docs]`
- **Decision ids are never reused or renumbered.** `[review]`
- **An id cited in `AGENTS.md` or under `.agents/` exists in the log.** `[check: just check-docs]`
  Write a placeholder as `D-nn` or `P-nn`.
- **Never edit *Before*, *Decision* or *Agreed* after they are written.** `[review]` *Done*,
  *Changed* and *Outcome* only gain dated lines.
- **Nothing is invented.** `[review]` A part with nothing to say reads `Nothing yet.`; a part whose
  content was never written down says in a sentence what was not recorded; a part with nothing at
  all to say about the past reads `Not recorded.`
- **A reversal is a new decision.** `[review]` The old entry's status becomes `superseded by D-nn`.
- **Specs and plans are named `YYYY-MM-DD-<topic>.md`.** `[review]`
- **A spec has a `| Status |` row in its header table.** `[check: just check-docs]`
- **No tracked file links to a spec or a plan.** `[review]` They are kept out of git (D-31), so the
  link works only in the clone that wrote them, where `just check-agents` cannot see it break.
  Give the title and the file name in words.
- **Keep `docs/` true in the same commit.** `[review]` The "Keeping it true" table in
  [docs/README.md](../../docs/README.md) names what is updated when.
- **No link to a target that does not exist, also in examples.** `[check: just check-agents]`
  In a template, describe the link in words.

For deciding or confirming something, use the skill
[recording-architecture-decisions](../skills/recording-architecture-decisions/SKILL.md).

## Done means

`just check-docs` and `just check-agents` print `ok`, and you report their output. For a change in
behaviour you name the `feature.md` you rewrote, or say why none changes.
