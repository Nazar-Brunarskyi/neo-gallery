#!/bin/sh
# Admin creates the temporary deployer role.
. "$(dirname -- "$0")/common.sh"

aws cloudformation deploy \
    --stack-name "$DEPLOYER_STACK" \
    --template-file "$AWS_DIR/permissions/deployer.yaml" \
    --parameter-overrides "Stage=$STAGE" \
    --capabilities CAPABILITY_NAMED_IAM \
    --no-fail-on-empty-changeset

# TODO: once infrastructure/aws/app exists, run `cdk bootstrap` here with an execution
# policy limited to what the stacks need (see infrastructure/aws/README.md).

echo "Permissions are up: role $DEPLOYER_ROLE exists."
