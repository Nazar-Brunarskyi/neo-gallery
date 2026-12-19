# Skills

Skills are procedures an agent loads when a task matches. They follow the
[Agent Skills](https://agentskills.io/specification) format: one folder per skill with a `SKILL.md`.

## Skill or rule

| Content | Where |
|---|---|
| A constraint, a "never", a one-line guardrail | a rule in `.agents/rules/` |
| Something every session needs | the root `AGENTS.md` |
| Steps to follow for one kind of task | a skill, here |

## Format

```
.agents/skills/
└── my-skill/
    ├── SKILL.md        required
    └── reference.md    optional, linked from SKILL.md
```

```yaml
---
name: my-skill
description: Use when <the situations and symptoms that should trigger it>.
---
```

- `name` equals the folder name: lowercase letters, digits and hyphens.
- `description` starts with "Use when" and states only *when* to use the skill. Do not summarise
  the steps there: an agent that reads a summary follows it and skips the skill.
- Keep a skill short. Link to the rule file for constraints instead of repeating them.

Run `just check-agents` after any change. To add or change a skill, follow
[maintaining-agent-files](maintaining-agent-files/SKILL.md).

## Status

These skills were written from the architecture and have not yet been tested against agents on real tasks.
