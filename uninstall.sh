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

# The hooks run through ~/.gaffer, so they must not outlive it.
if ours "$HOME/.gaffer"; then
  if command -v python3 >/dev/null && [ -f "$REPO/lib/always.py" ]; then
    # Removing the link now would leave hooks that fail in every session.
    python3 -I "$REPO/lib/always.py" off || {
      echo "uninstall: fix the files named above and run it again" >&2
      exit 1
    }
  elif grep -qs -e 'bin/rules plain' -e 'GAFFER_START' \
    "${CLAUDE_CONFIG_DIR:-$HOME/.claude}/settings.json" "${CODEX_HOME:-$HOME/.codex}/AGENTS.md"; then
    echo "uninstall: python3 is needed to turn off the rules that always-on added," >&2
    echo "uninstall: or remove the hooks and the gaffer section by hand, then run it again" >&2
    exit 1
  fi
fi
unlink_ours "$HOME/.gaffer"
for dir in "${SKILL_DIRS[@]}"; do
  for entry in "$dir"/*; do
    unlink_ours "$entry"
  done
done
