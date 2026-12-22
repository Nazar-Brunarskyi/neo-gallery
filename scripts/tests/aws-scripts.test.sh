#!/bin/sh
# Tests for the scripts in infrastructure/aws/scripts. Run from the repository root.
#
# No case reaches AWS: each runs a copy of the scripts with a fake `aws` and a fake
# `pnpm` first on PATH. The fakes log their arguments and answer from files in the
# case's own folder.
#
# Usage: sh scripts/tests/aws-scripts.test.sh
set -eu

. scripts/tests/lib.sh

# A value from the shell, or from a .env that just loaded, must not reach a case.
unset AWS_PROFILE AWS_ACCESS_KEY_ID AWS_SECRET_ACCESS_KEY AWS_SESSION_TOKEN
unset AWS_REGION AWS_DEFAULT_REGION AWS_CONFIG_FILE AWS_SHARED_CREDENTIALS_FILE
unset NEO_STAGE NEO_DEPS_CHECKED

REAL_PATH=$PATH
# Obviously fake. The fake aws appends the number of the key to it.
SECRET="fake-secret-for-tests-only-"

# Prepares a case: a copy of the scripts and the template, and the fakes. Prints its root.
fixture() {
    root=$(new_root)
    mkdir -p "$root/infrastructure/aws/app" "$root/fake/bin" "$root/home" "$root/tmp"
    cp -R infrastructure/aws/scripts "$root/infrastructure/aws/scripts"
    cp -R infrastructure/aws/permissions "$root/infrastructure/aws/permissions"
    printf '%s' "$SECRET" >"$root/fake/answer"
    : >"$root/fake/keys"
    : >"$root/fake/stacks"
    printf 'neo-dev-cdk-assets-fake\tCREATE_COMPLETE\n' >"$root/fake/bucket"

    cat >"$root/fake/bin/aws" <<'EOF2'
#!/bin/sh
# Fake aws: logs its arguments, answers from the files next to its folder. A case makes
# a call fail by writing the error text to describe-error or user-error, turns on the
# CLI history with cli-history, gives the profile an `aws login` session with
# login-session, and signs the admin out with signed-out.
dir=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
printf '%s\n' "$*" >>"$dir/aws.log"
stack=
prev=
for arg in "$@"; do
    [ "$prev" = "--stack-name" ] && stack=$arg
    [ "$prev" = "--access-key-id" ] && key=$arg
    prev=$arg
done
case "$1 $2" in
    "cloudformation describe-stacks")
        if [ -f "$dir/describe-error" ]; then
            cat "$dir/describe-error" >&2
            exit 255
        fi
        if grep -qxF "$stack" "$dir/stacks"; then
            echo "CREATE_COMPLETE"
        else
            echo "An error occurred (ValidationError) when calling the DescribeStacks operation: Stack with id $stack does not exist" >&2
            exit 254
        fi
        ;;
    "cloudformation describe-stack-resource")
        if [ -f "$dir/bucket-missing" ]; then
            echo "An error occurred (ValidationError) when calling the DescribeStackResource operation: Resource AssetBucket does not exist for stack $stack" >&2
            exit 254
        fi
        cat "$dir/bucket"
        ;;
    "configure get")
        case "$3" in
            cli_history) file=cli-history ;;
            login_session) file=login-session ;;
            *) exit 1 ;;
        esac
        [ -f "$dir/$file" ] || exit 1
        cat "$dir/$file"
        ;;
    "login "|"sso login")
        rm -f "$dir/signed-out"
        ;;
    "sts get-caller-identity")
        if [ -f "$dir/signed-out" ]; then
            echo "Your session has expired." >&2
            exit 255
        fi
        echo "arn:aws:iam::000000000000:user/admin"
        ;;
    "iam get-user")
        if [ -f "$dir/user-error" ]; then
            cat "$dir/user-error" >&2
            exit 254
        fi
        echo "neo-dev-deployer"
        ;;
    "iam list-access-keys")
        if [ -f "$dir/user-error" ]; then
            cat "$dir/user-error" >&2
            exit 254
        fi
        tr '\n' '\t' <"$dir/keys"
        echo
        ;;
    "iam create-access-key")
        n=$(($(wc -l <"$dir/keys") + 1))
        echo "AKIAFAKE$n" >>"$dir/keys"
        printf 'AKIAFAKE%s\t%s%s\n' "$n" "$(cat "$dir/answer")" "$n"
        ;;
    "iam delete-access-key")
        grep -vxF "$key" "$dir/keys" >"$dir/keys.next" || true
        mv "$dir/keys.next" "$dir/keys"
        ;;
esac
exit 0
EOF2

    cat >"$root/fake/bin/pnpm" <<'EOF2'
#!/bin/sh
# Fake pnpm: logs its arguments, the folder it runs in and the assets it is given; fails when
# fake/pnpm-fail exists.
dir=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
web=
[ -z "${NEO_WEB_ASSET:-}" ] || web=" | web=$NEO_WEB_ASSET"
printf '%s | in %s | asset=%s%s\n' "$*" "$(basename -- "$PWD")" "${NEO_SERVER_ASSET:-}" "$web" >>"$dir/pnpm.log"
[ ! -f "$dir/pnpm-fail" ] || exit 1
EOF2

    chmod +x "$root/fake/bin/aws" "$root/fake/bin/pnpm"
    printf '%s\n' "$root"
}

# Runs a script of a case with the fakes first on PATH: <root> <script> [VAR=value...]
run() {
    r=$1
    s=$2
    shift 2
    # The real aws or pnpm must never run: stop the whole file if a fake would not be found.
    for tool in aws pnpm; do
        found=$(PATH="$r/fake/bin:$REAL_PATH" command -v "$tool" || true)
        if [ "$found" != "$r/fake/bin/$tool" ]; then
            echo "aws-scripts.test.sh: $tool resolves to '$found', not to the fake. Stopping." >&2
            exit 2
        fi
    done
    # Even then, the AWS CLI would find no profile and no credentials.
    env PATH="$r/fake/bin:$REAL_PATH" HOME="$r/home" TMPDIR="$r/tmp" \
        AWS_CONFIG_FILE="$r/home/no-config" AWS_SHARED_CREDENTIALS_FILE="$r/home/no-credentials" \
        AWS_EC2_METADATA_DISABLED=true \
        NEO_DEPS_CHECKED=1 AWS_REGION=test-region-1 "$@" \
        sh "$r/infrastructure/aws/scripts/$s" ${SCRIPT_ARGS:-}
}

# Like run, with <answer> on stdin: <answer> <root> <script> [VAR=value...]
answer() {
    a=$1
    shift
    printf '%s\n' "$a" | run "$@"
}

# Passes when the command succeeds: <label> <command...>
assert() {
    label=$1
    shift
    if "$@"; then pass; else fail_case "$label"; fi
}

# Passes when the command fails: <label> <command...>
refute() {
    label=$1
    shift
    if "$@"; then fail_case "$label"; else pass; fi
}

# Counts the calls whose arguments start with <text>: <root> <text>
calls() {
    if [ -f "$1/fake/aws.log" ]; then grep -c "^$2" "$1/fake/aws.log" || true; else echo 0; fi
}

# True when the stdout of the last case holds <text> on a line of its own.
out_has_line() { grep -qxF -- "$1" "$TEST_TMP/out"; }
out_has() { grep -qF -- "$1" "$TEST_TMP/out"; }
err_has() { grep -qF -- "$1" "$TEST_TMP/err"; }
logged() { grep -qsF -- "$2" "$1/fake/aws.log"; }
no_aws_call() { [ ! -s "$1/fake/aws.log" ]; }

# 1, 2: deployer-create when the user has no key.
root=$(fixture)
expect_ok "1 deployer-create, no key" run "$root" deployer-create.sh AWS_PROFILE=admin
assert "1b create-access-key is called once" [ "$(calls "$root" "iam create-access-key")" -eq 1 ]
assert "1c stdout holds the key id" out_has_line "AWS_ACCESS_KEY_ID=AKIAFAKE1"
assert "1d stdout holds the secret" out_has_line "AWS_SECRET_ACCESS_KEY=${SECRET}1"
assert "1e stdout says where to paste it" \
    out_has_line "Paste both into GitHub: Settings, Environments, aws, as secrets with these names."
assert "1f stdout says it is shown once" out_has_line "They are shown once and stored nowhere."
assert "2 the deploy names the stack" logged "$root" "cloudformation deploy --stack-name neo-dev-deployer "
assert "2b the deploy passes the stage" logged "$root" "Stage=dev"
assert "2c the deploy allows named IAM resources" logged "$root" "CAPABILITY_NAMED_IAM"

# 4: no file holds the secret, after deployer-create and a rotation answered yes.
expect_ok "4 deployer-rotate answered yes" answer yes "$root" deployer-rotate.sh AWS_PROFILE=admin
assert "4b the new secret is printed" out_has_line "AWS_SECRET_ACCESS_KEY=${SECRET}2"
assert "4c the old key is deleted" logged "$root" "iam delete-access-key --user-name neo-dev-deployer --access-key-id AKIAFAKE1"
leaks=$(grep -rlF -- "$SECRET" "$root" | grep -vxF "$root/fake/answer" || true)
assert "4d no file but the answer file holds the secret" [ -z "$leaks" ]

# 3: deployer-create when the user has a key.
root=$(fixture)
echo "AKIAOLDKEY" >"$root/fake/keys"
expect_ok "3 deployer-create, a key exists" run "$root" deployer-create.sh AWS_PROFILE=admin
assert "3b create-access-key is not called" [ "$(calls "$root" "iam create-access-key")" -eq 0 ]
refute "3c no secret is printed" out_has "AWS_SECRET_ACCESS_KEY="
assert "3d it says how to replace the key" out_has_line \
    "The deployer already has a key; none was created. To replace it: just aws deployer-rotate"

# 5: deployer-rotate answered no, and with two keys.
root=$(fixture)
echo "AKIAOLDKEY" >"$root/fake/keys"
expect_ok "5 deployer-rotate answered no" answer no "$root" deployer-rotate.sh AWS_PROFILE=admin
assert "5b delete-access-key is not called" [ "$(calls "$root" "iam delete-access-key")" -eq 0 ]
assert "5c it says how to finish" out_has "just aws deployer-rotate"
# The fake lists keys in the order of its file, oldest first, as the script's query does.
root=$(fixture)
printf 'AKIAONE\nAKIATWO\n' >"$root/fake/keys"
expect_fail "5d two keys, answered no" "just aws deployer-rotate" answer no "$root" deployer-rotate.sh AWS_PROFILE=admin
assert "5e create-access-key is not called" [ "$(calls "$root" "iam create-access-key")" -eq 0 ]
assert "5f no key is deleted" [ "$(calls "$root" "iam delete-access-key")" -eq 0 ]
expect_ok "5g two keys, answered yes" answer yes "$root" deployer-rotate.sh AWS_PROFILE=admin
assert "5h it names the older and the newer key" out_has "AKIAONE"
assert "5i only the older key is deleted" [ "$(calls "$root" "iam delete-access-key")" -eq 1 ]
assert "5j the deleted key is the older one" \
    logged "$root" "iam delete-access-key --user-name neo-dev-deployer --access-key-id AKIAONE"
assert "5k create-access-key is still not called" [ "$(calls "$root" "iam create-access-key")" -eq 0 ]
# The newer key was lost before it reached GitHub: lost deletes the newer key instead.
root=$(fixture)
printf 'AKIAONE\nAKIATWO\n' >"$root/fake/keys"
expect_ok "5m two keys, answered lost" answer lost "$root" deployer-rotate.sh AWS_PROFILE=admin
assert "5n only one key is deleted" [ "$(calls "$root" "iam delete-access-key")" -eq 1 ]
assert "5o the deleted key is the newer one" \
    logged "$root" "iam delete-access-key --user-name neo-dev-deployer --access-key-id AKIATWO"
assert "5p create-access-key is not called" [ "$(calls "$root" "iam create-access-key")" -eq 0 ]
# Everything runs through just: no message of a script tells the owner to run aws iam.
if grep -nE '(echo|printf).*aws iam' infrastructure/aws/scripts/*.sh >"$TEST_TMP/raw"; then
    fail_case "5l no message names an aws iam command" "$(head -n 3 "$TEST_TMP/raw" | tr '\n' ' ')"
else
    pass
fi

# 6: deployer-delete while the infrastructure, the server or the web stack exists.
root=$(fixture)
printf 'neo-dev-infra\nneo-dev-deployer\n' >"$root/fake/stacks"
echo "AKIAOLDKEY" >"$root/fake/keys"
expect_fail "6 deployer-delete while the infrastructure stack exists" "Infrastructure down" \
    run "$root" deployer-delete.sh AWS_PROFILE=admin
assert "6a the message names the stack" err_has "neo-dev-infra"
assert "6b no key is deleted" [ "$(calls "$root" "iam delete-access-key")" -eq 0 ]
assert "6d the bucket is not emptied" [ "$(calls "$root" "s3 rm")" -eq 0 ]
assert "6d2 no stack is deleted" [ "$(calls "$root" "cloudformation delete-stack")" -eq 0 ]
printf 'neo-dev-server\nneo-dev-deployer\n' >"$root/fake/stacks"
expect_fail "6c deployer-delete while the server stack exists" "neo-dev-server" \
    run "$root" deployer-delete.sh AWS_PROFILE=admin
assert "6c2 the stack is not deleted" [ "$(calls "$root" "cloudformation delete-stack")" -eq 0 ]
assert "6c3 no key is deleted" [ "$(calls "$root" "iam delete-access-key")" -eq 0 ]
assert "6c4 the bucket is not emptied" [ "$(calls "$root" "s3 rm")" -eq 0 ]
printf 'neo-dev-infra\nneo-dev-server\nneo-dev-deployer\n' >"$root/fake/stacks"
expect_fail "6c5 deployer-delete while both stacks exist names the server stack first" "neo-dev-server" \
    run "$root" deployer-delete.sh AWS_PROFILE=admin
printf 'neo-dev-web\nneo-dev-deployer\n' >"$root/fake/stacks"
expect_fail "6i deployer-delete while the web stack exists" "Infrastructure down" \
    run "$root" deployer-delete.sh AWS_PROFILE=admin
assert "6j the message names the web stack" err_has "neo-dev-web"
assert "6k the stack is not deleted" [ "$(calls "$root" "cloudformation delete-stack")" -eq 0 ]
assert "6l no key is deleted" [ "$(calls "$root" "iam delete-access-key")" -eq 0 ]
assert "6m the bucket is not emptied" [ "$(calls "$root" "s3 rm")" -eq 0 ]
printf 'neo-dev-deployer\n' >"$root/fake/stacks"
expect_ok "6e deployer-delete once the three stacks are gone" run "$root" deployer-delete.sh AWS_PROFILE=admin
assert "6f every key is deleted" logged "$root" "iam delete-access-key --user-name neo-dev-deployer --access-key-id AKIAOLDKEY"
assert "6g the bucket is emptied" logged "$root" "s3 rm s3://neo-dev-cdk-assets-fake --recursive"
assert "6h the stack is deleted" logged "$root" "cloudformation delete-stack --stack-name neo-dev-deployer"
# The server's secret goes with the stack: CloudFormation deletes it with no recovery window, so
# the script makes no Secrets Manager call of its own.
assert "6n no Secrets Manager call" [ "$(calls "$root" "secretsmanager")" -eq 0 ]
assert "6o the message names the secret" out_has "the server's secret"

# 15: deployer-delete empties only a bucket whose name is the stage's asset bucket.
for name in "neo-prod-cdk-assets-fake" "someone-elses-bucket" ""; do
    root=$(fixture)
    printf 'neo-dev-deployer\n' >"$root/fake/stacks"
    printf '%s\tCREATE_COMPLETE\n' "$name" >"$root/fake/bucket"
    expect_fail "15 deployer-delete with the bucket '$name'" "neo-dev-cdk-assets-" \
        run "$root" deployer-delete.sh AWS_PROFILE=admin
    assert "15b no s3 rm for '$name'" [ "$(calls "$root" "s3 rm")" -eq 0 ]
    assert "15c no stack is deleted for '$name'" [ "$(calls "$root" "cloudformation delete-stack")" -eq 0 ]
done

# 12: a sign-in error that says "does not exist" is not a missing stack.
root=$(fixture)
printf 'neo-dev-deployer\n' >"$root/fake/stacks"
echo "AKIAOLDKEY" >"$root/fake/keys"
echo "Error loading SSO Token: Token for x does not exist" >"$root/fake/describe-error"
expect_fail "12 deployer-delete when the sign-in is missing" "Error loading SSO Token" \
    run "$root" deployer-delete.sh AWS_PROFILE=admin
refute "12b it does not say there is nothing to remove" out_has "nothing to remove"
assert "12c no key is deleted" [ "$(calls "$root" "iam delete-access-key")" -eq 0 ]
assert "12d the bucket is not emptied" [ "$(calls "$root" "s3 rm")" -eq 0 ]
assert "12e no stack is deleted" [ "$(calls "$root" "cloudformation delete-stack")" -eq 0 ]

# 13: a half-made stack, left by a failed first deployer-create: no user, no bucket.
root=$(fixture)
printf 'neo-dev-deployer\n' >"$root/fake/stacks"
echo "An error occurred (NoSuchEntity) when calling the GetUser operation: The user with name neo-dev-deployer cannot be found." \
    >"$root/fake/user-error"
: >"$root/fake/bucket-missing"
expect_ok "13 deployer-delete clears a half-made stack" run "$root" deployer-delete.sh AWS_PROFILE=admin
assert "13b no key is deleted" [ "$(calls "$root" "iam delete-access-key")" -eq 0 ]
assert "13c the missing bucket is not emptied" [ "$(calls "$root" "s3 rm")" -eq 0 ]
assert "13d the stack is deleted" logged "$root" "cloudformation delete-stack --stack-name neo-dev-deployer"
assert "13e it waits for the deletion" logged "$root" "cloudformation wait stack-delete-complete --stack-name neo-dev-deployer"
root=$(fixture)
printf 'neo-dev-deployer\n' >"$root/fake/stacks"
printf 'neo-dev-cdk-assets-fake\tDELETE_COMPLETE\n' >"$root/fake/bucket"
expect_ok "13f deployer-delete when the bucket was rolled back" run "$root" deployer-delete.sh AWS_PROFILE=admin
assert "13g the deleted bucket is not emptied" [ "$(calls "$root" "s3 rm")" -eq 0 ]
assert "13h the stack is deleted" logged "$root" "cloudformation delete-stack --stack-name neo-dev-deployer"
root=$(fixture)
printf 'neo-dev-deployer\n' >"$root/fake/stacks"
echo "An error occurred (AccessDenied) when calling the GetUser operation: not allowed" >"$root/fake/user-error"
expect_fail "13i any other IAM error stops deployer-delete" "AccessDenied" \
    run "$root" deployer-delete.sh AWS_PROFILE=admin
assert "13j no stack is deleted" [ "$(calls "$root" "cloudformation delete-stack")" -eq 0 ]

# 14: with the AWS CLI history on, the secret would be saved to disk: no key is created.
root=$(fixture)
echo "enabled" >"$root/fake/cli-history"
expect_fail "14 deployer-create with the CLI history on" "history" run "$root" deployer-create.sh AWS_PROFILE=admin
assert "14b create-access-key is not called" [ "$(calls "$root" "iam create-access-key")" -eq 0 ]

# 7, 8, 10, 20 to 27: up, down and the server deploy run only with the deployer's keys.
K1=AWS_ACCESS_KEY_ID=AKIATEST
K2=AWS_SECRET_ACCESS_KEY=fake-secret
app_root() {
    r=$(fixture)
    echo '{}' >"$r/infrastructure/aws/app/cdk.json"
    printf '%s\n' "$r"
}
no_calls() { [ ! -e "$1/fake/aws.log" ] && [ ! -e "$1/fake/pnpm.log" ]; }
root=$(app_root)
expect_ok "7 up with keys and no profile" run "$root" up.sh "$K1" "$K2"
assert "7b it reaches cdk deploy of the infrastructure stack, in app/" \
    grep -qF "exec cdk deploy neo-dev-infra --exclusively --require-approval never" "$root/fake/pnpm.log"
assert "7c the change set is named for the stage" grep -qF -- "--change-set-name neo-dev-deploy | in app | asset=" "$root/fake/pnpm.log"
root=$(app_root)
expect_ok "7d up for the stage prod" run "$root" up.sh "$K1" "$K2" NEO_STAGE=prod
assert "7e the change set of prod is neo-prod-deploy" grep -qF -- "--change-set-name neo-prod-deploy | in app" "$root/fake/pnpm.log"
expect_fail "8 up with neither a profile nor keys" "AWS_PROFILE" run "$root" up.sh
assert "8b the message names AWS_ACCESS_KEY_ID too" err_has "AWS_ACCESS_KEY_ID"
root=$(fixture)
expect_fail "10 up without app/cdk.json" "does not exist yet" run "$root" up.sh "$K1" "$K2"
assert "10b pnpm is not called" [ ! -f "$root/fake/pnpm.log" ]

root=$(app_root)
expect_fail "20 up with a profile" "GitHub Actions" run "$root" up.sh AWS_PROFILE=admin
assert "20b no aws and no pnpm call" no_calls "$root"
expect_fail "20c up with a profile and keys" "GitHub Actions" run "$root" up.sh AWS_PROFILE=admin "$K1" "$K2"
assert "20d no aws and no pnpm call" no_calls "$root"
root=$(app_root)
expect_fail "21 down with a profile" "GitHub Actions" run "$root" down.sh AWS_PROFILE=admin
assert "21b no aws and no pnpm call" no_calls "$root"
expect_fail "21c down with a profile and keys" "GitHub Actions" run "$root" down.sh AWS_PROFILE=admin "$K1" "$K2"
assert "21d no aws and no pnpm call" no_calls "$root"
root=$(app_root)
expect_ok "22 up with keys" run "$root" up.sh "$K1" "$K2"
assert "22b the exact deploy line" grep -qxF \
    "exec cdk deploy neo-dev-infra --exclusively --require-approval never --change-set-name neo-dev-deploy | in app | asset=" "$root/fake/pnpm.log"
assert "22c nothing else is deployed" [ "$(wc -l <"$root/fake/pnpm.log")" -eq 1 ]
root=$(app_root)
expect_ok "23 down with keys" run "$root" down.sh "$K1" "$K2"
assert "23b the web stack is destroyed first" \
    [ "$(sed -n 1p "$root/fake/pnpm.log")" = "exec cdk destroy neo-dev-web --exclusively --force | in app | asset=" ]
assert "23c the server stack second" \
    [ "$(sed -n 2p "$root/fake/pnpm.log")" = "exec cdk destroy neo-dev-server --exclusively --force | in app | asset=" ]
assert "23c2 the infrastructure stack third" \
    [ "$(sed -n 3p "$root/fake/pnpm.log")" = "exec cdk destroy neo-dev-infra --exclusively --force | in app | asset=" ]
assert "23d nothing else is run" [ "$(wc -l <"$root/fake/pnpm.log")" -eq 3 ]
root=$(app_root)
: >"$root/fake/pnpm-fail"
refute "23e down stops at the first failed destroy" run "$root" down.sh "$K1" "$K2" >/dev/null 2>&1
assert "23f neither the server nor the infrastructure stack is destroyed" [ "$(wc -l <"$root/fake/pnpm.log")" -eq 1 ]
root=$(app_root)
expect_ok "24 up for the stage prod names neo-prod-infra" run "$root" up.sh "$K1" "$K2" NEO_STAGE=prod
assert "24b the stack is neo-prod-infra" grep -qF "exec cdk deploy neo-prod-infra --exclusively" "$root/fake/pnpm.log"

root=$(app_root)
expect_fail "25 deploy-server with a profile" "GitHub Actions" run "$root" deploy-server.sh AWS_PROFILE=admin
assert "25b no aws and no pnpm call" no_calls "$root"
root=$(app_root)
mkdir -p "$root/target/lambda/neo-server"
: >"$root/target/lambda/neo-server/bootstrap"
expect_ok "26 deploy-server with keys and the built zip" run "$root" deploy-server.sh "$K1" "$K2"
assert "26a the exact deploy line" grep -qxF \
    "exec cdk deploy neo-dev-server --exclusively --require-approval never --change-set-name neo-dev-deploy | in app | asset=$root/target/lambda/neo-server" "$root/fake/pnpm.log"
refute "26d no hint about Infrastructure up on success" err_has "Infrastructure up"
root=$(app_root)
expect_fail "26b deploy-server without the zip" "just server build" run "$root" deploy-server.sh "$K1" "$K2"
assert "26c pnpm is not called" [ ! -f "$root/fake/pnpm.log" ]
root=$(app_root)
mkdir -p "$root/target/lambda/neo-server"
: >"$root/target/lambda/neo-server/bootstrap"
: >"$root/fake/pnpm-fail"
expect_fail "27 deploy-server when the deploy fails" "Infrastructure up" run "$root" deploy-server.sh "$K1" "$K2"
assert "27b the deploy was tried" [ -f "$root/fake/pnpm.log" ]
run "$root" deploy-server.sh "$K1" "$K2" >/dev/null 2>&1 && status=0 || status=$?
assert "27c the exit status is the deploy's" [ "$status" -eq 1 ]

expect_fail "25c deploy-server with a profile and keys" "GitHub Actions" run "$root" deploy-server.sh AWS_PROFILE=admin "$K1" "$K2"
root=$(app_root)
SCRIPT_ARGS=--check
expect_fail "25d deploy-server --check with a profile" "GitHub Actions" run "$root" deploy-server.sh AWS_PROFILE=admin
assert "25e no aws and no pnpm call" no_calls "$root"
expect_ok "25f deploy-server --check with keys, no zip" run "$root" deploy-server.sh "$K1" "$K2"
assert "25g no aws and no pnpm call" no_calls "$root"
SCRIPT_ARGS=

# 28 to 33: the web deploy runs only with the deployer's keys and an https server address.
U=NEO_SERVER_URL=https://example.invalid/
web_root() {
    r=$(app_root)
    mkdir -p "$r/apps/web/dist"
    : >"$r/apps/web/dist/index.html"
    printf '%s\n' "$r"
}
root=$(web_root)
expect_fail "28 deploy-web with a profile" "GitHub Actions" run "$root" deploy-web.sh AWS_PROFILE=admin "$U"
assert "28b no aws and no pnpm call" no_calls "$root"
expect_fail "28c deploy-web with a profile and keys" "GitHub Actions" run "$root" deploy-web.sh AWS_PROFILE=admin "$K1" "$K2" "$U"
assert "28d no aws and no pnpm call" no_calls "$root"
expect_fail "29 deploy-web without keys" "AWS_ACCESS_KEY_ID" run "$root" deploy-web.sh "$U"
assert "29b no aws and no pnpm call" no_calls "$root"
expect_fail "30 deploy-web without NEO_SERVER_URL" "NEO_SERVER_URL" run "$root" deploy-web.sh "$K1" "$K2"
assert "30b no aws and no pnpm call" no_calls "$root"
expect_fail "30c deploy-web with an http:// NEO_SERVER_URL" "NEO_SERVER_URL" \
    run "$root" deploy-web.sh "$K1" "$K2" NEO_SERVER_URL=http://x
assert "30d no aws and no pnpm call" no_calls "$root"
expect_fail "30e deploy-web with an empty NEO_SERVER_URL" "NEO_SERVER_URL" \
    run "$root" deploy-web.sh "$K1" "$K2" NEO_SERVER_URL=
assert "30f no aws and no pnpm call" no_calls "$root"
root=$(app_root)
expect_fail "31 deploy-web without apps/web/dist/index.html" "apps/web/dist/index.html" \
    run "$root" deploy-web.sh "$K1" "$K2" "$U"
assert "31b no aws and no pnpm call" no_calls "$root"
root=$(web_root)
expect_ok "32 deploy-web with keys, the address and the built site" run "$root" deploy-web.sh "$K1" "$K2" "$U"
assert "32a the exact deploy line, with the built site" grep -qxF \
    "exec cdk deploy neo-dev-web --exclusively --require-approval never --change-set-name neo-dev-deploy | in app | asset= | web=$root/apps/web/dist" "$root/fake/pnpm.log"
assert "32b nothing else is deployed" [ "$(wc -l <"$root/fake/pnpm.log")" -eq 1 ]
refute "32c no hint about Infrastructure up on success" err_has "Infrastructure up"
root=$(web_root)
expect_ok "32d deploy-web for the stage prod" run "$root" deploy-web.sh "$K1" "$K2" "$U" NEO_STAGE=prod
assert "32e the stack is neo-prod-web, the change set neo-prod-deploy" grep -qF \
    "exec cdk deploy neo-prod-web --exclusively --require-approval never --change-set-name neo-prod-deploy" "$root/fake/pnpm.log"
root=$(web_root)
: >"$root/fake/pnpm-fail"
expect_fail "33 deploy-web when the deploy fails" "Infrastructure up" run "$root" deploy-web.sh "$K1" "$K2" "$U"
assert "33b the deploy was tried" [ -f "$root/fake/pnpm.log" ]
run "$root" deploy-web.sh "$K1" "$K2" "$U" >/dev/null 2>&1 && status=0 || status=$?
assert "33c the exit status is the deploy's" [ "$status" -eq 1 ]

root=$(app_root)
SCRIPT_ARGS=--check
expect_fail "34 deploy-web --check with a profile" "GitHub Actions" run "$root" deploy-web.sh AWS_PROFILE=admin "$U"
assert "34b no aws and no pnpm call" no_calls "$root"
expect_fail "34c deploy-web --check without NEO_SERVER_URL" "NEO_SERVER_URL" run "$root" deploy-web.sh "$K1" "$K2"
assert "34d no aws and no pnpm call" no_calls "$root"
expect_fail "34e deploy-web --check with an http:// NEO_SERVER_URL" "NEO_SERVER_URL" \
    run "$root" deploy-web.sh "$K1" "$K2" NEO_SERVER_URL=http://x
expect_ok "34f deploy-web --check with keys and the address, no built site" run "$root" deploy-web.sh "$K1" "$K2" "$U"
assert "34g no aws and no pnpm call" no_calls "$root"
SCRIPT_ARGS=

# 9: a stage name that is not allowed stops before any aws call.
root=$(fixture)
expect_fail "9 a stage with a capital letter" "NEO_STAGE" run "$root" deployer-create.sh AWS_PROFILE=admin NEO_STAGE=Prod
assert "9b no aws call" no_aws_call "$root"
expect_fail "9c a stage of 21 characters" "NEO_STAGE" \
    run "$root" deployer-create.sh AWS_PROFILE=admin NEO_STAGE=abcdefghij0123456789x
assert "9d no aws call" no_aws_call "$root"

# 11: the stage names the stack.
root=$(fixture)
expect_ok "11 deployer-create for the stage prod" run "$root" deployer-create.sh AWS_PROFILE=admin NEO_STAGE=prod
assert "11b the stack is neo-prod-deployer" logged "$root" "cloudformation deploy --stack-name neo-prod-deployer "

# 16 to 18: login signs in the way the profile was made, and only when signed out.
root=$(fixture)
: >"$root/fake/signed-out"
echo "arn:aws:signin:test-region-1:000000000000:session/admin" >"$root/fake/login-session"
expect_ok "16 login with an aws login profile, signed out" run "$root" login.sh AWS_PROFILE=admin
assert "16b it runs aws login" [ "$(calls "$root" "login")" -eq 1 ]
assert "16c it does not run aws sso login" [ "$(calls "$root" "sso login")" -eq 0 ]
root=$(fixture)
: >"$root/fake/signed-out"
expect_ok "17 login with an SSO profile, signed out" run "$root" login.sh AWS_PROFILE=admin
assert "17b it runs aws sso login" [ "$(calls "$root" "sso login")" -eq 1 ]
assert "17c it does not run aws login" [ "$(calls "$root" "login")" -eq 0 ]
root=$(fixture)
echo "arn:aws:signin:test-region-1:000000000000:session/admin" >"$root/fake/login-session"
expect_ok "18 login when already signed in" run "$root" login.sh AWS_PROFILE=admin
assert "18b it runs no aws login" [ "$(calls "$root" "login")" -eq 0 ]
assert "18c it runs no aws sso login" [ "$(calls "$root" "sso login")" -eq 0 ]
assert "18d it prints the identity" out_has_line "arn:aws:iam::000000000000:user/admin"

finish
