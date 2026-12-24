#!/bin/bash
# Removes the links that point into this repo. Works with bash 3.2.
# Usage: ./uninstall.sh
set -eu

REPO="$(cd "$(dirname "$0")" && pwd -P)"
# shellcheck source=bin/links.sh
. "$REPO/bin/links.sh"

# Remove a link only if it points into this repo.
unlink_ours() {
  ours "$1" || return 0
  rm "$1"
  echo "removed: $1"
}

[ $# -eq 0 ] || {
  echo "usage: $0" >&2
  exit 2
}

unlink_ours "$HOME/.gaffer"
for dir in "${SKILL_DIRS[@]}"; do
  for entry in "$dir"/*; do
    unlink_ours "$entry"
  done
done
