#!/bin/sh
# Tests for apps/android/scripts/env.sh, which the Android recipes source. Run from the repository root.
#
# Usage: sh scripts/tests/android-env.test.sh
set -eu

. scripts/tests/lib.sh

ENV_SH="$(pwd)/apps/android/scripts/env.sh"
home=$(new_root)

# Sources env.sh in a clean shell with the given variables, then prints the two it sets.
sourced() { # [VAR=value]...
    env -i PATH="$PATH" HOME="$home" "$@" sh -c '. "$1" && printf "%s\n%s\n" "$ANDROID_HOME" "$JAVA_HOME"' sh "$ENV_SH"
}

nl='
'

# 1: values that are set already are kept, a path with a space included.
expect_out "1 set values are kept" "$home/sdk${nl}$home/a jdk" \
    sourced ANDROID_HOME="$home/sdk" JAVA_HOME="$home/a jdk"

# 2: on macOS an unset ANDROID_HOME is the folder Android Studio puts the SDK in.
if [ "$(uname -s)" = Darwin ]; then
    expect_out "2 the SDK folder of macOS" "$home/Library/Android/sdk${nl}$home/a jdk" \
        sourced JAVA_HOME="$home/a jdk"
fi

finish
