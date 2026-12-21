#!/bin/sh
# Deploys the stacks as the deployer. Needs permissions-up first.
# Extra arguments go to `cdk deploy`.
. "$(dirname -- "$0")/common.sh"

require_cdk_app
assume_deployer

cd "$AWS_DIR/app"
pnpm exec cdk deploy --all "$@"
