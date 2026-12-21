#!/bin/sh
# Tests for scripts/build-moment.sh. Run from the repository root.
#
# Every case fixes the instant with NEO_NOW, so none depends on the clock or the machine's time zone.
#
# Usage: sh scripts/tests/build-moment.test.sh
set -eu

. scripts/tests/lib.sh

# Prints what the script prints for one instant.
expected() { # moment stamp code version
    printf 'NEO_BUILD_MOMENT=%s\nNEO_RELEASE_STAMP=%s\nNEO_VERSION_CODE=%s\nNEO_VERSION=%s' "$1" "$2" "$3" "$4"
}

run_at() { # seconds
    NEO_NOW=$1 sh scripts/build-moment.sh
}

expect_out "1 an ordinary afternoon" \
    "$(expected '21.12.2026 14:30' '21.12.2026-14.30' 263551230 2026.1221.1230)" run_at 1797856200
expect_out "2 the autumn hour, first pass" \
    "$(expected '25.10.2026 03:30' '25.10.2026-03.30' 262980030 2026.1025.30)" run_at 1792888200
expect_out "3 the autumn hour, second pass: the same Kyiv moment, a bigger number" \
    "$(expected '25.10.2026 03:30' '25.10.2026-03.30' 262980130 2026.1025.130)" run_at 1792891800
expect_out "4 Kyiv is a day ahead of UTC" \
    "$(expected '05.01.2027 00:05' '05.01.2027-00.05' 270042205 2027.104.2205)" run_at 1799100300

# 5: the clock is used when NEO_NOW is not set, and the output has four lines.
lines=$(sh scripts/build-moment.sh | wc -l | tr -d ' ')
if [ "$lines" = 4 ]; then pass; else fail_case "5 four lines from the clock" "got $lines lines"; fi

# 6: a value that is not a number of seconds is refused.
expect_fail "6 a bad NEO_NOW" "NEO_NOW" env NEO_NOW=tomorrow sh scripts/build-moment.sh

finish
