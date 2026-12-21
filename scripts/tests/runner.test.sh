#!/bin/sh
# Tests for scripts/runner.sh. Run from the repository root.
#
# Every case runs on a copy of the script in a throwaway folder with a space in its name, so
# github-runner/ is made next to that copy. No case downloads, registers or starts a runner:
# each one stops before the network, and a stub stands in for uname where the system matters.
#
# Usage: sh scripts/tests/runner.test.sh
set -eu

. scripts/tests/lib.sh

# Prints a fresh root holding scripts/runner.sh.
new_copy() {
    root=$(new_root)
    mkdir "$root/scripts"
    cp scripts/runner.sh "$root/scripts/runner.sh"
    printf '%s\n' "$root"
}

# Prints a folder with a uname stub that reports Linux on x86_64.
linux_stub() {
    stub=$(mktemp -d "$TEST_TMP/stub.XXXXXX")
    printf '#!/bin/sh\ncase "$1" in -s) echo Linux ;; -m) echo x86_64 ;; esac\n' >"$stub/uname"
    chmod +x "$stub/uname"
    printf '%s\n' "$stub"
}

# 1 and 2: no command, or an unknown one, prints usage.
root=$(new_copy)
expect_fail "1 no command" "usage:" sh "$root/scripts/runner.sh"
expect_fail "2 an unknown command" "usage:" sh "$root/scripts/runner.sh" bogus

# 3: start before setup fails and says how to set it up.
expect_fail "3 start before setup" "just runner-setup" sh "$root/scripts/runner.sh" start

# 4: remove with nothing there succeeds and creates nothing.
expect_out "4 remove with nothing there" "There is no runner to remove." sh "$root/scripts/runner.sh" remove
if [ -e "$root/github-runner" ]; then fail_case "4b remove creates nothing" "github-runner/ exists"; else pass; fi

# 5: remove of a folder that was never registered deletes it without asking GitHub.
mkdir "$root/github-runner"
printf 'x\n' >"$root/github-runner/partial"
expect_out "5 remove of an unregistered folder" "The runner was not registered; github-runner/ is deleted." \
    sh "$root/scripts/runner.sh" remove
if [ -e "$root/github-runner" ]; then fail_case "5b the folder is deleted" "github-runner/ still exists"; else pass; fi

# 6: setup on a runner that is already registered changes nothing, on any system.
mkdir "$root/github-runner"
printf '{}\n' >"$root/github-runner/.runner"
stub=$(linux_stub)
expect_out "6 setup when already set up" \
    "The runner is already set up in github-runner/. Start it with: just runner-start" \
    env PATH="$stub:$PATH" sh "$root/scripts/runner.sh" setup
rm -rf "$root/github-runner"

# 7: setup on a system other than a Mac with Apple silicon fails before creating anything.
expect_fail "7 setup off a Mac" "Apple silicon" env PATH="$stub:$PATH" sh "$root/scripts/runner.sh" setup
if [ -e "$root/github-runner" ]; then fail_case "7b setup off a Mac creates nothing" "github-runner/ exists"; else pass; fi

finish
