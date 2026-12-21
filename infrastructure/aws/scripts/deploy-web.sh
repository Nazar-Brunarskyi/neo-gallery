#!/bin/sh
# Deploys the web stack through the stage's CDK roles: the built site, copied into the hosting
# bucket. Runs only with the deployer's keys, in GitHub Actions, after the site is built. It takes
# no argument but --check, so it cannot deploy another stack.
# With --check as the only argument it only checks the keys and NEO_SERVER_URL and exits. The
# workflow "Deploy web" checks NEO_SERVER_URL in a step before the build; this script checks it
# again before it deploys, because `just web deploy` can also be run by hand and never builds.
. "$(dirname -- "$0")/common.sh"

require_deployer_keys
# The site is built with the server's address in it; a site without one, or with an address that
# is not https://, would not reach the server.
case "${NEO_SERVER_URL:-}" in
    https://?*) ;;
    *)
        echo "NEO_SERVER_URL must be the server's address and start with https:// (got '${NEO_SERVER_URL:-}'). In GitHub Actions it is the repository variable NEO_SERVER_URL: the output ServerUrl of Deploy server." >&2
        exit 1
        ;;
esac
if [ "${1:-}" = --check ]; then
    exit 0
fi
require_cdk_app

SITE_DIR="$REPO_ROOT/apps/web/dist"
if [ ! -f "$SITE_DIR/index.html" ]; then
    echo "The built site is missing: apps/web/dist/index.html. Build the web version first." >&2
    exit 1
fi
NEO_WEB_ASSET=$SITE_DIR
export NEO_WEB_ASSET

cd "$AWS_DIR/app"
if pnpm exec cdk deploy "neo-$STAGE-web" --exclusively --require-approval never --change-set-name "neo-$STAGE-deploy"; then
    exit 0
else
    status=$?
fi
echo "If the stack neo-$STAGE-infra does not exist yet, run the workflow Infrastructure up first." >&2
exit "$status"
