#!/bin/sh
# Admin gives the deployer a new access key and prints it once. The old key is deleted
# only after the owner answers yes: the new one is saved in GitHub. Run again, it finishes
# a rotation that was left with two keys.
. "$(dirname -- "$0")/common.sh"

keys=$(deployer_keys)
# shellcheck disable=SC2086
set -- $keys
if [ "$#" -eq 0 ]; then
    echo "The deployer $DEPLOYER_USER has no key to replace. Run: just aws deployer-up" >&2
    exit 1
fi

# Two keys: a rotation was left unfinished. Create nothing; delete the older key on yes.
if [ "$#" -ge 2 ]; then
    older=$1
    newer=$2
    echo "The deployer $DEPLOYER_USER has two keys: $older, the older, and $newer, the newer."
    printf 'Is the newer key, %s, saved in GitHub? Type yes to delete the older one, %s: ' "$newer" "$older"
    answer=
    read -r answer || true
    if [ "$answer" != yes ]; then
        echo "Nothing was changed. Once $newer is saved in GitHub, run: just aws deployer-rotate" >&2
        exit 1
    fi
    aws iam delete-access-key --user-name "$DEPLOYER_USER" --access-key-id "$older"
    echo "The older key $older is deleted."
    exit 0
fi

old_key=$1
create_deployer_key

printf 'Is the new key saved in GitHub? Type yes to delete the old one: '
answer=
read -r answer || true
if [ "$answer" = yes ]; then
    aws iam delete-access-key --user-name "$DEPLOYER_USER" --access-key-id "$old_key"
    echo "The old key $old_key is deleted."
else
    echo "Both keys are kept. Once the new key is saved in GitHub, run just aws deployer-rotate"
    echo "again: it deletes the old key, $old_key."
fi
