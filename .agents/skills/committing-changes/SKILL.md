---
name: committing-changes
description: Use when about to commit, when a pre-commit check fails, or when a review of a change returns findings.
---

# Committing changes

The commit rules are the core rule and "Ask the owner first" in [AGENTS.md](../../../AGENTS.md), and
[D-29](../../../docs/decisions/process.md). The design is section 7
of [the spec](../../../docs/specs/2026-12-20-docs-flow-and-commit-harness.md). This skill is the
procedure. The git hook runs the mechanical checks again at commit time; it does not replace the steps.

## Steps

1. Stage this change's files by name. Never `git add -A` or `git add .`.
2. Run `just pre-commit`, then `just <zone> test` for every touched zone that the root `test`
   recipe lists, `just test-scripts` when `scripts/` or `.githooks/` is touched, and
   `just core check-wasm` when `crates/` is touched. Fix every failure before going on. The
   hook's checks read the working tree, not the staged content, so a partly staged file or an
   untracked scratch `.md` can fail or pass a commit it is not part of.
3. Review the staged change. The `architecture-reviewer` role reads `git diff --cached` against
   the rules for the paths touched, the invariants, the `[decided]` items, the approved spec when
   there is one, and the documentation loop, and looks for a secret in the change. A tool without
   subagents does this review itself.
4. Commit the change as staged, whatever the review found, unless a finding stops the commit
   (see below).
5. If there are findings, fix them, run step 2 again, and commit the fixes separately. The subject
   is `Fix review findings: <subject of the reviewed commit>`; the body lists each finding and
   what was changed.
6. The reviewer reads the fix commit once. Anything that survives goes to the owner. There is no
   third round.
7. Report both commit ids, the findings, and anything left unfixed with the reason.

## What stops a commit

Two findings stop it and go to the owner instead of being committed:

- a secret in the change (a key, a token, a password, a `.env` file);
- a conflict with a `[decided]` item in `.agents/ARCHITECTURE.md`.

## Rules for findings

- A finding about something the change does not touch is a suggestion: report it, do not fix it.
- A finding that comes up a second time becomes a rule, or a command when a command can catch it.
  Add it with [maintaining-agent-files](../maintaining-agent-files/SKILL.md).

## Who may commit

- An approved plan authorises the commits it lists and their fix commits.
- Outside a plan, ask the owner before committing.
- Pushing always asks.
- Never use `--no-verify`. If a hook fails, fix the cause. If the hook itself is wrong, tell the owner.
- In a project, the session that runs the plan commits. Implementer subagents write the change
  and report; they do not commit and do not start reviewers. Superpowers' task review runs after
  the task's commits (spec section 6), and what it finds is committed through this procedure too.

If the hook is not active in your clone, run `just hooks-install`.
