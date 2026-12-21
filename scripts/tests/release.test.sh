#!/bin/sh
# Tests for scripts/release.sh, and for the version check of apps/desktop/scripts/build.sh. Run from
# the repository root.
#
# release.sh refuses unless every condition holds, and only then calls gh. A fake gh on PATH records
# its arguments, so the cases can tell "refused" from "published". build.sh runs against a fake pnpm,
# so nothing is built. Nothing here reaches GitHub.
#
# Usage: sh scripts/tests/release.test.sh
set -eu

. scripts/tests/lib.sh

ROOT=$(pwd)
tmp=$(new_root)
mkdir -p "$tmp/bin"
for tool in gh pnpm; do
    printf '#!/bin/sh\nfor a in "$@"; do printf "[%%s]" "$a"; done >>"%s/%s.log"\necho >>"%s/%s.log"\n' \
        "$tmp" "$tool" "$tmp" "$tool" >"$tmp/bin/$tool"
    chmod +x "$tmp/bin/$tool"
done
printf 'dmg\n' >"$tmp/the file.dmg"

# Runs release.sh with exactly the variables of a good run, then the given ones on top; a variable
# given as NAME= is empty, which the script treats as missing.
release() { # [VAR=value]... -- app [args...]
    vars=""
    while [ "$1" != "--" ]; do
        vars="$vars $1"
        shift
    done
    shift
    # shellcheck disable=SC2086
    env -i PATH="$tmp/bin:$PATH" GITHUB_ACTIONS=true GH_TOKEN=token GITHUB_SHA=abc123 \
        NEO_RELEASE_STAMP=21.12.2026-14.30 NEO_BUILD_MOMENT="21.12.2026 14:30" NEO_SERVER_URL=https://x.invalid/ \
        $vars sh "$ROOT/scripts/release.sh" "$@"
}

no_gh_call() { [ ! -e "$tmp/gh.log" ]; }
reset() { rm -f "$tmp/gh.log" "$tmp/pnpm.log"; }

refuse() { # label text VAR=value... -- app file
    label=$1
    text=$2
    shift 2
    reset
    expect_fail "$label" "$text" release "$@"
    if no_gh_call; then pass; else fail_case "$label: gh was called"; fi
}

file="$tmp/the file.dmg"
refuse "1 not on GitHub Actions" "GITHUB_ACTIONS" GITHUB_ACTIONS= -- desktop-macos "$file"
refuse "2 no token" "GH_TOKEN" GH_TOKEN= -- desktop-macos "$file"
refuse "3 no commit" "GITHUB_SHA" GITHUB_SHA= -- desktop-macos "$file"
refuse "4 no stamp" "NEO_RELEASE_STAMP" NEO_RELEASE_STAMP= -- desktop-macos "$file"
refuse "5 no moment" "NEO_BUILD_MOMENT" NEO_BUILD_MOMENT= -- desktop-macos "$file"
refuse "6 no server address" "NEO_SERVER_URL" NEO_SERVER_URL= -- desktop-macos "$file"
refuse "7 an http:// server address" "NEO_SERVER_URL" NEO_SERVER_URL=http://x -- desktop-macos "$file"
refuse "8 the file is missing" "does-not-exist.dmg" -- desktop-macos "$tmp/does-not-exist.dmg"
refuse "9 an unknown app" "windows" -- windows "$file"
refuse "10 no app" "Usage" --
refuse "11 no file" "Usage" -- desktop-macos

# --check checks everything but the file, and never calls gh.
reset
expect_ok "12 --check passes without a file" release -- desktop-macos --check
if no_gh_call; then pass; else fail_case "12b --check called gh"; fi
refuse "13 --check still refuses" "GH_TOKEN" GH_TOKEN= -- desktop-macos --check

# A good run calls gh once, with the tag, the target, the title, a note naming the commit and the file.
reset
expect_ok "14 desktop-macos publishes" release -- desktop-macos "$file"
want="[release][create][desktop-macos-21.12.2026-14.30][--target][abc123][--title][Desktop macOS 21.12.2026 14:30][--notes][Built from commit abc123.][$file]"
if [ "$(cat "$tmp/gh.log")" = "$want" ]; then
    pass
else
    fail_case "14b the gh call" "wanted $want, got $(cat "$tmp/gh.log")"
fi

reset
expect_ok "15 android publishes" release -- android "$file"
want="[release][create][android-21.12.2026-14.30][--target][abc123][--title][Android 21.12.2026 14:30][--notes][Built from commit abc123.][$file]"
if [ "$(cat "$tmp/gh.log")" = "$want" ]; then
    pass
else
    fail_case "15b the gh call" "wanted $want, got $(cat "$tmp/gh.log")"
fi

# build.sh puts NEO_VERSION into a JSON string, so it must be three numbers separated by dots.
build() { # VAR=value...
    (cd apps/desktop && env -i PATH="$tmp/bin:$PATH" "$@" sh scripts/build.sh)
}
for bad in '1.2' '1.2.3.4' '2026.1221.x' '1"}' '2026.1221.' ' 2026.1221.1230'; do
    reset
    expect_fail "16 NEO_VERSION '$bad' is refused" "NEO_VERSION" build NEO_VERSION="$bad"
    if [ ! -e "$tmp/pnpm.log" ]; then pass; else fail_case "16b pnpm ran for '$bad'"; fi
done

reset
expect_ok "17 a good NEO_VERSION builds with it" build NEO_VERSION=2026.1221.1230
if grep -qF '[--config][{"version":"2026.1221.1230"}]' "$tmp/pnpm.log"; then
    pass
else
    fail_case "17b the version reaches tauri" "$(cat "$tmp/pnpm.log")"
fi

reset
expect_ok "18 no NEO_VERSION builds without --config" build
if grep -qF -- '--config' "$tmp/pnpm.log"; then fail_case "18b --config without a version"; else pass; fi

# publish.sh copies the .dmg Tauri wrote to NeO-Gallery-<stamp>-macos-arm64.dmg and publishes the
# copy. It runs in a copy of the tree, with a fake bundle folder, so the real target/ is not touched.
pub="$tmp/pub"
mkdir -p "$pub/apps/desktop/scripts" "$pub/scripts" "$pub/target/aarch64-apple-darwin/release/bundle/dmg"
cp apps/desktop/scripts/publish.sh "$pub/apps/desktop/scripts/publish.sh"
cp scripts/release.sh "$pub/scripts/release.sh"
dmgdir="$pub/target/aarch64-apple-darwin/release/bundle/dmg"
publish() { # VAR=value...
    (cd "$pub/apps/desktop" && env -i PATH="$tmp/bin:$PATH" GITHUB_ACTIONS=true GH_TOKEN=token GITHUB_SHA=abc123 \
        NEO_RELEASE_STAMP=21.12.2026-14.30 NEO_BUILD_MOMENT="21.12.2026 14:30" NEO_SERVER_URL=https://x.invalid/ \
        "$@" sh scripts/publish.sh)
}

reset
expect_fail "19 publish without the built .dmg" "does not exist" publish NEO_VERSION=2026.1221.1430
if no_gh_call; then pass; else fail_case "19b gh was called without a .dmg"; fi

printf 'dmg\n' >"$dmgdir/NeO Gallery_2026.1221.1430_aarch64.dmg"
reset
expect_ok "20 publish copies and publishes the .dmg" publish NEO_VERSION=2026.1221.1430
asset="../../target/aarch64-apple-darwin/release/bundle/dmg/NeO-Gallery-21.12.2026-14.30-macos-arm64.dmg"
if [ -f "$dmgdir/NeO-Gallery-21.12.2026-14.30-macos-arm64.dmg" ]; then pass; else fail_case "20b the copy is missing"; fi
if [ "$(cat "$tmp/gh.log")" = "[release][create][desktop-macos-21.12.2026-14.30][--target][abc123][--title][Desktop macOS 21.12.2026 14:30][--notes][Built from commit abc123.][$asset]" ]; then
    pass
else
    fail_case "20c the gh call" "$(cat "$tmp/gh.log")"
fi

finish
