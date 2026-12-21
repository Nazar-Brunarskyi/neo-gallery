#!/bin/sh
# Deploys the server stack through the stage's CDK roles. Runs only with the deployer's keys,
# in GitHub Actions, after `just server build`. It takes no argument but --check, so it cannot
# deploy another stack.
# With --check as the only argument it only checks the keys and exits, so that
# `just server deploy` refuses before it compiles.
. "$(dirname -- "$0")/common.sh"

require_deployer_keys
if [ "${1:-}" = --check ]; then
    exit 0
fi
require_cdk_app

ASSET_DIR="$REPO_ROOT/target/lambda/neo-server"
if [ ! -f "$ASSET_DIR/bootstrap" ]; then
    echo "The server package is missing: $ASSET_DIR/bootstrap. Run just server build first." >&2
    exit 1
fi
NEO_SERVER_ASSET=$ASSET_DIR
export NEO_SERVER_ASSET

cd "$AWS_DIR/app"
if pnpm exec cdk deploy "neo-$STAGE-server" --exclusively --require-approval never --change-set-name "neo-$STAGE-deploy"; then
    exit 0
else
    status=$?
fi
echo "If the stack neo-$STAGE-infra does not exist yet, run the workflow Infrastructure up first." >&2
exit "$status"
