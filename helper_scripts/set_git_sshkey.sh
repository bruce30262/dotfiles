#!/usr/bin/env bash

# Usage: KEY_COMMENT="work laptop" KEY_FILE="$HOME/.ssh/work" ./set_git_sshkey.sh
# EMAIL is still accepted as a comment for existing callers.
set -e

CUR_DIR=$(dirname "$0")
KEY_FILE=${KEY_FILE:-"$HOME/.ssh/id_ed25519"}
KEY_COMMENT=${KEY_COMMENT:-${EMAIL:-}}
if [[ -z "$KEY_COMMENT" ]]; then
    KEY_COMMENT="key-$(od -An -N8 -tx1 /dev/urandom | tr -d '[:space:]')"
fi

"$CUR_DIR/gen_sshkey.sh" -C "$KEY_COMMENT" -f "$KEY_FILE"
eval "$(ssh-agent -s)"
ssh-add "$KEY_FILE"
