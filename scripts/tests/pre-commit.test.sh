#!/bin/sh
# Tests for scripts/pre-commit.sh. Run from the repository root.
#
# Usage: sh scripts/tests/pre-commit.test.sh
set -eu

. scripts/tests/lib.sh

SCRIPT="$(pwd)/scripts/pre-commit.sh"

# Prints the checks the script would run for the given paths.
list() {
    printf '%s\n' "$@" | sh "$SCRIPT" --list
}

nl='
'

expect_out "1 a shell script" "sh -n scripts/deps.sh" \
    list scripts/deps.sh
expect_out "2 a file under .githooks" "sh -n .githooks/pre-commit" \
    list .githooks/pre-commit
expect_out "3 a Markdown file" "just check-agents" \
    list README.md
expect_out "4 a file under docs" "just check-agents${nl}just check-docs" \
    list docs/features/README.md
expect_out "5 the architecture file" "just check-agents${nl}just check-docs" \
    list .agents/ARCHITECTURE.md
expect_out "6 Rust files run the core lint once" "just core lint" \
    list crates/core/src/lib.rs Cargo.lock
expect_out "7 the server" "just server lint" \
    list apps/server/src/main.rs
expect_out "8 a path with a space" "just check-agents${nl}just check-docs" \
    list notes.txt "docs/a b.md"
expect_out "8b CLAUDE.md" "just check-agents" \
    list CLAUDE.md
expect_out "8c Cargo.toml" "just core lint" \
    list Cargo.toml
expect_out "8d a workflow file" "just check-workflows" \
    list .github/workflows/deploy.yml
expect_out "8e the CDK app" "just aws lint" \
    list infrastructure/aws/app/lib/service-stack.ts
expect_out "8f the project's ESLint rules" "just test-lint-rules" \
    list tools/eslint/rules/view-no-stateful-hooks.mjs
expect_out "8g the web app" "just core types${nl}just core wasm${nl}just web lint" \
    list apps/web/src/main.tsx
expect_out "8h the shared UI" "just core types${nl}just core wasm${nl}just web lint${nl}just desktop lint" \
    list packages/ui/src/index.ts
expect_out "8i the web checks run once" "just core types${nl}just core wasm${nl}just web lint${nl}just desktop lint" \
    list apps/web/src/main.tsx packages/platform/src/index.ts eslint.config.mjs package.json pnpm-lock.yaml pnpm-workspace.yaml
expect_out "8j the desktop app" "just core types${nl}just core wasm${nl}just desktop lint" \
    list apps/desktop/src/main.tsx
expect_out "8k the desktop shell, whose formatting the core lint checks" "just core lint${nl}just core types${nl}just core wasm${nl}just desktop lint" \
    list apps/desktop/src-tauri/src/lib.rs
expect_out "8l the shared packages run both lints once" "just core types${nl}just core wasm${nl}just web lint${nl}just desktop lint" \
    list packages/ui/src/index.ts apps/desktop/src/main.tsx apps/web/src/main.tsx
expect_out "8m the Android app, whose lint reads the core's Kotlin bindings" "just core bindings${nl}just android lint" \
    list apps/android/app/src/main/kotlin/com/neogallery/app/MainActivity.kt
expect_out "8n the Android checks run once" "just core bindings${nl}just android lint" \
    list apps/android/app/build.gradle.kts apps/android/gradle/libs.versions.toml apps/android/settings.gradle.kts
expect_out "8o the Android wrapper, whose change can break the Kotlin compile" "just core lint${nl}just core bindings${nl}just android lint" \
    list crates/core-ffi/src/lib.rs
expect_out "8p the Android wrapper and the app run the Android checks once" "just core lint${nl}just core bindings${nl}just android lint" \
    list crates/core-ffi/Cargo.toml apps/android/app/build.gradle.kts

run_in() { # folder env-assignment command...
    folder=$1
    shift
    (cd "$folder" && env "$@")
}

# 9: a staged deletion has nothing to check.
repo=$(new_repo)
git -C "$repo" rm -q old.sh
expect_out "9 a staged deletion" "pre-commit: nothing to check" \
    run_in "$repo" JUST_BIN=just sh "$SCRIPT"

# 11: a staged deletion of a Markdown file still selects its just check, so a
# link that now points nowhere is caught; a deleted script gets no sh -n line.
repo=$(new_repo)
printf '# Old\n' >"$repo/old.md"
git -C "$repo" add old.md
git -C "$repo" commit -q -m "add old.md"
git -C "$repo" rm -q old.md old.sh
expect_out "11 a staged deleted Markdown file" "pre-commit: just check-agents" \
    run_in "$repo" JUST_BIN=true sh "$SCRIPT"

# 12: a syntax error in a script under a folder with a space is reported by name.
repo=$(new_repo)
mkdir "$repo/a dir"
printf 'if then\n' >"$repo/a dir/bad.sh"
git -C "$repo" add "a dir/bad.sh"
expect_fail "12 a script with a syntax error" "a dir/bad.sh" \
    run_in "$repo" JUST_BIN=true sh "$SCRIPT"

# 13: a valid script whose name starts with a dash is not read as an option.
repo=$(new_repo)
printf 'true\n' >"$repo/-x.sh"
git -C "$repo" add -- ./-x.sh
expect_out "13 a path that starts with a dash" "pre-commit: sh -n -x.sh" \
    run_in "$repo" JUST_BIN=true sh "$SCRIPT"

# 10: just is missing: the commit is refused, and the message names the PATH it saw,
# says what to do when git was run by a program with a shorter PATH, and what to install.
repo=$(new_repo)
printf '# Note\n' >"$repo/note.md"
git -C "$repo" add note.md
expect_fail "10 just is not on PATH" "'just' is not on PATH" \
    run_in "$repo" JUST_BIN=no-such-just-command sh "$SCRIPT"
expect_fail "10b the message names the install command" "sh scripts/deps.sh install base" \
    run_in "$repo" JUST_BIN=no-such-just-command sh "$SCRIPT"
expect_fail "10c the message prints the PATH it saw" "$PATH" \
    run_in "$repo" JUST_BIN=no-such-just-command sh "$SCRIPT"
expect_fail "10d the message explains a shorter PATH" "may have a shorter PATH than a terminal" \
    run_in "$repo" JUST_BIN=no-such-just-command sh "$SCRIPT"

# A stub for just: it reads its stdin, appends its arguments to STUB_LOG, and
# exits with STUB_EXIT (default 0).
stubs=$(new_root)
stub="$stubs/stub-just"
printf '#!/bin/sh\ncat >/dev/null\nprintf "%%s\\n" "$*" >>"$STUB_LOG"\nexit "${STUB_EXIT:-0}"\n' >"$stub"
chmod +x "$stub"

# 14: a check that reads stdin does not swallow the checks after it.
repo=$(new_repo)
mkdir "$repo/docs"
printf '# Note\n' >"$repo/docs/note.md"
git -C "$repo" add docs/note.md
log="$stubs/log14"
: >"$log"
expect_ok "14 a check that reads stdin" \
    run_in "$repo" JUST_BIN="$stub" STUB_LOG="$log" sh "$SCRIPT"
if [ "$(cat "$log")" = "check-agents${nl}check-docs" ]; then
    pass
else
    fail_case "14 every check ran" "the stub saw: $(tr '\n' '|' <"$log")"
fi

# 15: one failing check does not stop the others, and the closing line names it.
repo=$(new_repo)
printf 'if then\n' >"$repo/bad.sh"
printf '# Note\n' >"$repo/note.md"
git -C "$repo" add bad.sh note.md
log="$stubs/log15"
: >"$log"
expect_fail "15 the closing line names the failed check" "pre-commit: FAILED: sh -n bad.sh" \
    run_in "$repo" JUST_BIN="$stub" STUB_LOG="$log" sh "$SCRIPT"
if [ "$(cat "$log")" = "check-agents" ]; then
    pass
else
    fail_case "15 every check runs after one fails" "the stub saw: $(tr '\n' '|' <"$log")"
fi
if [ "$(tail -n 1 "$TEST_TMP/err")" = "pre-commit: FAILED: sh -n bad.sh" ]; then
    pass
else
    fail_case "15 the closing line is the last line" "got: $(tail -n 1 "$TEST_TMP/err")"
fi

# 16: a name git prints C-quoted (a tab, a double quote, a backslash) is refused by
# name. A Windows file system cannot hold such a name: the case runs where one can be made.
tab=$(printf '\t')
for name in "a${tab}b.sh" 'say "hi".sh'; do
    repo=$(new_repo)
    if printf 'if then\n' >"$repo/$name" 2>/dev/null; then
        git -C "$repo" add -- "$name"
        expect_fail "16 a name git quotes: $name" "cannot check a file name with a tab, a quote or a backslash" \
            run_in "$repo" JUST_BIN=true sh "$SCRIPT"
    fi
done

# 17: a script with a non-ASCII name is checked under its own name.
repo=$(new_repo)
printf 'true\n' >"$repo/скрипт.sh"
git -C "$repo" add "скрипт.sh"
expect_out "17 a non-ASCII name" "pre-commit: sh -n скрипт.sh" \
    run_in "$repo" JUST_BIN=true sh "$SCRIPT"

# 18: a staged rename checks the new name only.
repo=$(new_repo)
git -C "$repo" mv old.sh new.sh
expect_out "18 a staged rename" "pre-commit: sh -n new.sh" \
    run_in "$repo" JUST_BIN=true sh "$SCRIPT"

finish
