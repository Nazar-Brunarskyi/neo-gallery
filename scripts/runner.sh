#!/bin/sh
# The self-hosted GitHub Actions runner of this repository on the owner's Mac (D-44, D-47).
# It lives in github-runner/ at the repository root, which git and the tools ignore.
# It runs only in the foreground while the owner runs it: never as a service.
#
# Usage: sh scripts/runner.sh <setup|start|remove>
#   setup   download the runner, check its SHA-256 and register it with GitHub (once)
#   start   run it in the foreground until Ctrl+C
#   remove  unregister it from GitHub and delete github-runner/
#
# GitHub tokens come from gh, as the owner's personal account, whichever gh account is active.
set -eu

ROOT=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
DIR="$ROOT/github-runner"

REPO=Nazar-Brunarskyi/neo-gallery
ACCOUNT=Nazar-Brunarskyi
NAME=neo-mac
# A workflow reaches the runner only by one of these labels: the macOS release asks for
# neo-macos-release (D-44), the four AWS workflows for neo-deploy (D-55, D-57, P-24), Validate
# for neo-validate (D-57, P-25) and the Android release for neo-android-release (D-61, P-30).
LABELS=neo-macos-release,neo-deploy,neo-validate,neo-android-release
VERSION=2.338.2
ARCHIVE="actions-runner-osx-arm64-$VERSION.tar.gz"
SHA256=25a065af409ffa317ab4d5a3b614dd15fc9c40f2172bc1b35a1b1258e919a388

usage() {
    echo "usage: sh scripts/runner.sh <setup|start|remove>" >&2
    exit 2
}

die() {
    echo "runner.sh: $1" >&2
    exit 1
}

# config.sh writes .runner when the registration succeeds.
configured() {
    [ -f "$DIR/.runner" ]
}

# Prints a token for the given endpoint: registration-token or remove-token.
github_token() { # endpoint
    command -v gh >/dev/null 2>&1 || die "gh is missing. Install it with: just deps-install runner"
    auth=$(gh auth token --user "$ACCOUNT" 2>/dev/null) ||
        die "gh is not signed in as $ACCOUNT. Sign in with: gh auth login"
    GH_TOKEN=$auth gh api --method POST "repos/$REPO/actions/runners/$1" --jq .token
}

setup() {
    if configured; then
        echo "The runner is already set up in github-runner/. Start it with: just runner-start"
        return 0
    fi
    [ "$(uname -s)" = Darwin ] && [ "$(uname -m)" = arm64 ] ||
        die "the runner is set up only on a Mac with Apple silicon (macOS, arm64)"

    mkdir -p "$DIR"
    cd "$DIR"
    echo "Downloading the runner $VERSION"
    curl -fsSL -o "$ARCHIVE" "https://github.com/actions/runner/releases/download/v$VERSION/$ARCHIVE"
    if ! printf '%s  %s\n' "$SHA256" "$ARCHIVE" | shasum -a 256 -c - >/dev/null; then
        rm -f "$ARCHIVE"
        die "the SHA-256 of $ARCHIVE does not match; nothing was unpacked"
    fi
    tar xzf "$ARCHIVE"
    rm -f "$ARCHIVE"

    token=$(github_token registration-token)
    ./config.sh --unattended --replace \
        --url "https://github.com/$REPO" --token "$token" \
        --name "$NAME" --no-default-labels --labels "$LABELS"
    echo "The runner $NAME is registered and offline. Start it with: just runner-start"
}

start() {
    configured || die "the runner is not set up. Set it up with: just runner-setup"
    cd "$DIR"
    # just loads .env, which names the admin's AWS profile, the region and the stage. A job takes
    # those from its GitHub environment, and the deploy scripts refuse while a profile is set.
    # Keys a shell may have exported go too: the deploy step sets the deployer's own.
    unset AWS_PROFILE AWS_DEFAULT_PROFILE AWS_REGION AWS_DEFAULT_REGION NEO_STAGE \
        AWS_ACCESS_KEY_ID AWS_SECRET_ACCESS_KEY AWS_SESSION_TOKEN
    echo "Starting the runner $NAME. Press Ctrl+C to stop it."
    exec ./run.sh
}

remove() {
    if ! configured; then
        if [ -d "$DIR" ]; then
            rm -rf "$DIR"
            echo "The runner was not registered; github-runner/ is deleted."
        else
            echo "There is no runner to remove."
        fi
        return 0
    fi
    token=$(github_token remove-token)
    (cd "$DIR" && ./config.sh remove --token "$token")
    rm -rf "$DIR"
    echo "The runner $NAME is removed from GitHub, and github-runner/ is deleted."
}

[ $# -eq 1 ] || usage
case "$1" in
    setup) setup ;;
    start) start ;;
    remove) remove ;;
    *) usage ;;
esac
