---
name: maintaining-agent-files
description: Use when adding or changing a rule, skill, role, AGENTS.md or anything under .agents/, when an instruction turns out to be wrong or stale, or when just check-agents fails.
---

# Maintaining agent files

Everything agents read lives in `.agents/`. Tool folders such as `.claude/` only link to it.
[.agents/README.md](../../README.md) explains the layout and which tool reads what.

## Where does it go

| You want to write... | Put it in |
|---|---|
| a constraint that applies to every task | the "Core rules" list in the root `AGENTS.md` |
| a constraint for one area of the repo | the matching file in `.agents/rules/` |
| a multi-step procedure used for some tasks | a skill in `.agents/skills/<name>/SKILL.md` |
| a scope of work with its own owner | a role in `.agents/agents/<name>.md` |
| what the system is, or why it is so | what it is in `.agents/ARCHITECTURE.md`, why in [the decision log](../../../docs/decisions/README.md), through the skill `recording-architecture-decisions` |

## Before adding a rule

A new rule must be all three: non-obvious to someone who knows the code, met more than once, and
specific enough to act on. Write traps to avoid, not a map of the code: maps go stale and an agent
can read the code. Editing or tightening an existing rule is always welcome.

## Steps

1. Write the change in the one place it belongs. Do not repeat a rule in two files; link instead.
2. Tag every rule with what catches a violation: `[check: <command>]` or `[review]`.
3. A new rule file needs `paths:` frontmatter and a row in the "Read the guide for your area" table of `AGENTS.md`.
4. A new skill needs `name` equal to its folder, a `description` that starts with "Use when" and
   states only when to use it, and a row in the skills table of `AGENTS.md`.
5. A new role needs `name` equal to its file name, a `description`, and a row in the roles table.
6. If an instruction and the code disagree, the code is right: fix the instruction in the same change.
7. Run `just check-agents` and report its output.
