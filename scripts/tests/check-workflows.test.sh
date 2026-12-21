#!/bin/sh
# Tests for scripts/check-workflows.sh. Run from the repository root.
#
# Usage: sh scripts/tests/check-workflows.test.sh
set -eu

. scripts/tests/lib.sh

CHECK="scripts/check-workflows.sh"
SHA="0123456789abcdef0123456789abcdef01234567"

# Writes a workflow file with the text from stdin: <root> <name>
wf() {
    mkdir -p "$1/.github/workflows"
    cat >"$1/.github/workflows/$2"
}

root=$(new_root)
expect_out "1 no workflows folder" "check-workflows: ok (0 workflows)" sh "$CHECK" "$root"

root=$(new_root)
wf "$root" deploy.yml <<'EOF2'
name: Deploy
on:
  workflow_dispatch:
jobs: {}
EOF2
expect_out "2 one file, by hand" "check-workflows: ok (1 workflows)" sh "$CHECK" "$root"

root=$(new_root)
wf "$root" deploy.yaml <<'EOF2'
on:
  workflow_dispatch:
    inputs:
      stage:
        required: true
jobs: {}
EOF2
expect_ok "3 inputs below workflow_dispatch, .yaml" sh "$CHECK" "$root"

root=$(new_root)
wf "$root" a.yml <<'EOF2'
on: push
EOF2
expect_fail "4 on: push on one line" ".github/workflows/a.yml" sh "$CHECK" "$root"

root=$(new_root)
wf "$root" a.yml <<'EOF2'
on: [push, workflow_dispatch]
EOF2
expect_fail "5 a list" ".github/workflows/a.yml" sh "$CHECK" "$root"

root=$(new_root)
wf "$root" a.yml <<'EOF2'
"on":
  workflow_dispatch:
EOF2
expect_fail "6 quoted on" "no 'on:' block" sh "$CHECK" "$root"

root=$(new_root)
wf "$root" a.yml <<'EOF2'
name: Nothing
jobs: {}
EOF2
expect_fail "7 no on at all" "no 'on:' block" sh "$CHECK" "$root"

root=$(new_root)
wf "$root" a.yml <<'EOF2'
on:
  workflow_dispatch:
  pull_request:
EOF2
expect_fail "8 dispatch with pull_request" "pull_request" sh "$CHECK" "$root"

root=$(new_root)
wf "$root" a.yml <<'EOF2'
on:
  schedule:
    - cron: '0 0 * * *'
EOF2
expect_fail "9 schedule alone" "schedule" sh "$CHECK" "$root"

root=$(new_root)
wf "$root" a.yml <<'EOF2'
on:
  workflow_call:
EOF2
expect_fail "10 workflow_call" "workflow_call" sh "$CHECK" "$root"

root=$(new_root)
wf "$root" a.yml <<'EOF2'
on:
  # started by hand only

  workflow_dispatch:
EOF2
expect_ok "11 comment and blank line in the block" sh "$CHECK" "$root"

root=$(new_root)
wf "$root" good.yml <<'EOF2'
on:
  workflow_dispatch:
EOF2
wf "$root" bad.yml <<'EOF2'
on:
  push:
EOF2
expect_fail "12 two files, one bad: the bad one is named" ".github/workflows/bad.yml" sh "$CHECK" "$root"
if grep -qF "good.yml" "$TEST_TMP/err"; then
    fail_case "12b the good file is not named" "stderr names good.yml"
else
    pass
fi

root=$(new_root)
wf "$root" a.yml <<'EOF2'
on:
  workflow_dispatch:
jobs:
  x:
    steps:
      - uses: actions/checkout@v4
EOF2
expect_fail "13 an unpinned action names its line" "a.yml:6" sh "$CHECK" "$root"
wf "$root" a.yml <<EOF2
on:
  workflow_dispatch:
jobs:
  x:
    steps:
      - uses: actions/checkout@$SHA # v4
EOF2
expect_ok "13b a pinned action with a comment" sh "$CHECK" "$root"

root=$(new_root)
wf "$root" a.yml <<'EOF2'
on:
  workflow_dispatch:
jobs:
  x:
    steps:
      - uses: ./.github/actions/setup
EOF2
expect_ok "14 a local action" sh "$CHECK" "$root"

root=$(new_root)
wf "$root" a.yml <<'EOF2'
on:
 workflow_dispatch:
EOF2
expect_fail "15 a trigger indented by one space" ".github/workflows/a.yml" sh "$CHECK" "$root"
wf "$root" a.yml <<'EOF2'
on:
   workflow_dispatch:
EOF2
expect_fail "15b a trigger indented by three spaces" ".github/workflows/a.yml" sh "$CHECK" "$root"

finish
