# Sourced before anything builds for Android, by the recipes of apps/android and by
# `just core bindings`: `. scripts/env.sh && ./gradlew ...`
#
# Sets what the build needs when it is not set already:
#   ANDROID_HOME  the Android SDK, in the folder where Android Studio puts it on this system
#   JAVA_HOME     left unset when the `java` on PATH is a JDK 21; on macOS otherwise the installed
#                 JDK 21 (Temurin), or else the JDK 21 bundled with Android Studio
# Stops with a message naming what is missing: a JDK 21, the SDK, its platform android-37.2 (the
# compileSdk of app/build.gradle.kts), or the NDK. POSIX sh; it is sourced, so it returns, never exits.
#
# With NEO_ENV_JDK_ONLY set it looks for the JDK 21 alone and returns before the SDK: that is how
# `sh scripts/deps.sh check android` decides whether java is installed, so the two never disagree.

# Prints nothing and succeeds when the given java is version 21.
neo_is_jdk_21() { # java-command
    "$1" -version 2>&1 | grep -q 'version "21[."]'
}

if [ -z "${JAVA_HOME:-}" ] && ! neo_is_jdk_21 java && [ "$(uname -s)" = Darwin ]; then
    # Fixed install locations of macOS and Android Studio, the same on every Mac.
    if neo_jdk=$("/usr/libexec/java_home" -v 21 2>/dev/null); then
        JAVA_HOME=$neo_jdk
    elif neo_is_jdk_21 "/Applications/Android Studio.app/Contents/jbr/Contents/Home/bin/java"; then
        JAVA_HOME="/Applications/Android Studio.app/Contents/jbr/Contents/Home"
    fi
    unset neo_jdk
fi

if [ -n "${JAVA_HOME:-}" ]; then
    export JAVA_HOME
elif ! neo_is_jdk_21 java; then
    echo "No JDK 21 found: the java on PATH is not version 21 and JAVA_HOME is not set. Install it with: just deps-install android" >&2
    unset -f neo_is_jdk_21
    return 1
fi
unset -f neo_is_jdk_21

if [ -n "${NEO_ENV_JDK_ONLY:-}" ]; then
    return 0
fi

if [ -z "${ANDROID_HOME:-}" ]; then
    case "$(uname -s)" in
        Darwin) ANDROID_HOME="$HOME/Library/Android/sdk" ;;
        MINGW* | MSYS* | CYGWIN*) ANDROID_HOME="${LOCALAPPDATA:-}/Android/Sdk" ;;
        *) ANDROID_HOME="$HOME/Android/Sdk" ;;
    esac
fi
export ANDROID_HOME

# What Android Studio installs is named the way its SDK Manager shows it.
neo_sdk_manager="in Android Studio: Settings, Languages & Frameworks, Android SDK"
if [ ! -d "$ANDROID_HOME" ]; then
    echo "No Android SDK in '$ANDROID_HOME'. Install Android Studio, which installs the SDK there, or set ANDROID_HOME." >&2
    unset neo_sdk_manager
    return 1
fi
if [ ! -d "$ANDROID_HOME/platforms/android-37.2" ]; then
    echo "The Android SDK in '$ANDROID_HOME' has no platform android-37.2. Install \"Android SDK Platform 37.2\" $neo_sdk_manager, SDK Platforms." >&2
    unset neo_sdk_manager
    return 1
fi
# cargo-ndk takes ANDROID_NDK_HOME when it is set, and otherwise the newest NDK in the SDK.
if [ -n "${ANDROID_NDK_HOME:-}" ]; then
    neo_ndk_ok=$([ -d "$ANDROID_NDK_HOME" ] && echo yes || echo no)
else
    neo_ndk_ok=no
    for neo_ndk in "$ANDROID_HOME/ndk"/*/; do
        [ -d "$neo_ndk" ] && neo_ndk_ok=yes
    done
    unset neo_ndk
fi
if [ "$neo_ndk_ok" = no ]; then
    echo "No Android NDK in '${ANDROID_NDK_HOME:-$ANDROID_HOME/ndk}'. Install \"NDK (Side by side)\" $neo_sdk_manager, SDK Tools." >&2
    unset neo_sdk_manager neo_ndk_ok
    return 1
fi
unset neo_sdk_manager neo_ndk_ok
