#!/bin/sh
# Signs the admin in through the AWS CLI: `aws login` or AWS SSO, as the profile was made.
# With --show, only prints the current identity.
. "$(dirname -- "$0")/common.sh"

if [ "${1:-}" != "--show" ] && ! aws sts get-caller-identity >/dev/null 2>&1; then
    # A profile made by `aws login` has a login session; a profile for AWS SSO has none.
    # `aws configure get` reads the local configuration only and sends no request.
    if [ -n "$(aws configure get login_session 2>/dev/null || true)" ]; then
        aws login
    else
        aws sso login
    fi
fi

aws sts get-caller-identity --query Arn --output text
