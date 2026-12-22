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

# 8: start hands the runner no admin profile, region, stage or AWS keys, and keeps the rest of
# the environment. A fake run.sh prints what it was given.
mkdir "$root/github-runner"
printf '{}\n' >"$root/github-runner/.runner"
printf '#!/bin/sh\necho "profile=[${AWS_PROFILE:-}] default=[${AWS_DEFAULT_PROFILE:-}] region=[${AWS_REGION:-}] dregion=[${AWS_DEFAULT_REGION:-}] stage=[${NEO_STAGE:-}] keys=[${AWS_ACCESS_KEY_ID:-}${AWS_SECRET_ACCESS_KEY:-}${AWS_SESSION_TOKEN:-}] keep=[${KEEP:-}]"\n' \
    >"$root/github-runner/run.sh"
chmod +x "$root/github-runner/run.sh"
if env AWS_PROFILE=admin AWS_DEFAULT_PROFILE=admin AWS_REGION=r AWS_DEFAULT_REGION=r NEO_STAGE=s KEEP=k \
    AWS_ACCESS_KEY_ID=a AWS_SECRET_ACCESS_KEY=b AWS_SESSION_TOKEN=c \
    sh "$root/scripts/runner.sh" start >"$TEST_TMP/out" 2>"$TEST_TMP/err"; then
    if grep -qxF "profile=[] default=[] region=[] dregion=[] stage=[] keys=[] keep=[k]" "$TEST_TMP/out"; then
        pass
    else
        fail_case "8 start clears the admin profile, region and stage" "$(tail -n 1 "$TEST_TMP/out")"
    fi
else
    fail_case "8 start clears the admin profile, region and stage" "$(head -n 3 "$TEST_TMP/err" | tr '\n' ' ')"
fi
rm -rf "$root/github-runner"

# 9: setup on a Mac with Apple silicon registers the runner with its four labels and no default
# label. Stubs stand in for uname, curl, shasum, tar and gh; the runner's config.sh, which the
# stub tar unpacks, records its arguments. Nothing is downloaded or registered.
stub=$(mktemp -d "$TEST_TMP/stub.XXXXXX")
printf '#!/bin/sh\ncase "$1" in -s) echo Darwin ;; -m) echo arm64 ;; esac\n' >"$stub/uname"
printf '#!/bin/sh\nwhile [ $# -gt 0 ]; do if [ "$1" = -o ]; then : >"$2"; shift; fi; shift; done\n' >"$stub/curl"
printf '#!/bin/sh\ncat >/dev/null\n' >"$stub/shasum"
cat >"$stub/tar" <<'EOF'
#!/bin/sh
printf '#!/bin/sh\nfor a in "$@"; do printf "[%%s]" "$a"; done >config.log\n' >config.sh
chmod +x config.sh
EOF
printf '#!/bin/sh\necho a-token\n' >"$stub/gh"
chmod +x "$stub/uname" "$stub/curl" "$stub/shasum" "$stub/tar" "$stub/gh"
expect_ok "9 setup on a Mac" env PATH="$stub:$PATH" sh "$root/scripts/runner.sh" setup
if grep -qF '[--no-default-labels][--labels][neo-macos-release,neo-deploy,neo-validate,neo-android-release]' \
    "$root/github-runner/config.log" 2>/dev/null; then
    pass
else
    fail_case "9b the runner's labels" "$(cat "$root/github-runner/config.log" 2>/dev/null)"
fi
rm -rf "$root/github-runner"

finish
