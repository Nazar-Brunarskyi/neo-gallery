---
name: adding-just-recipes
description: Use when adding or changing a just recipe, a shell script, or a tool the project requires, or when a command fails on Windows or on a path with a space.
---

# Adding just recipes, scripts and tools

The constraints are in [.agents/rules/tooling.md](../../rules/tooling.md). This skill is the procedure.

`just` is the only entry point. A command that exists only in someone's shell history, or only
works on one system, does not exist.

## Which justfile

| The recipe... | Goes to |
|---|---|
| works on one zone | that zone's `justfile` (`crates/`, `apps/*/`, `infrastructure/aws/`) |
| orders steps across zones, like "build the core, then the app" | the root `justfile` |

Recipes in a zone run inside that zone's folder, so use paths relative to it.

## Rules

- Use the shared verbs: `dev` or `run`, `build`, `test`, `lint`, `fmt`. Add a new verb only when none fits.
- Put a one-line comment above the recipe. It becomes the description in `just --list`.
- Helpers start with `_`.
- POSIX sh only. No bash-only syntax, no PowerShell. On Windows recipes run in Git Bash.
- More than a few lines, or any branching: write a script and call it as `sh path/to/script.sh`.
- Start every script with `set -eu` and quote every path. A path may contain a space.
- No absolute paths, except a system tool's fixed install location (see the tooling rule).

## A new tool

If a recipe needs a tool, add a row to `dependencies` in the same change:

```
# group    command        macos              windows
infra      aws            brew:awscli        winget:Amazon.AWSCLI
```

The second column is the command that must be on PATH. A package is `installer:name`, with
installers `brew`, `winget`, `cargo`, `npm`, `uv`. Groups: `base`, `web`, `android`, `infra`, `agents`, `runner`.

## Check

```
sh -n path/to/script.sh              # syntax of every script you touched
just --list --list-submodules        # the recipe appears, with its description
just <zone> <recipe>                 # run it
sh scripts/deps.sh check <group>     # the tool is found or reported missing
```

Report what you ran. If you could not run a recipe because a tool or an app is missing, say so.
