#!/bin/sh
# Admin removes the stage's deployer user, its keys, the CDK bootstrap, the policies and the
# server's secret with its values. CloudFormation deletes the secret with
# ForceDeleteWithoutRecovery (the DeletionPolicy page of the CloudFormation Template Reference),
# so no recovery window holds its name and a later deployer-create can make it again.
# Refuses while the web, the server or the infrastructure stack exists: their roles use the
# boundary this removes, and their deploys the CDK roles. Also clears a half-made stack left by a failed first deployer-create:
# no user, or no bucket.
. "$(dirname -- "$0")/common.sh"

for stack in "$WEB_STACK" "$SERVER_STACK" "$INFRA_STACK"; do
    if stack_exists "$stack"; then
        echo "The stack $stack still exists. Run the workflow Infrastructure down in GitHub Actions first." >&2
        exit 1
    fi
done
if ! stack_exists "$DEPLOYER_STACK"; then
    echo "The stack $DEPLOYER_STACK does not exist; there is nothing to remove."
    exit 0
fi

# IAM refuses to delete a user that still has keys. A user that was never made has none;
# any other error stops the script.
if answer=$(aws iam get-user --user-name "$DEPLOYER_USER" --query 'User.UserName' --output text 2>&1); then
    keys=$(deployer_keys)
    for key in $keys; do
        aws iam delete-access-key --user-name "$DEPLOYER_USER" --access-key-id "$key"
    done
else
    case "$answer" in
        *"(NoSuchEntity)"*) echo "The user $DEPLOYER_USER does not exist; no key to delete." ;;
        *)
            printf '%s\n' "$answer" >&2
            exit 1
            ;;
    esac
fi

# S3 refuses to delete a bucket that is not empty. A bucket that was never made, or was
# removed by a rollback, needs nothing; any other error stops the script.
if detail=$(aws cloudformation describe-stack-resource \
    --stack-name "$DEPLOYER_STACK" \
    --logical-resource-id AssetBucket \
    --query 'StackResourceDetail.[PhysicalResourceId,ResourceStatus]' --output text 2>&1); then
    tab=$(printf '\t')
    bucket=${detail%%"$tab"*}
    status=${detail#*"$tab"}
    case "$status" in
        CREATE_FAILED | DELETE_COMPLETE) echo "The asset bucket was never made or is already gone." ;;
        *)
            # Empty only the stage's own asset bucket, never a bucket an odd answer names.
            case "$bucket" in
                "neo-$STAGE-cdk-assets-"?*) ;;
                *)
                    echo "The asset bucket of $DEPLOYER_STACK is '$bucket', not neo-$STAGE-cdk-assets-<account>-<region>. Nothing was removed." >&2
                    exit 1
                    ;;
            esac
            aws s3 rm "s3://$bucket" --recursive
            ;;
    esac
else
    case "$detail" in
        *"Resource AssetBucket does not exist for stack $DEPLOYER_STACK"*)
            echo "The stack has no asset bucket; nothing to empty."
            ;;
        *)
            printf '%s\n' "$detail" >&2
            exit 1
            ;;
    esac
fi

aws cloudformation delete-stack --stack-name "$DEPLOYER_STACK"
aws cloudformation wait stack-delete-complete --stack-name "$DEPLOYER_STACK"

echo "The deployer of stage $STAGE is gone: the user, its keys, the CDK bootstrap, the policies and the server's secret."
