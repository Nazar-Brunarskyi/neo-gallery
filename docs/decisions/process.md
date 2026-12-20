# Process: decisions

Decisions about how the repository is documented and run, oldest first. They belong to no single feature. Sources: [the architecture file](../../.agents/ARCHITECTURE.md), the specs in [docs/specs](../specs/2026-12-20-docs-flow-and-commit-harness.md) and git history.

## D-27: Documentation lives in docs/, and the decision log moves there

Status: decided, 2026-12-20
Spec: [Documentation, work flow and commit harness: design](../specs/2026-12-20-docs-flow-and-commit-harness.md)

**Before.** There was no `docs/` folder. The decision log was a table inside `.agents/ARCHITECTURE.md`, which called itself the single record of how NeO Gallery is built and why. Each of its 36 rows held one line, a status and a date. Anything longer lived in the text of that file and in git history.

**Decision.** Documentation lives in `docs/`: per feature a `feature.md` and a `decisions.md`, plus one log of every decision of the project. The log moves there from the architecture file. Three approaches were weighed for where a decision is recorded. A kept the log table in `.agents/ARCHITECTURE.md`, put the long record in `docs/` and added a second dated table in `docs/decisions/`: two tables with the same rows, which drift. B moves the log to `docs/decisions/README.md`, while `ARCHITECTURE.md` keeps the inline `[decided]` and `[proposed]` marks and links to the log. C is one file per decision: the owner asked for a decisions file next to each feature file, and forty small files read worse than one history per feature. B was chosen, with the long records grouped per feature as the owner asked. The owner approved the spec and its design artifact on 2026-12-20.

**Agreed.** The feature catalog is a table, with a status of `planned`, `in progress`, `live` or `removed`. A `feature.md` describes behaviour as it is today, with the headings "How it works", "Rules and edge cases", "Where it runs" and "Decisions", and does not restate a decision. A decision entry has six parts: *Before*, *Decision*, *Agreed*, *Done*, *Changed* and *Outcome*. Ids are never reused or renumbered. A decision has exactly one entry, in the feature whose behaviour it changes, or in a topic file under `docs/decisions/` when it changes no feature or several. *Before*, *Decision* and *Agreed* are not edited after they are written; *Done*, *Changed* and *Outcome* grow with dated lines. A part with nothing to say reads `Nothing yet.` and a part never written down reads `Not recorded.` A reversal is a new decision and the old entry becomes `superseded by D-nn`. A confirmed proposal keeps its entry under the new id. The log is one table in date order. The owner also chose the initial list of eight features: storages, account, upload, folders, android-sync, viewing, thumbnails and metadata.

**Done.** The plan [2026-12-20-docs-flow-and-commit-harness.md](../plans/2026-12-20-docs-flow-and-commit-harness.md) carries it out. Its Tasks 1 to 3 built the checker `scripts/check-docs.sh`, the eight feature folders with their entries, and the log with the topic files, which carry over all 36 earlier decisions and add this one.

**Changed.** The decision log is no longer in `.agents/ARCHITECTURE.md`, which points to `docs/decisions/README.md` instead and keeps the inline marks. `just check-docs` checks the shape of `docs/`.

**Outcome.** Nothing yet.

## D-28: Work larger than a small change goes spec, approval, plan, approval, implementation

Status: decided, 2026-12-20
Spec: [Documentation, work flow and commit harness: design](../specs/2026-12-20-docs-flow-and-commit-harness.md)

**Before.** There was no fixed path from a request to code. The Superpowers plugin was enabled for the project in `.claude/settings.json` with its defaults: specs and plans under `docs/superpowers/`, a spec committed as soon as it was written, "a quick, clear task: do it", implementers committing per task, a linked worktree per piece of work, and one review of each task after its commit.

**Decision.** Work larger than a small change goes spec and design artifact, approval, plan, approval, implementation, on a `work/<topic>` branch. Superpowers runs the steps, and each task gets two reviews: the repository's own, before the commit, and Superpowers' task review, after the task's commits. The owner chose the branch rule (a `work/<topic>` branch per project, merged into `main` with a fast-forward when the owner says so, small changes on `main`) and the two reviews. The author made one more call, which the owner may overturn: where specs and plans live. Three approaches were weighed. A is `docs/specs/` and `docs/plans/`, committed, so that decision entries can link to both the spec and the plan. B is the Superpowers default, `docs/superpowers/specs` and `docs/superpowers/plans`, which is the same content under a tool's name. C is outside git, which leaves nothing to link a decision to. A was chosen. The author also decided, and the owner may overturn, that implementer subagents do not commit and the session that runs the plan does, so that every commit passes the commit procedure, and that the design artifact is written in the language of the conversation. The owner approved the whole spec and its design artifact on 2026-12-20.

**Agreed.** Of what follows, the owner chose explicitly the branch rule and the two reviews; the three calls named under Decision are the author's and the owner may overturn them; the rest of section 6 of the spec stands on the owner's approval of the spec as a whole. Every request is sized in one line, and the owner can override the size. A small change (a fix, a text or config change, or a change with one obvious shape inside existing files) gets a few lines of design in the chat and one stop for approval. A project (a new feature, command, hook, skill, script or public contract, a change with more than one reasonable shape, or anything uncertain) gets a spec in `docs/specs/` and a design artifact, written together, then a plan in `docs/plans/`, and two stops: the spec with its artifact, then the plan. No stop is skipped or inferred, and nothing is edited before one explicit approval. The spec is committed after the owner approves it. The design artifact is one web page per piece of work; a revision updates the same page, and its address goes in the spec's header. A tool that cannot publish one writes a self-contained HTML file outside the repository. A project is built on a `work/<topic>` branch in the current checkout; a linked worktree is used only when two sessions work at once. When the final review of the whole branch is clean, the owner is asked, and the branch is merged into `main` with a fast-forward. The two reviews run in this order and look at different things: the repository's review checks the rules, the invariants, the `[decided]` items and the documentation loop; Superpowers' task review checks the task against the plan and the spec, and the quality of the code. What the second finds is committed through the commit procedure like any other change.

**Done.** The skill `.agents/skills/planning-a-change/SKILL.md`, the section "How work flows" in `AGENTS.md`, the "Work flow" bullet under "Tooling" in `.agents/ARCHITECTURE.md`, and the Superpowers paragraph in `.agents/README.md`. Task 6 of the plan [2026-12-20-docs-flow-and-commit-harness.md](../plans/2026-12-20-docs-flow-and-commit-harness.md) writes them, and that plan is run under the flow it defines.

**Changed.** Nothing yet.

**Outcome.** Nothing yet.

## D-29: Every commit passes the mechanical checks; review findings are fixed in a second commit

Status: decided, 2026-12-20
Spec: [Documentation, work flow and commit harness: design](../specs/2026-12-20-docs-flow-and-commit-harness.md)

**Before.** Checks were run by hand before work was reported as done, and every commit was asked of the owner (`AGENTS.md`, "Ask the owner first"). Nothing ran at commit time, and nothing recorded what a review found.

**Decision.** Two layers run before a commit. The first is mechanical: tracked git hooks in `.githooks/`, turned on with `git config core.hooksPath .githooks`, with `sh scripts/pre-commit.sh` as the hook. Three approaches were weighed. A is tracked hooks. B is lefthook, which adds parallel runs and file globs at the price of a new required tool and a YAML file. C is Claude Code hooks only, which the owner's own commits and other tools would bypass. A was chosen; that choice is the author's call, which the owner may overturn. The second layer is a review of the staged change, followed as the skill `committing-changes`. Two approaches were weighed for the findings. A reviews the staged change, commits it as it is and fixes the findings in a second commit; the history shows what review caught, which is how a repeated finding becomes a rule or a command. B fixes before committing, which gives one clean commit but hides the corrections. A was chosen, and the owner asked for it. The owner also decided who may commit, on 2026-12-20: an approved plan authorises the commits it lists and their fix commits; outside a plan the agent asks; pushing always asks. The author chose, and the owner may overturn, that tests stay out of the hook and run in the commit procedure and in `just ci`, and that implementer subagents do not commit.

**Agreed.** A mechanical failure stops the commit; so do a secret in the change and a conflict with a `[decided]` item, which go to the owner. Any other finding does not stop the commit: it is fixed in a separate commit whose subject is `Fix review findings: <subject of the reviewed commit>`, and the reviewer reads that commit once, with no third round (the author's call). A finding about something the change does not touch is a suggestion, and a finding that comes up a second time becomes a rule, or a command when a command can catch it. `--no-verify` is never used. Who may commit: an approved plan authorises the commits it lists and their fix commits; outside a plan the agent asks the owner before committing; pushing always asks.

**Done.** `scripts/pre-commit.sh` with its tests `scripts/tests/pre-commit.test.sh`, the hook `.githooks/pre-commit`, the skill `.agents/skills/committing-changes/SKILL.md`, the recipes `just pre-commit` and `just hooks-install`, and the changes to `AGENTS.md` and `.agents/ARCHITECTURE.md`. Task 5 of the plan [2026-12-20-docs-flow-and-commit-harness.md](../plans/2026-12-20-docs-flow-and-commit-harness.md) carries it out.

**Changed.** Nothing yet.

**Outcome.** Nothing yet.

## D-30: A Graphify knowledge graph is kept per clone, outside git, and refreshed by git hooks

Status: decided, 2026-12-20
Spec: [Documentation, work flow and commit harness: design](../specs/2026-12-20-docs-flow-and-commit-harness.md)

**Before.** An agent found its way by reading files again in each session. Nothing mapped where a thing lives or what connects to what, in the code or in `docs/`.

**Decision.** The owner asked for a knowledge graph (Graphify) beside the documentation. The graph is local to each clone and kept out of git, `just graph` builds it, and the git hooks in `.githooks/` refresh it. Graphify's own installers are not used. The author chose, and the owner may overturn, to add two session guards to `.claude/settings.json` that remind a session to query the graph first. The owner approved the whole spec and its design artifact on 2026-12-20.

**Agreed.** Of what follows, the owner asked for Graphify; the session guards are the author's call, which the owner may overturn; the rest of section 9 of the spec stands on the owner's approval of the spec as a whole. Graphify 0.9.40 is installed with `uv` (PyPI package `graphifyy`, pinned), listed as the group `agents` in `dependencies`. `graphify-out/` is in `.gitignore`: each clone builds its own graph, and `scripts/check-agents.sh` skips it in the link check. `just graph` runs `graphify update .`, which reads code and the structure of Markdown files locally, with no model and no network, and is the first build. `scripts/graph-rebuild.sh`, called by the hooks `post-commit`, `post-checkout`, `post-merge` and `post-rewrite`, starts the same update detached and always exits 0. It does nothing when there is no graph, when `graphify` is not installed, when `GRAPHIFY_SKIP_HOOK=1`, in a linked worktree, after a commit or a checkout made during a rebase, after a checkout made during a merge or cherry-pick, after a checkout that is not a branch switch, and after a rewrite that is not a rebase. Links that come from what a document says need the model-based pass, which costs tokens and is the owner's manual step, never a hook. `.graphifyignore` lists what the graph does not read. `graphify install`, `graphify hook install` and `graphify claude install` are never run in this repository: they write into `.git/hooks`, `CLAUDE.md` and `.claude/`, against D-19 and against the hooks in `.githooks/`. The graph locates; `docs/` and the code are the authority, and an `INFERRED` edge is confirmed in its source before it is stated.

**Done.** `scripts/graph-rebuild.sh` with its tests `scripts/tests/graph-rebuild.test.sh`, the hooks `.githooks/post-commit`, `.githooks/post-checkout`, `.githooks/post-merge` and `.githooks/post-rewrite`, `.graphifyignore`, the skill `.agents/skills/using-the-code-graph/SKILL.md`, the recipe `just graph`, the group `agents` in `dependencies` and the installer `uv` in `scripts/deps.sh`, the two guards in `.claude/settings.json`, and the changes to `.gitignore`, `scripts/check-agents.sh`, `AGENTS.md`, `.agents/ARCHITECTURE.md` and `.agents/README.md`. Task 7 of the plan [2026-12-20-docs-flow-and-commit-harness.md](../plans/2026-12-20-docs-flow-and-commit-harness.md) carries it out.

**Changed.** Nothing yet.

**Outcome.** 2026-12-20: the first `just graph` printed 311 nodes, 339 edges and 63 communities, all extracted from files with no model. The graph holds little of the product, because the Rust crates are stubs.
