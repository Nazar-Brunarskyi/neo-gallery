---
paths:
  - "**/justfile"
  - "scripts/**"
  - ".githooks/**"
  - "infrastructure/aws/scripts/**"
  - "dependencies"
  - ".github/**"
---

# Commands, scripts and tools

`just` is the only entry point. A command that lives in someone's shell history does not exist.

- **POSIX sh only.** `[check: sh -n <script>]` No bash-only syntax, no PowerShell. On Windows
  recipes run in Git Bash. (I-15)
- **Quote every path; no absolute paths.** `[review]` A path may contain a space, and the scripts' tests run in a folder whose name has one. (I-14)
  The one exception is a system tool's fixed install location, quoted, such as `/usr/libexec/java_home`:
  it is the same on every machine of that system, while a path into the repository or a user's folder is not.
- **Zone recipes in the zone's `justfile`; cross-zone order in the root one.** `[review]`
- **Shared verbs.** `[review]` `dev` or `run`, `build`, `test`, `lint`, `fmt`. Add a verb only when none fits.
- **A comment above every recipe.** `[check: just --list --list-submodules]` It becomes the description.
- **More than a few lines, or any branching, is a script.** `[review]` Call it as `sh path/to/script.sh`, never by bare path.
- **A tool a recipe needs is a row in `dependencies`,** added in the same change. `[check: sh scripts/deps.sh check all]`
- **Every workflow is started by hand.** `[check: just check-workflows]` (I-16) Its one trigger is `workflow_dispatch`,
  written as `on:` alone on its line with `workflow_dispatch:` alone under it. Top-level keys are plain, unquoted
  and each appears once; a file is one YAML document. A form the check does not know fails.
- **Pin every third-party action.** `[check: just check-workflows]` In a workflow and in an `action.yml` under
  `.github/actions/`, write `uses: <ref>` as a plain key (alone or after `- `), with the 40 lowercase hexadecimal
  characters of a commit after the one `@`, complete on that line. A local action lives under `./.github/actions/`,
  where the check reads it; any other local path fails. Flow style, a quoted key or a space before the colon fails,
  and so does a carriage return or a Unicode line break inside a line.
- **Installing tools needs the owner's say-so.** `[review]` Checking does not.

For the step-by-step procedure use the skill [adding-just-recipes](../skills/adding-just-recipes/SKILL.md).

## Done means

The recipe appears in `just --list --list-submodules` with a description, you ran it, and you
report what you could not run because a tool or an app is missing.
