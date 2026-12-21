#!/bin/sh
# Deploys the stacks through the stage's CDK roles. Runs with a profile on the owner's
# machine or with the deployer's keys in GitHub Actions. Extra arguments go to `cdk deploy`.
# The change set is named for the stage: the deployer may touch only changeSet/neo-<stage>-deploy.
. "$(dirname -- "$0")/common.sh"

require_cdk_app

cd "$AWS_DIR/app"
pnpm exec cdk deploy --all --require-approval never --change-set-name "neo-$STAGE-deploy" "$@"
