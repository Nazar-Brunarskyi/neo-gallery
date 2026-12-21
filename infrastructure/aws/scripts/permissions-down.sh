#!/bin/sh
# Admin deletes the deployer role. Safe to run when the role does not exist.
. "$(dirname -- "$0")/common.sh"

aws cloudformation delete-stack --stack-name "$DEPLOYER_STACK"
aws cloudformation wait stack-delete-complete --stack-name "$DEPLOYER_STACK"

echo "Permissions are down: role $DEPLOYER_ROLE is gone."
