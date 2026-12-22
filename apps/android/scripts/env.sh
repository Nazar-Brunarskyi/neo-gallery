# Sourced by the recipes of apps/android before Gradle runs: `. scripts/env.sh && ./gradlew ...`
#
# Sets what Gradle needs when it is not set already:
#   ANDROID_HOME  the Android SDK, in the folder where Android Studio puts it on this system
#   JAVA_HOME     a JDK 21: on macOS the installed one (Temurin), or else the JDK bundled with
#                 Android Studio if it is version 21
# Stops with a message when no JDK is found. POSIX sh; it is sourced, so it returns, never exits.

if [ -z "${ANDROID_HOME:-}" ]; then
    case "$(uname -s)" in
        Darwin) ANDROID_HOME="$HOME/Library/Android/sdk" ;;
        MINGW* | MSYS* | CYGWIN*) ANDROID_HOME="${LOCALAPPDATA:-}/Android/Sdk" ;;
        *) ANDROID_HOME="$HOME/Android/Sdk" ;;
    esac
fi
export ANDROID_HOME

if [ -z "${JAVA_HOME:-}" ] && [ "$(uname -s)" = Darwin ]; then
    if neo_jdk=$(/usr/libexec/java_home -v 21 2>/dev/null); then
        JAVA_HOME=$neo_jdk
    else
        neo_jdk="/Applications/Android Studio.app/Contents/jbr/Contents/Home"
        if "$neo_jdk/bin/java" -version 2>&1 | grep -q 'version "21\.'; then
            JAVA_HOME=$neo_jdk
        fi
    fi
    unset neo_jdk
fi

if [ -n "${JAVA_HOME:-}" ]; then
    export JAVA_HOME
elif ! java -version >/dev/null 2>&1; then
    echo "No JDK 21 found. Install it with: just deps-install android" >&2
    return 1
fi
