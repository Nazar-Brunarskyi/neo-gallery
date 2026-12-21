#!/bin/sh
# Admin removes the stage's deployer user, its keys, the CDK bootstrap and the policies.
# Refuses while the service stack exists: its roles use the boundary this removes.
. "$(dirname -- "$0")/common.sh"

if stack_exists "$SERVICE_STACK"; then
    echo "The stack $SERVICE_STACK still exists. Run: just aws down" >&2
    exit 1
fi
if ! stack_exists "$DEPLOYER_STACK"; then
    echo "The stack $DEPLOYER_STACK does not exist; there is nothing to remove."
    exit 0
fi

# IAM refuses to delete a user that still has keys, and S3 a bucket that is not empty.
keys=$(deployer_keys)
for key in $keys; do
    aws iam delete-access-key --user-name "$DEPLOYER_USER" --access-key-id "$key"
done
bucket=$(aws cloudformation describe-stack-resource \
    --stack-name "$DEPLOYER_STACK" \
    --logical-resource-id AssetBucket \
    --query 'StackResourceDetail.PhysicalResourceId' --output text)
aws s3 rm "s3://$bucket" --recursive

aws cloudformation delete-stack --stack-name "$DEPLOYER_STACK"
aws cloudformation wait stack-delete-complete --stack-name "$DEPLOYER_STACK"

echo "The deployer of stage $STAGE is gone: the user, its keys, the CDK bootstrap and the policies."
