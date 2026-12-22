#!/bin/sh
# Checks or installs the tools listed in the `dependencies` file at the repo root.
#
# Usage: sh scripts/deps.sh <check|install> [group]
#   group: base (default), web, android, infra, agents, runner, or all
#
# Works without just, because just itself is one of the listed tools.
set -eu

ROOT=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
FILE="$ROOT/dependencies"

action=${1:-check}
group=${2:-base}

case "$action" in
    check | install) ;;
    *)
        echo "usage: sh scripts/deps.sh <check|install> [group]" >&2
        exit 2
        ;;
esac

case "$(uname -s)" in
    Darwin) system=macos ;;
    MINGW* | MSYS* | CYGWIN*) system=windows ;;
    *)
        echo "deps.sh: unsupported system '$(uname -s)'. Supported: macOS, Windows (Git Bash)." >&2
        exit 2
        ;;
esac

install_package() {
    installer=${1%%:*}
    package=${1#*:}
    case "$installer" in
        brew) brew install "$package" ;;
        winget) winget install --exact --id "$package" --accept-source-agreements --accept-package-agreements ;;
        cargo) cargo install "$package" ;;
        npm) npm install --global "$package" ;;
        uv) uv tool install "$package" ;;
        *)
            echo "deps.sh: unknown installer '$installer' in $FILE" >&2
            return 1
            ;;
    esac
}

# A tool is installed when its command is on PATH. java is installed when the Android build finds a
# JDK 21: apps/android/scripts/env.sh looks for it, so the check and the build never disagree. It
# may be outside PATH (Android Studio's own), and macOS ships a /usr/bin/java that only says no JDK
# is installed.
installed() { # command
    case "$1" in
        java)
            NEO_ENV_JDK_ONLY=1 sh -c '. "$1"' sh "$ROOT/apps/android/scripts/env.sh" >/dev/null 2>&1
            ;;
        *) command -v "$1" >/dev/null 2>&1 ;;
    esac
}

matched=0
missing=0

while read -r row_group command macos windows; do
    case "$row_group" in '' | '#'*) continue ;; esac
    if [ "$group" != all ] && [ "$row_group" != "$group" ]; then
        continue
    fi
    matched=1

    if [ "$system" = macos ]; then package=$macos; else package=$windows; fi

    if installed "$command"; then
        printf 'ok        %-13s\n' "$command"
    elif [ "$action" = install ]; then
        printf 'install   %-13s %s\n' "$command" "$package"
        # </dev/null keeps the installer from swallowing the rest of the list.
        install_package "$package" </dev/null
    else
        printf 'MISSING   %-13s %s\n' "$command" "$package"
        missing=1
    fi
done <"$FILE"

if [ "$matched" = 0 ]; then
    echo "deps.sh: no tools listed for group '$group' in $FILE" >&2
    exit 2
fi

if [ "$missing" = 1 ]; then
    echo "Some tools are missing. Install them with: sh scripts/deps.sh install $group" >&2
    exit 1
fi
