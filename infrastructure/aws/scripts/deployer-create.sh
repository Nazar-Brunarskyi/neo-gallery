#!/bin/sh
# Admin creates or updates the stage's deployer user, its CDK bootstrap and the policies.
# Creates an access key and prints it once, only when the user has none. Safe to run again.
. "$(dirname -- "$0")/common.sh"

aws cloudformation deploy \
    --stack-name "$DEPLOYER_STACK" \
    --template-file "$AWS_DIR/permissions/deployer.yaml" \
    --parameter-overrides "Stage=$STAGE" \
    --capabilities CAPABILITY_NAMED_IAM \
    --no-fail-on-empty-changeset

# A plain assignment, so that a failed call stops the script instead of reading as "no key".
keys=$(deployer_keys)
if [ -n "$keys" ]; then
    echo "The deployer already has a key; none was created. To replace it: just aws deployer-rotate"
else
    create_deployer_key
fi
