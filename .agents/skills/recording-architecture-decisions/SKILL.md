---
name: recording-architecture-decisions
description: Use when the owner decides, confirms or reverses something about the design, when proposing a design choice the owner has not confirmed, or when a task conflicts with .agents/ARCHITECTURE.md.
---

# Recording architecture decisions

The decision log in [docs/decisions/README.md](../../../docs/decisions/README.md) is the list of
what was decided, and each decision's entry under `docs/` is its record; the shape of an entry is in
[docs/README.md](../../../docs/README.md). [.agents/ARCHITECTURE.md](../../ARCHITECTURE.md) carries
the status of each choice in its text. A decision that lives only in a chat or in code is lost to the
next person or agent.

## The two statuses

| Status | Meaning | Who may set it |
|---|---|---|
| `[decided]` | confirmed by the owner | only after the owner said so |
| `[proposed]` | in use, not confirmed | anyone |

## What to do

| Situation | Action |
|---|---|
| The owner decides something | Update the section it belongs to, write its entry and its log row as `D-nn` with today's date, and remove it from "Open questions". |
| The owner confirms a proposal | Keep its entry, give its heading and log row the next free `D-nn`, name the old id in the status line, and change the status wherever the text carries it. |
| You make a design choice the owner did not confirm | Write it into the right section as `[proposed]`, write its entry and a `P-nn` log row, and tell the owner. |
| You find a question only the owner can answer | Add it to "Open questions", and ask. |
| The owner postpones something | Move it to "Deferred" with the date and what to build in the meantime. |
| The owner reverses a decision | Write a new decision, mark the old entry `superseded by D-nn`, and rewrite every section that depended on it, not only its row. |
| Your task conflicts with a `[decided]` item | Stop. Say which item, and ask before going on. |

## How to write it

- State the decision, then the reason in one sentence. Leave out how the discussion went.
- Ids are never reused or renumbered. Rules and code comments refer to them.
- Keep "Components" true to the real folders. If you add or move a folder, update it in the same change.
- If a change affects an invariant, update the "Invariants" table and the rule file that cites it.
- Say *viewing* or *thumbnail*, never *preview*.
- After editing, read the whole file once for statements that now contradict each other, then run `just check-agents` and `just check-docs`.
