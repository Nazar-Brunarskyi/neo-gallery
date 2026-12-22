# NeO Gallery: the single entry point for every command.
# Each zone has its own module next to its code. This file only connects the
# modules and holds recipes that span several zones.
# On Windows run `just` from Git Bash: every recipe and script uses sh.

set dotenv-load

mod core 'crates'
mod desktop 'apps/desktop'
mod web 'apps/web'
mod android 'apps/android'
mod server 'apps/server'
mod aws 'infrastructure/aws'

# list every command
default:
    @{{ just_executable() }} --list --list-submodules

# install the tools of a group: base, web, android, infra, agents, runner, all
[group('setup')]
deps-install group='base':
    sh scripts/deps.sh install {{ group }}

# check that the tools of a group are installed (base, web, android, infra, agents, runner, all)
[group('setup')]
deps-check group='base':
    sh scripts/deps.sh check {{ group }}

# install JavaScript dependencies
[group('setup')]
install:
    pnpm install

# Android end to end: core for Android, Kotlin bindings, then Gradle
[group('build')]
build-android: core::bindings android::build

# web end to end: core as WebAssembly, then the site
[group('build')]
build-web: core::types core::wasm web::build

# download and register the self-hosted GitHub runner in github-runner/ (once, on the owner's Mac)
[group('runner')]
runner-setup:
    sh scripts/runner.sh setup

# run the self-hosted GitHub runner in the foreground; Ctrl+C stops it
[group('runner')]
runner-start:
    sh scripts/runner.sh start

# unregister the self-hosted GitHub runner from GitHub and delete github-runner/
[group('runner')]
runner-remove:
    sh scripts/runner.sh remove

# A zone joins the pre-commit hook (scripts/pre-commit.sh) when it joins lint and test.

# lint every zone that exists
[group('check')]
lint: core::lint server::lint aws::lint core::types core::wasm web::lint desktop::lint core::bindings android::lint

# test every zone that exists
[group('check')]
test: core::test server::test aws::test core::types core::wasm web::test desktop::test core::bindings android::test test-scripts test-lint-rules

# check that the agent files (rules, skills, roles, links) are consistent
[group('check')]
check-agents:
    sh scripts/check-agents.sh

# check the shape of docs/: catalog, decision entries, log, the status row of specs
[group('check')]
check-docs:
    sh scripts/check-docs.sh

# check that every GitHub Actions workflow is started by hand only
[group('check')]
check-workflows:
    sh scripts/check-workflows.sh

# run the tests of the sh scripts under scripts/
[group('check')]
test-scripts:
    sh scripts/tests/run.sh

# run the tests of the project's own ESLint rules under tools/eslint/
[group('check')]
test-lint-rules:
    node --test --test-reporter=dot "tools/**/*.test.mjs"

# build or refresh the local knowledge graph in graphify-out/ (not in git)
[group('graph')]
graph:
    graphify update .

# run the checks that apply to the staged files
[group('check')]
pre-commit:
    sh scripts/pre-commit.sh

# turn on the tracked git hooks in .githooks/ for this clone
[group('setup')]
hooks-install:
    git config core.hooksPath .githooks

# what CI runs
[group('check')]
ci: lint core::check-wasm test check-agents check-docs check-workflows
