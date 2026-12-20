#!/bin/sh
# Runs every scripts/tests/*.test.sh from the repository root.
#
# Usage: sh scripts/tests/run.sh
set -eu

ROOT=$(CDPATH='' cd -- "$(dirname -- "$0")/../.." && pwd)
cd "$ROOT"

failed=0
for file in scripts/tests/*.test.sh; do
    [ -f "$file" ] || continue
    if sh "$file"; then
        printf 'ok    %s\n' "$file"
    else
        printf 'FAIL  %s\n' "$file"
        failed=1
    fi
done

exit "$failed"
