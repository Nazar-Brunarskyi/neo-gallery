#!/bin/sh
# Tests for the recipe `just web deploy` (apps/web/justfile). Run from the repository root.
#
# The recipe must refuse before it builds: no deployer's keys, or no https:// server address, stops
# it at its first dependency. A build would print Vite's or pnpm's output, so the cases check that
# neither appears. Nothing here reaches AWS: every case stops before the deploy script's CDK step.
#
# Usage: sh scripts/tests/web-deploy.test.sh
set -eu

. scripts/tests/lib.sh

# Runs the recipe with exactly the variables given. The others are set empty, not removed, so that a
# .env on the developer's machine (just loads it) cannot fill them.
deploy() { # VAR=value...
    env AWS_PROFILE= AWS_ACCESS_KEY_ID= AWS_SECRET_ACCESS_KEY= NEO_SERVER_URL= "$@" just web deploy
}

assert() { # label command...
    label=$1
    shift
    if "$@"; then
        pass
    else
        fail_case "$label"
    fi
}

did_not_build() { # reads the last run's output
    ! grep -qiE 'vite|pnpm|building' "$TEST_TMP/out" "$TEST_TMP/err"
}

expect_fail "1 no keys" "GitHub Actions" deploy
assert "1b it stopped before the build" did_not_build

expect_fail "2 a profile and keys" "GitHub Actions" \
    deploy AWS_PROFILE=admin AWS_ACCESS_KEY_ID=AKIAEXAMPLE AWS_SECRET_ACCESS_KEY=secret NEO_SERVER_URL=https://example.invalid/
assert "2b it stopped before the build" did_not_build

expect_fail "3 keys, no server address" "NEO_SERVER_URL" \
    deploy AWS_ACCESS_KEY_ID=AKIAEXAMPLE AWS_SECRET_ACCESS_KEY=secret
assert "3b it stopped before the build" did_not_build

expect_fail "4 keys, an http:// server address" "NEO_SERVER_URL" \
    deploy AWS_ACCESS_KEY_ID=AKIAEXAMPLE AWS_SECRET_ACCESS_KEY=secret NEO_SERVER_URL=http://example.invalid/
assert "4b it stopped before the build" did_not_build

finish
