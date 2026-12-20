---
paths:
  - "docs/**"
---

# Documentation

`docs/` is the project's memory: what each feature does, and every decision with how it turned out.
Templates and writing rules are in [docs/README.md](../../docs/README.md); this file only says what
is enforced and by what.

- **A feature has `feature.md`, `decisions.md` and a row in the catalog.** `[check: just check-docs]`
- **`feature.md` describes behaviour as it is today.** `[review]` It is rewritten in the commit that
  changes the behaviour, and it copies nothing from a decision or from the architecture file: it links.
- **A decision has one entry and one log row.** `[check: just check-docs]`
- **Never edit *Before*, *Decision* or *Agreed* after they are written.** `[review]` *Done*,
  *Changed* and *Outcome* only gain dated lines.
- **Nothing is invented.** `[review]` A part with nothing to say reads `Nothing yet.`; a part whose
  content was never written down reads `Not recorded.`
- **A reversal is a new decision.** `[review]` The old entry's status becomes `superseded by D-nn`.
- **Specs and plans are named `YYYY-MM-DD-<topic>.md`, and a spec has the header table.**
  `[check: just check-docs]`
- **No link to a target that does not exist, also in examples.** `[check: just check-agents]`
  In a template, describe the link in words.

For deciding or confirming something, use the skill
[recording-architecture-decisions](../skills/recording-architecture-decisions/SKILL.md).

## Done means

`just check-docs` and `just check-agents` print `ok`, and you report their output. For a change in
behaviour you name the `feature.md` you rewrote, or say why none changes.
