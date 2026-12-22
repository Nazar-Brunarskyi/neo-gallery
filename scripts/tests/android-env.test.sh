#!/bin/sh
# Tests for apps/android/scripts/env.sh, which the Android recipes and `just core bindings` source.
# Run from the repository root.
#
# Each case sources env.sh in a clean shell, in a home folder with a space, against a fake SDK
# and with fake `java` and `uname` first on PATH, so the result does not depend on this machine.
#
# Usage: sh scripts/tests/android-env.test.sh
set -eu

. scripts/tests/lib.sh

ENV_SH="$(pwd)/apps/android/scripts/env.sh"
home=$(new_root)
bin="$home/bin"
mkdir -p "$bin"

# A fake SDK with the platform and an NDK, as Android Studio installs them.
sdk="$home/sdk"
mkdir -p "$sdk/platforms/android-37.2" "$sdk/ndk/30.0.16248370"

# Writes a fake java that reports the given version, as a JDK does, on stderr.
fake_java() { # version
    printf '#!/bin/sh\nprintf '"'"'openjdk version "%s" 2026-01-20\\n'"'"' >&2\n' "$1" >"$bin/java"
    chmod +x "$bin/java"
}

# A fake uname that names a system other than macOS, so the macOS JDK search is skipped.
printf '#!/bin/sh\necho Linux\n' >"$bin/uname"
chmod +x "$bin/uname"

# Sources env.sh with the given variables, then prints the two it sets; an empty JAVA_HOME leaves
# no second line, since the output is read without its trailing newlines.
sourced() { # [VAR=value]...
    env -i PATH="$bin:$PATH" HOME="$home" "$@" \
        sh -c '. "$1" && printf "%s\n%s\n" "$ANDROID_HOME" "${JAVA_HOME:-}"' sh "$ENV_SH"
}

nl='
'
fake_java 21.0.10

# 1: values that are set already are kept, a path with a space included.
expect_out "1 set values are kept" "$sdk${nl}$home/a jdk" \
    sourced ANDROID_HOME="$sdk" JAVA_HOME="$home/a jdk"

# 2: an unset ANDROID_HOME is the folder Android Studio puts the SDK in (here, not macOS).
mkdir -p "$home/Android"
cp -R "$sdk" "$home/Android/Sdk"
expect_out "2 the default SDK folder" "$home/Android/Sdk" \
    sourced

# 3: no SDK in the folder: the message says where it looked.
expect_fail "3 no SDK" "No Android SDK in '$home/nowhere'" \
    sourced ANDROID_HOME="$home/nowhere"

# 4: an SDK without the platform the app compiles against: the message names it and how to install it.
mkdir -p "$home/sdk-no-platform/ndk/30.0.16248370"
expect_fail "4 no platform 37.2" 'Install "Android SDK Platform 37.2"' \
    sourced ANDROID_HOME="$home/sdk-no-platform"

# 5: an SDK without an NDK: the message names it and how to install it.
mkdir -p "$home/sdk-no-ndk/platforms/android-37.2" "$home/sdk-no-ndk/ndk"
expect_fail "5 no NDK" 'Install "NDK (Side by side)"' \
    sourced ANDROID_HOME="$home/sdk-no-ndk"

# 6: an NDK named by ANDROID_NDK_HOME is enough, as it is for cargo-ndk.
mkdir -p "$home/an ndk"
expect_out "6 ANDROID_NDK_HOME" "$home/sdk-no-ndk" \
    sourced ANDROID_HOME="$home/sdk-no-ndk" ANDROID_NDK_HOME="$home/an ndk"

# 7: JAVA_HOME unset and a java 21 on PATH: accepted, JAVA_HOME stays unset.
expect_out "7 a java 21 on PATH" "$sdk" \
    sourced ANDROID_HOME="$sdk"

# 8: JAVA_HOME unset and another java on PATH: refused, naming the install command.
fake_java 17.0.12
expect_fail "8 a java that is not 21" "Install it with: just deps-install android" \
    sourced ANDROID_HOME="$sdk"

# 9: NEO_ENV_JDK_ONLY (what deps.sh uses) looks for the JDK alone, so a missing SDK does not matter.
expect_fail "9 JDK only, a java that is not 21" "No JDK 21 found" \
    sourced ANDROID_HOME="$home/nowhere" NEO_ENV_JDK_ONLY=1
fake_java 21.0.10
expect_out "9 JDK only, a java 21 and no SDK" "$home/nowhere" \
    sourced ANDROID_HOME="$home/nowhere" NEO_ENV_JDK_ONLY=1

finish
