# Shared setup for the AWS scripts. Sourced by every script, never run on its own.
# shellcheck shell=sh
set -eu

SCRIPT_DIR=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)
AWS_DIR=$(dirname -- "$SCRIPT_DIR")
REPO_ROOT=$(CDPATH='' cd -- "$AWS_DIR/../.." && pwd)

# `just` loads .env by itself. This covers running a script directly.
if [ -z "${AWS_PROFILE:-}" ] && [ -f "$REPO_ROOT/.env" ]; then
    set -a
    # shellcheck disable=SC1091
    . "$REPO_ROOT/.env"
    set +a
fi

: "${AWS_PROFILE:?AWS_PROFILE is not set. Copy .env.example to .env and fill it in.}"
: "${AWS_REGION:?AWS_REGION is not set. Copy .env.example to .env and fill it in.}"

STAGE=${NEO_STAGE:-dev}
DEPLOYER_STACK="neo-$STAGE-deployer"
DEPLOYER_ROLE="neo-$STAGE-deployer"
AWS_DEFAULT_REGION=$AWS_REGION
export AWS_PROFILE AWS_REGION AWS_DEFAULT_REGION

# Check the tools once per run, even when one script calls another.
if [ -z "${NEO_DEPS_CHECKED:-}" ]; then
    sh "$REPO_ROOT/scripts/deps.sh" check infra
    NEO_DEPS_CHECKED=1
    export NEO_DEPS_CHECKED
fi

# Stop early if the CDK app has not been created yet.
require_cdk_app() {
    if [ ! -f "$AWS_DIR/app/cdk.json" ]; then
        echo "The CDK app does not exist yet: $AWS_DIR/app/cdk.json is missing." >&2
        echo "See infrastructure/aws/README.md." >&2
        exit 1
    fi
}

# Switch this shell from the admin to the temporary deployer role.
assume_deployer() {
    account=$(aws sts get-caller-identity --query Account --output text)
    role_arn="arn:aws:iam::$account:role/$DEPLOYER_ROLE"

    # A role that was created seconds ago may not be usable yet, so retry.
    attempt=1
    while :; do
        if credentials=$(aws sts assume-role \
            --role-arn "$role_arn" \
            --role-session-name "neo-deploy" \
            --query 'Credentials.[AccessKeyId,SecretAccessKey,SessionToken]' \
            --output text 2>/dev/null); then
            break
        fi
        if [ "$attempt" -ge 6 ]; then
            echo "Cannot assume $role_arn. Run permissions-up first." >&2
            exit 1
        fi
        attempt=$((attempt + 1))
        sleep 5
    done

    # The three values come back on one line, separated by tabs.
    # shellcheck disable=SC2086
    set -- $credentials
    AWS_ACCESS_KEY_ID=$1
    AWS_SECRET_ACCESS_KEY=$2
    AWS_SESSION_TOKEN=$3
    export AWS_ACCESS_KEY_ID AWS_SECRET_ACCESS_KEY AWS_SESSION_TOKEN
    # With a profile set, some tools ignore the keys above and stay admin.
    unset AWS_PROFILE

    echo "Now acting as $role_arn"
}
