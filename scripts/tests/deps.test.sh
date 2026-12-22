#!/bin/sh
# Tests for scripts/deps.sh. Run from the repository root.
#
# The script runs from a copy in a folder with a space, next to a `dependencies` file of one row,
# with a fake tool first on PATH. Nothing is installed.
#
# Usage: sh scripts/tests/deps.test.sh
set -eu

. scripts/tests/lib.sh

ROOT=$(pwd)
tmp=$(new_root)
mkdir -p "$tmp/scripts" "$tmp/bin"
cp "$ROOT/scripts/deps.sh" "$tmp/scripts/deps.sh"
printf 'android    java    brew:temurin@21    winget:EclipseAdoptium.Temurin.21.JDK\n' >"$tmp/dependencies"

# Writes a fake java that exits with the given code, as the macOS stub /usr/bin/java does
# when no JDK is installed.
fake_java() { # exit-code
    printf '#!/bin/sh\nexit %s\n' "$1" >"$tmp/bin/java"
    chmod +x "$tmp/bin/java"
}

check() {
    PATH="$tmp/bin:$PATH" sh "$tmp/scripts/deps.sh" check android
}

# 1: a java that cannot run (the macOS stub without a JDK) is missing, not installed.
fake_java 1
expect_fail "1 a java that cannot run is missing" "Some tools are missing" check
if grep -q '^MISSING   java' "$TEST_TMP/out"; then
    pass
else
    fail_case "1 the java row reads MISSING" "got: $(tr '\n' '|' <"$TEST_TMP/out")"
fi

# 2: a java that runs is installed.
fake_java 0
expect_ok "2 a java that runs is installed" check
if grep -q '^ok        java' "$TEST_TMP/out"; then
    pass
else
    fail_case "2 the java row reads ok" "got: $(tr '\n' '|' <"$TEST_TMP/out")"
fi

finish
