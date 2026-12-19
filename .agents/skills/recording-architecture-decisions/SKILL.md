---
name: recording-architecture-decisions
description: Use when the owner decides, confirms or reverses something about the design, when proposing a design choice the owner has not confirmed, or when a task conflicts with .agents/ARCHITECTURE.md.
---

# Recording architecture decisions

[.agents/ARCHITECTURE.md](../../ARCHITECTURE.md) is the only record of what was decided. A decision
that lives only in a chat or in code is lost to the next person or agent.

## The two statuses

| Status | Meaning | Who may set it |
|---|---|---|
| `[decided]` | confirmed by the owner | only after the owner said so |
| `[proposed]` | in use, not confirmed | anyone |

## What to do

| Situation | Action |
|---|---|
| The owner decides something | Update the section it belongs to, add or update its row in the decision log as `D-nn` with today's date, and remove it from "Open questions". |
| The owner confirms a proposal | Move its row from `P-nn` to the next free `D-nn` and change the status wherever the text carries it. |
| You make a design choice the owner did not confirm | Write it into the right section as `[proposed]`, add a `P-nn` row, and tell the owner. |
| You find a question only the owner can answer | Add it to "Open questions", and ask. |
| The owner postpones something | Move it to "Deferred" with the date and what to build in the meantime. |
| The owner reverses a decision | Rewrite every section that depended on it, not only its row. |
| Your task conflicts with a `[decided]` item | Stop. Say which item, and ask before going on. |

## How to write it

- State the decision, then the reason in one sentence. Leave out how the discussion went.
- Ids are never reused or renumbered. Rules and code comments refer to them.
- Keep "Components" true to the real folders. If you add or move a folder, update it in the same change.
- If a change affects an invariant, update the "Invariants" table and the rule file that cites it.
- Say *viewing* or *thumbnail*, never *preview*.
- After editing, read the whole file once for statements that now contradict each other, then run `just check-agents`.
