#!/bin/sh
# Destroys the stacks of this stage. The recipe asks to confirm first.
. "$(dirname -- "$0")/common.sh"

require_cdk_app

cd "$AWS_DIR/app"
pnpm exec cdk destroy --all --force
