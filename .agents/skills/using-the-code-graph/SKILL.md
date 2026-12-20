---
name: using-the-code-graph
description: Use when a question is about where something lives or what connects to what in the code or the documentation, or when the graph in graphify-out is missing or stale.
---

# Using the code graph

The graph is a local map of the code and of the structure of the Markdown files, built by
Graphify. It is not in git: each clone builds its own. The decision is
[D-30](../../../docs/decisions/process.md).

## Ask the graph first

When `graphify-out/graph.json` exists, ask it before searching files for a "where is" or "what
connects to" question.

| Command | Use it for | Example |
|---|---|---|
| `graphify query "<question>"` | finding the nodes related to a question | `graphify query "where is the bucket layout described"` |
| `graphify explain "<node>"` | one node and its neighbours | `graphify explain "check-docs.sh"` |
| `graphify path "<a>" "<b>"` | how two nodes connect | `graphify path "pre-commit.sh" "check-agents.sh"` |
| `graphify affected "<node>"` | what a change to a node reaches | `graphify affected "deps.sh"` |

## What to trust

- The graph locates. `docs/` and the code are the authority: read the source before you state a fact.
- An edge marked `INFERRED` is a guess. Confirm it in its source file before you state it.
- A node that is missing may mean the graph is stale, not that the thing does not exist.

## Build and refresh

- `just deps-check agents` shows whether `graphify` is installed. `just deps-install agents`
  installs it, with the owner's say-so: installing tools is on the "Ask the owner first" list in
  [AGENTS.md](../../../AGENTS.md).
- `just graph` builds the graph, or refreshes it. It reads code and the structure of Markdown
  files locally, with no model and no network.
- After a commit, a branch switch, a merge and a rebase, the hooks in `.githooks/` refresh a graph
  that already exists, in the background. The output goes to `$HOME/.cache/graphify-rebuild.log`.
- `GRAPHIFY_SKIP_HOOK=1` pauses the refresh for one command.
- Links that come from what a document says need the model-based pass (`/graphify .` in a
  session). It costs tokens: it is the owner's manual step, and no hook runs it.
- `.graphifyignore` lists what the graph does not read.

## Never run here

`graphify install`, `graphify hook install` and `graphify claude install` write into
`.git/hooks`, `CLAUDE.md` and `.claude/`, which this repository manages itself: the hooks are in
`.githooks/`, and the agent files are under `.agents/` (D-19).

## The session guards

The two guards in `.claude/settings.json` add a note to a tool call. The wording is Graphify's
own: it says the query is mandatory before files are read, even in subagents, or that the graph
may be stale and `graphify update` should run. This repository treats the note as advice:

- A file whose path is already known is read directly. The guides named in `AGENTS.md` are read
  first, as before.
- The refresh is `just graph`, never `graphify update` typed by hand. A read-only role does not
  refresh.

The guards are silent when `graphify` or the graph is missing, and they never block a call.
