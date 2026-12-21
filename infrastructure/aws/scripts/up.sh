#!/bin/sh
# Deploys the infrastructure stack through the stage's CDK roles. Runs only with the
# deployer's keys, in GitHub Actions. It takes no arguments, so it cannot deploy another stack.
# The change set is named for the stage: the deployer may touch only changeSet/neo-<stage>-deploy.
. "$(dirname -- "$0")/common.sh"

require_deployer_keys
require_cdk_app

cd "$AWS_DIR/app"
pnpm exec cdk deploy "neo-$STAGE-infra" --exclusively --require-approval never --change-set-name "neo-$STAGE-deploy"
