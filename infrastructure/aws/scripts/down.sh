#!/bin/sh
# Destroys the server stack, then the infrastructure stack of this stage. Runs only with the
# deployer's keys, in GitHub Actions; the workflow asks the owner to confirm.
. "$(dirname -- "$0")/common.sh"

require_deployer_keys
require_cdk_app

cd "$AWS_DIR/app"
pnpm exec cdk destroy "neo-$STAGE-server" --exclusively --force
pnpm exec cdk destroy "neo-$STAGE-infra" --exclusively --force
