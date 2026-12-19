#!/bin/sh
# Signs the admin in through the AWS CLI. With --show, only prints the current identity.
. "$(dirname -- "$0")/common.sh"

if [ "${1:-}" != "--show" ] && ! aws sts get-caller-identity >/dev/null 2>&1; then
    aws sso login
fi

aws sts get-caller-identity --query Arn --output text
