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

# Writes an action file with the text from stdin: <root> <path under .github/actions>
act() {
    mkdir -p "$(dirname -- "$1/.github/actions/$2")"
    cat >"$1/.github/actions/$2"
}

# A step with the given text after "steps:", in an otherwise good workflow: <root> <line>
step() {
    wf "$1" a.yml <<EOF2
on:
  workflow_dispatch:
jobs:
  x:
    steps:
$2
EOF2
}

root=$(new_root)
step "$root" '      - { uses: actions/checkout@v4 }'
expect_fail "16 a step in flow style" "a.yml:6" sh "$CHECK" "$root"
step "$root" "      - { uses: actions/checkout@$SHA }"
expect_fail "16b a pinned step in flow style is refused too" "a.yml:6" sh "$CHECK" "$root"

root=$(new_root)
step "$root" '      - "uses": actions/checkout@v4'
expect_fail "17 a double-quoted uses key" "a.yml:6" sh "$CHECK" "$root"
step "$root" "      - 'uses': actions/checkout@v4"
expect_fail "17b a single-quoted uses key" "a.yml:6" sh "$CHECK" "$root"

root=$(new_root)
step "$root" '        uses : actions/checkout@v4'
expect_fail "18 a space before the colon of uses" "a.yml:6" sh "$CHECK" "$root"

root=$(new_root)
wf "$root" a.yml <<'EOF2'
on:
  workflow_dispatch:
jobs:
  a: {uses: o/r/.github/workflows/x.yml@main}
EOF2
expect_fail "19 a reusable workflow in a flow mapping" "a.yml:4" sh "$CHECK" "$root"

root=$(new_root)
step "$root" "      - uses: o/r@v1#@$SHA"
expect_fail "20 a SHA after a hash that is not a comment" "a.yml:6" sh "$CHECK" "$root"

root=$(new_root)
wf "$root" a.yml <<'EOF2'
"on":
  push:
on:
  workflow_dispatch:
EOF2
expect_fail "21 a quoted on beside a good one" "a.yml:1" sh "$CHECK" "$root"

root=$(new_root)
wf "$root" a.yml <<'EOF2'
on :
  push:
on:
  workflow_dispatch:
EOF2
expect_fail "22 on with a space before the colon beside a good one" "a.yml:1" sh "$CHECK" "$root"

root=$(new_root)
wf "$root" a.yml <<'EOF2'
on:
  workflow_dispatch:
jobs: {}
---
on: push
jobs: {}
EOF2
expect_fail "23 a second document" "a.yml:4" sh "$CHECK" "$root"
wf "$root" a.yml <<'EOF2'
---
on:
  workflow_dispatch:
jobs: {}
EOF2
expect_ok "23b a --- before the only document" sh "$CHECK" "$root"

root=$(new_root)
wf "$root" .hidden.yml <<'EOF2'
on: push
EOF2
expect_fail "24 a dot-named workflow is checked" ".github/workflows/.hidden.yml" sh "$CHECK" "$root"
root=$(new_root)
wf "$root" .hidden.yaml <<'EOF2'
on:
  workflow_dispatch:
EOF2
wf "$root" notes.md <<'EOF2'
on: push
EOF2
expect_out "24b a dot-named .yaml counts, another file is ignored" "check-workflows: ok (1 workflows)" sh "$CHECK" "$root"

root=$(new_root)
act "$root" setup/action.yml <<'EOF2'
runs:
  using: composite
  steps:
    - uses: actions/setup-node@v4
EOF2
expect_fail "25 an unpinned action in a local action" ".github/actions/setup/action.yml:4" sh "$CHECK" "$root"
root=$(new_root)
act "$root" a/b/action.yaml <<'EOF2'
runs:
  using: composite
  steps:
    - { uses: actions/setup-node@v4 }
EOF2
expect_fail "25b a deeper action.yaml in flow style" ".github/actions/a/b/action.yaml:4" sh "$CHECK" "$root"
root=$(new_root)
act "$root" setup/action.yml <<EOF2
name: Setup
runs:
  using: composite
  steps:
    - uses: actions/setup-node@$SHA # v4
EOF2
expect_out "25c a pinned local action needs no on:" "check-workflows: ok (0 workflows)" sh "$CHECK" "$root"

root=$(new_root)
wf "$root" a.yml <<'EOF2'
on:
  workflow_dispatch: {}
EOF2
expect_fail "26 workflow_dispatch with a value" "write workflow_dispatch: alone on its line" sh "$CHECK" "$root"

root=$(new_root)
wf "$root" a.yml <<'EOF2'
on:
  workflow_dispatch:
jobs: {}
jobs: {}
EOF2
expect_fail "27 a top-level key twice" "a.yml:4" sh "$CHECK" "$root"

root=$(new_root)
wf "$root" a.yml <<'EOF2'
on:
  workflow_dispatch:
On:
  push:
EOF2
expect_fail "28 a top-level key the check does not know" "a.yml:3" sh "$CHECK" "$root"

root=$(new_root)
step "$root" '      - Uses: actions/checkout@v4'
expect_fail "29 uses in another case" "a.yml:6" sh "$CHECK" "$root"
step "$root" '      - ? uses
        : actions/checkout@v4'
expect_fail "29b an explicit key" "explicit key" sh "$CHECK" "$root"
step "$root" '      - name: &k uses
      - *k : actions/checkout@v4'
expect_fail "29c an alias as a key" "alias as a key" sh "$CHECK" "$root"
step "$root" '      - "u\x73es": actions/checkout@v4'
expect_fail "29d a double-quoted key with an escape" "with an escape" sh "$CHECK" "$root"

root=$(new_root)
wf "$root" a.yml <<'EOF2'
on:
  workflow_dispatch:
    inputs: &x
      uses: actions/checkout@v4
EOF2
expect_fail "30 a uses line among the inputs is checked too" "a.yml:4" sh "$CHECK" "$root"

root=$(new_root)
printf 'on:\r\n  workflow_dispatch:\r\njobs: {}\r\n' >"$TEST_TMP/crlf"
wf "$root" a.yml <"$TEST_TMP/crlf"
expect_ok "31 CRLF line ends" sh "$CHECK" "$root"

finish
