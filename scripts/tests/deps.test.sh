#!/bin/sh
# Tests for scripts/deps.sh. Run from the repository root.
#
# The script runs from a copy in a folder with a space, next to a `dependencies` file of one row and
# a copy of apps/android/scripts/env.sh, which decides whether java is installed. A fake `java` and
# a fake `uname` come first on PATH; `uname` names Windows (Git Bash), so env.sh skips the macOS JDK
# search and the result does not depend on this machine. Nothing is installed.
#
# Usage: sh scripts/tests/deps.test.sh
set -eu

. scripts/tests/lib.sh

ROOT=$(pwd)
tmp=$(new_root)
mkdir -p "$tmp/scripts" "$tmp/apps/android/scripts" "$tmp/bin"
cp "$ROOT/scripts/deps.sh" "$tmp/scripts/deps.sh"
cp "$ROOT/apps/android/scripts/env.sh" "$tmp/apps/android/scripts/env.sh"
printf 'android    java    brew:temurin@21    winget:EclipseAdoptium.Temurin.21.JDK\n' >"$tmp/dependencies"
printf '#!/bin/sh\necho MINGW64_NT-10.0\n' >"$tmp/bin/uname"
chmod +x "$tmp/bin/uname"
unset JAVA_HOME

# Writes a fake java that exits with the given code, as the macOS stub /usr/bin/java does
# when no JDK is installed.
failing_java() { # exit-code
    printf '#!/bin/sh\nexit %s\n' "$1" >"$tmp/bin/java"
    chmod +x "$tmp/bin/java"
}

# Writes a fake java that reports the given version, as a JDK does, on stderr.
fake_java() { # version
    printf '#!/bin/sh\nprintf '"'"'openjdk version "%s" 2026-01-20\\n'"'"' >&2\n' "$1" >"$tmp/bin/java"
    chmod +x "$tmp/bin/java"
}

check() { # [VAR=value]...
    env PATH="$tmp/bin:$PATH" "$@" sh "$tmp/scripts/deps.sh" check android
}

# Expects the java row of the last output to start with the given word.
java_row() { # label word
    if grep -q "^$2 *java" "$TEST_TMP/out"; then
        pass
    else
        fail_case "$1" "got: $(tr '\n' '|' <"$TEST_TMP/out")"
    fi
}

# 1: a java that cannot run (the macOS stub without a JDK) is missing, not installed.
failing_java 1
expect_fail "1 a java that cannot run is missing" "Some tools are missing" check
java_row "1 the java row reads MISSING" MISSING

# 2: a java that runs but is not 21 is missing, as it is for the Android build.
fake_java 17.0.12
expect_fail "2 a java that is not 21 is missing" "Some tools are missing" check
java_row "2 the java row reads MISSING" MISSING

# 3: a java 21 on PATH is installed.
fake_java 21.0.10
expect_ok "3 a java 21 is installed" check
java_row "3 the java row reads ok" ok

# 4: a JAVA_HOME that is set is taken as the JDK, as env.sh takes it, whatever java is on PATH.
failing_java 1
expect_ok "4 a set JAVA_HOME is installed" check JAVA_HOME="$tmp/a jdk"
java_row "4 the java row reads ok" ok

finish
