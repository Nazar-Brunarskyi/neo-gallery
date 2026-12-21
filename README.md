# NeO Gallery

Uploads photos and videos to S3 storage you own, and lets you browse and view them. It runs as a desktop app (macOS, Windows 10+), an Android app and a web version.

Everything for coding agents (Claude, Codex, Grok and others) lives in [.agents/](.agents/README.md): the architecture in [.agents/ARCHITECTURE.md](.agents/ARCHITECTURE.md), rules by area, skills and roles. The entry point for agents is [AGENTS.md](AGENTS.md).

What each feature does and the history of every decision are in [docs/](docs/README.md): a catalog of features, one folder per feature, and the decision log.

## Status

A skeleton: the folder structure, commands, scripts and empty Rust crates, an account server that answers `GET /health`, and a CDK app with two stacks for it, the infrastructure and the server. The web and desktop (macOS) apps exist, each with one button that asks the server for a number through the core. The Android app is not generated yet; its folder has a `README.md` that says how it will be created.

## Getting started

```sh
sh scripts/deps.sh check base      # which of the required tools are already installed
sh scripts/deps.sh install base    # install the missing ones
just install                       # install the JavaScript dependencies, which lint and test need
just                               # list every command
just hooks-install                 # turn on the git hooks in .githooks/ for this clone
```

On Windows, run commands from Git Bash: every recipe and script is written in `sh`.

The first `cargo` run in this folder downloads the Rust version pinned in `rust-toolchain.toml`.

## Commands

Everything runs through `just <zone> <verb>`. Zones: `core`, `desktop`, `web`, `android`, `server`, `aws`. Verbs: `dev` or `run`, `build`, `test`, `lint`, `fmt`.

```sh
just lint            # checks for every zone that exists
just test            # tests for every zone that exists
just core check-wasm # the core must build for the browser
just check-agents    # the agent files are consistent with each other
```

## AWS

Copy `.env.example` to `.env` and fill in the profile and the region. The deployment order is described in [infrastructure/aws/README.md](infrastructure/aws/README.md).
