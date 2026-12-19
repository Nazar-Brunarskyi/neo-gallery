#!/bin/sh
# Destroys the stacks. Permissions are added before and removed after, like in deploy.sh.
. "$(dirname -- "$0")/common.sh"

require_cdk_app

sh "$SCRIPT_DIR/permissions-up.sh"
trap 'sh "$SCRIPT_DIR/permissions-down.sh"' EXIT
trap 'exit 130' INT TERM

(
    assume_deployer
    cd "$AWS_DIR/app"
    pnpm exec cdk destroy --all --force
)
