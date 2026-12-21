#!/bin/sh
# Tests for the recipe `just web deploy` (apps/web/justfile). Run from the repository root.
#
# The recipe never builds: the site is built before, in a step without the keys. It refuses when the
# deployer's keys or an https:// server address are missing, and when the built site is missing. A
# build would print Vite's or pnpm's output, so the cases check that neither appears. Nothing here
# reaches AWS: cases 1 to 4 stop at the recipe's first dependency; case 5 runs a copy of the recipe
# and the scripts in a temporary folder, with a fake pnpm and cdk, so the real apps/web/dist is not
# touched.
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

# 5: keys and an address, but no built site. The copy has no apps/web/dist; the fakes log any call.
tmp=$(new_root)
mkdir -p "$tmp/apps/web" "$tmp/infrastructure/aws/app" "$tmp/fake/bin"
printf "mod web 'apps/web'\n" >"$tmp/justfile"
cp apps/web/justfile "$tmp/apps/web/justfile"
cp -R infrastructure/aws/scripts "$tmp/infrastructure/aws/scripts"
echo '{}' >"$tmp/infrastructure/aws/app/cdk.json"
for tool in pnpm cdk vite; do
    printf '#!/bin/sh\necho "$0 $*" >>"%s/fake/calls.log"\n' "$tmp" >"$tmp/fake/bin/$tool"
    chmod +x "$tmp/fake/bin/$tool"
done
no_site() {
    (cd "$tmp" && env PATH="$tmp/fake/bin:$PATH" AWS_PROFILE= AWS_REGION=eu-central-1 AWS_ACCESS_KEY_ID=AKIAEXAMPLE AWS_SECRET_ACCESS_KEY=secret \
        NEO_SERVER_URL=https://x NEO_DEPS_CHECKED=1 just web deploy)
}
expect_fail "5 keys, an address and no built site" "apps/web/dist/index.html" no_site
assert "5b no build and no cdk call" [ ! -e "$tmp/fake/calls.log" ]

finish
