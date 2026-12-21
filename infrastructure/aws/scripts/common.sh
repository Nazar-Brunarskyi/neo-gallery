# Shared setup for the AWS scripts. Sourced by every script, never run on its own.
# shellcheck shell=sh
set -eu

SCRIPT_DIR=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)
AWS_DIR=$(dirname -- "$SCRIPT_DIR")
REPO_ROOT=$(CDPATH='' cd -- "$AWS_DIR/../.." && pwd)

# `just` loads .env by itself. This covers running a script directly. In GitHub Actions
# the keys come from the environment and there is no .env.
if [ -z "${AWS_PROFILE:-}" ] && [ -z "${AWS_ACCESS_KEY_ID:-}" ] && [ -f "$REPO_ROOT/.env" ]; then
    set -a
    # shellcheck disable=SC1091
    . "$REPO_ROOT/.env"
    set +a
fi

# Every name in AWS holds the stage, so it is checked before anything else runs.
STAGE=${NEO_STAGE:-dev}
case "$STAGE" in
    *[!abcdefghijklmnopqrstuvwxyz0123456789-]*) stage_ok=no ;;
    *) stage_ok=yes ;;
esac
if [ "$stage_ok" = no ] || [ "${#STAGE}" -gt 20 ]; then
    echo "NEO_STAGE '$STAGE' is not a stage name: use 1 to 20 characters from a-z, 0-9 and -." >&2
    exit 1
fi

if [ -z "${AWS_REGION:-}" ]; then
    echo "AWS_REGION is not set. Copy .env.example to .env and fill it in; in GitHub Actions it is a variable of the environment aws." >&2
    exit 1
fi
if [ -z "${AWS_PROFILE:-}" ] && [ -z "${AWS_ACCESS_KEY_ID:-}" ]; then
    echo "Neither AWS_PROFILE nor AWS_ACCESS_KEY_ID is set. On your machine set AWS_PROFILE in .env (copy .env.example);" >&2
    echo "in GitHub Actions the secrets AWS_ACCESS_KEY_ID and AWS_SECRET_ACCESS_KEY of the environment aws provide the keys." >&2
    exit 1
fi
# An empty profile would make the AWS CLI look for a profile with no name.
if [ -z "${AWS_PROFILE:-}" ]; then
    unset AWS_PROFILE
else
    export AWS_PROFILE
fi

NEO_STAGE=$STAGE
DEPLOYER_STACK="neo-$STAGE-deployer"
INFRA_STACK="neo-$STAGE-infra"
SERVER_STACK="neo-$STAGE-server"
WEB_STACK="neo-$STAGE-web"
DEPLOYER_USER="neo-$STAGE-deployer"
AWS_DEFAULT_REGION=$AWS_REGION
export NEO_STAGE AWS_REGION AWS_DEFAULT_REGION

# Check the tools once per run, even when one script calls another.
if [ -z "${NEO_DEPS_CHECKED:-}" ]; then
    sh "$REPO_ROOT/scripts/deps.sh" check infra
    NEO_DEPS_CHECKED=1
    export NEO_DEPS_CHECKED
fi

# up, down and the server and web deploys run as the deployer, in GitHub Actions only: the deployer's
# keys are in the environment and no profile is set. On the owner's machine .env sets a profile.
require_deployer_keys() {
    if [ -z "${AWS_ACCESS_KEY_ID:-}" ] || [ -n "${AWS_PROFILE:-}" ]; then
        echo "This runs as the deployer, in GitHub Actions only (workflows Infrastructure up, Infrastructure down, Deploy server, Deploy web). On your machine use only just aws deployer-create, deployer-rotate and deployer-delete." >&2
        exit 1
    fi
}

# Stop early if the CDK app has not been created yet.
require_cdk_app() {
    if [ ! -f "$AWS_DIR/app/cdk.json" ]; then
        echo "The CDK app does not exist yet: $AWS_DIR/app/cdk.json is missing." >&2
        echo "See infrastructure/aws/README.md." >&2
        exit 1
    fi
}

# Exits 0 when the stack exists, 1 when it does not. Any other error stops the script,
# so that a failed sign-in never reads as "the stack is gone". Only CloudFormation's own
# sentence counts: a missing SSO token also says "does not exist". <stack name>
stack_exists() {
    if answer=$(aws cloudformation describe-stacks --stack-name "$1" \
        --query 'Stacks[0].StackStatus' --output text 2>&1); then
        return 0
    fi
    case "$answer" in
        *"Stack with id $1 does not exist"*) return 1 ;;
    esac
    printf '%s\n' "$answer" >&2
    exit 1
}

# Prints the ids of the deployer's access keys, oldest first, separated by spaces.
deployer_keys() {
    ids=$(aws iam list-access-keys --user-name "$DEPLOYER_USER" \
        --query 'sort_by(AccessKeyMetadata, &CreateDate)[].AccessKeyId' --output text)
    for id in $ids; do
        [ "$id" = None ] || printf '%s ' "$id"
    done
}

# Creates an access key for the deployer and prints it once, to stdout only.
# The secret lives in a shell variable of this process and is written nowhere.
create_deployer_key() {
    # With the CLI history on, the AWS CLI saves every response, the secret too, to disk.
    # `aws configure get` reads the local configuration only and sends no request.
    if [ "$(aws configure get cli_history 2>/dev/null || true)" = enabled ]; then
        echo "The AWS CLI history is on (cli_history = enabled): it would store the new secret in its history file." >&2
        echo "Turn it off in your AWS CLI configuration first, then run this again. No key was created." >&2
        exit 1
    fi
    created=$(aws iam create-access-key --user-name "$DEPLOYER_USER" \
        --query 'AccessKey.[AccessKeyId,SecretAccessKey]' --output text)
    tab=$(printf '\t')
    key_id=${created%%"$tab"*}
    secret=${created#*"$tab"}
    created=
    if [ -z "$key_id" ] || [ -z "$secret" ] || [ "$key_id" = "$secret" ]; then
        echo "The AWS CLI did not return a key in the expected form." >&2
        exit 1
    fi
    printf 'AWS_ACCESS_KEY_ID=%s\n' "$key_id"
    printf 'AWS_SECRET_ACCESS_KEY=%s\n' "$secret"
    secret=
    echo "Paste both into GitHub: Settings, Environments, aws, as secrets with these names."
    echo "They are shown once and stored nowhere."
}
