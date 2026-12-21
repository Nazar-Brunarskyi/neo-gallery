#!/bin/sh
# Admin gives the deployer a new access key and prints it once. The old key is deleted
# only after the owner answers yes: the new one is saved in GitHub. Run again, it finishes
# a rotation that was left with two keys.
. "$(dirname -- "$0")/common.sh"

keys=$(deployer_keys)
# shellcheck disable=SC2086
set -- $keys
if [ "$#" -eq 0 ]; then
    echo "The deployer $DEPLOYER_USER has no key to replace. Run: just aws deployer-create" >&2
    exit 1
fi

# Two keys: a rotation was left unfinished. Create nothing. yes deletes the older key,
# because the newer one is in GitHub; lost deletes the newer key, which was never saved.
if [ "$#" -ge 2 ]; then
    older=$1
    newer=$2
    echo "The deployer $DEPLOYER_USER has two keys: $older, the older, and $newer, the newer."
    printf 'Is the newer key, %s, saved in GitHub? Type yes to delete the older one, %s, or lost to delete the newer one, %s: ' \
        "$newer" "$older" "$newer"
    answer=
    read -r answer || true
    case "$answer" in
        yes) doomed=$older ;;
        lost) doomed=$newer ;;
        *)
            echo "Nothing was changed. Once $newer is saved in GitHub, run: just aws deployer-rotate" >&2
            exit 1
            ;;
    esac
    aws iam delete-access-key --user-name "$DEPLOYER_USER" --access-key-id "$doomed"
    echo "The key $doomed is deleted."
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
