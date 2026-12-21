#!/bin/sh
# permissions-up, up, permissions-down. The permissions are removed even if the deploy fails.
# Extra arguments go to `cdk deploy`.
. "$(dirname -- "$0")/common.sh"

require_cdk_app

sh "$SCRIPT_DIR/permissions-up.sh"
trap 'sh "$SCRIPT_DIR/permissions-down.sh"' EXIT
trap 'exit 130' INT TERM

sh "$SCRIPT_DIR/up.sh" "$@"
