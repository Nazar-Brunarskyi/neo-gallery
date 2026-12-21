#!/bin/sh
# Prints the moment that stamps one build or release, as four lines in the form $GITHUB_ENV takes.
#
# Usage: sh scripts/build-moment.sh
#   NEO_NOW   seconds since the epoch; when set, it is the instant. Otherwise the clock is read once.
#
#   NEO_BUILD_MOMENT   DD.MM.YYYY HH:MM        Kyiv time
#   NEO_RELEASE_STAMP  DD.MM.YYYY-HH.MM        Kyiv time, for tags
#   NEO_VERSION_CODE   YYDDDHHMM               UTC: year, day of the year, hour, minute
#   NEO_VERSION        YYYY.<month*100+day>.<hour*100+minute>   UTC, the last two parts without leading zeros
#
# The numbers are in UTC because Kyiv's clock repeats an hour each autumn, and a number must only grow.
# Works with BSD date (macOS) and GNU date.
set -eu

now=${NEO_NOW:-$(date +%s)}
case "$now" in
    '' | *[!0-9]*)
        echo "build-moment.sh: NEO_NOW must be a number of seconds, got '$now'." >&2
        exit 2
        ;;
esac

# Prints the instant formatted by date: BSD takes -r <seconds>, GNU takes -d @<seconds>. One probe
# decides which, with -d so that GNU date never reads a file named like the seconds.
if date -d @0 +%s >/dev/null 2>&1; then
    gnu=yes
else
    gnu=no
fi
format() { # zone format
    if [ "$gnu" = yes ]; then
        TZ=$1 date -d "@$now" "$2"
    else
        TZ=$1 date -r "$now" "$2"
    fi
}

moment=$(format Europe/Kyiv '+%d.%m.%Y %H:%M')
stamp=$(format Europe/Kyiv '+%d.%m.%Y-%H.%M')
code=$(format UTC '+%y%j%H%M')
parts=$(format UTC '+%Y %m %d %H %M')

# Strip leading zeros before the arithmetic: 08 and 09 are not octal numbers to it.
# shellcheck disable=SC2086
set -- $parts
year=$1
month=$(printf '%s' "$2" | sed 's/^0*//')
day=$(printf '%s' "$3" | sed 's/^0*//')
hour=$(printf '%s' "$4" | sed 's/^0*//')
minute=$(printf '%s' "$5" | sed 's/^0*//')
month=${month:-0}
day=${day:-0}
hour=${hour:-0}
minute=${minute:-0}

printf 'NEO_BUILD_MOMENT=%s\n' "$moment"
printf 'NEO_RELEASE_STAMP=%s\n' "$stamp"
printf 'NEO_VERSION_CODE=%s\n' "$code"
printf 'NEO_VERSION=%s.%s.%s\n' "$year" "$((month * 100 + day))" "$((hour * 100 + minute))"
