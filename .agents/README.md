# .agents

Everything a coding agent needs to work in this repository, in one tool-neutral place.

```
.agents/
├── ARCHITECTURE.md    what the system is, the status of each choice, the invariants
├── rules/             constraints for one area each, scoped by path
├── skills/            procedures an agent loads when a task matches
└── agents/            roles: a scope of work with its own owner
```

The root [AGENTS.md](../AGENTS.md) is the entry point and routes to all of it.

The project's documentation is not here: the feature catalog and the full history of every
decision live in [docs/](../docs/README.md).

## Which tool reads what

One source, several ways in. Nothing here is copied: tool folders are links.

| Tool | Entry point | Rules by path | Skills | Roles |
|---|---|---|---|---|
| Claude Code | `CLAUDE.md`, which imports `AGENTS.md` | `.claude/rules` → `rules/`, through `paths:` | `.claude/skills` → `skills/` | `.claude/agents` → `agents/` |
| Codex | `AGENTS.md`, root and nested | the nested `AGENTS.md` in each zone | `.agents/skills/` directly | the roles table in `AGENTS.md` |
| Grok Build | `AGENTS.md`; it also reads `CLAUDE.md` and `.claude/` | as for Claude Code | as for Claude Code | as for Claude Code |
| Cursor, Copilot, Gemini CLI and others | `AGENTS.md` | the table in `AGENTS.md` | `.agents/skills/` or `.claude/skills` where supported | the roles table in `AGENTS.md` |

This table reflects the tools' documentation as of December 2026. Check a tool's own docs before
relying on a row.

Three mechanisms cover the rules so that no tool is left out: the table in the root `AGENTS.md`
(every tool), `paths:` frontmatter (tools that scope rules by path), and a short `AGENTS.md` in
each zone that points to its guide (tools that read the nearest `AGENTS.md`).

## Keeping it healthy

- **One place per fact.** A rule lives in one file; other files link to it.
- **Every rule says what catches a violation**: `[check: <command>]` or `[review]`. A rule a
  command can enforce should become a command.
- **A high bar for new rules**: non-obvious, met more than once, specific enough to act on.
- **Traps, not maps.** Do not describe module layout here; it goes stale and the code is readable.
- **The code wins.** If an instruction is wrong, fix it in the same change that found it.
- **`just check-agents`** verifies frontmatter, the tables in `AGENTS.md`, the tool links and
  every relative link in these files. It runs in `just ci`.

To change anything here, follow the skill
[maintaining-agent-files](skills/maintaining-agent-files/SKILL.md).

## Windows

`.claude/rules`, `.claude/skills` and `.claude/agents` are symbolic links. On Windows, turn on
Developer Mode and run `git config core.symlinks true` before cloning, or the links arrive as
plain text files. `just check-agents` reports that case.

## Plugins

`.claude/settings.json` enables the Superpowers plugin for Claude Code in this project. Other
tools install it their own way.

Superpowers runs the flow of a project: `brainstorming`, `writing-plans` and
`subagent-driven-development`. Where its defaults differ from this repository, the repository
wins; the table is in [planning-a-change](skills/planning-a-change/SKILL.md). A tool without
Superpowers follows the same steps by hand.

The same file adds two `PreToolUse` guards for Graphify (`graphify hook-guard search` before Bash,
`graphify hook-guard read` before Read and Glob). They add a note to a call, in Graphify's own
words, which read as an order to query the local graph first; this repository treats the note as
advice. They are silent when `graphify` or the graph is missing, and never block a call. What the
note means here, and the procedure, are in [using-the-code-graph](skills/using-the-code-graph/SKILL.md).

## Where the conventions come from

The layout follows what large open-source projects converged on by late 2026:

| Practice | Seen in |
|---|---|
| `.agents/skills/` as the home, `.claude/skills` as a link to it | Sentry, Next.js, PostHog, Zed |
| Topic guides and the architecture directly under `.agents/`, routed by a table in `AGENTS.md` | PostHog |
| Rules scoped by `paths:` frontmatter | Bitwarden SDK, PhotoPrism |
| An `AGENTS.md` per subtree | Immich, PhotoPrism, Sentry, Next.js |
| Each rule tagged with what enforces it | PostHog |
| A high bar for new rules; traps, not maps | Zed |
| A skill-authoring guide next to the skills | Next.js |
| A layered architecture file with one section per crate | Matrix Rust SDK, Tauri |
