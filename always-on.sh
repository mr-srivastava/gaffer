#!/bin/bash
# Loads gaffer's rules in sessions that run no workflow. Works with bash 3.2.
# Usage: ./always-on.sh
set -eu

REPO="$(cd "$(dirname "$0")" && pwd -P)"

[ $# -eq 0 ] || {
  echo "usage: $0 (to turn it off, run always-off.sh)" >&2
  exit 2
}
# shellcheck source=bin/links.sh
. "$REPO/bin/links.sh"
find_python || { echo "always-on: no python3 that runs was found" >&2; exit 1; }
installed || {
  echo "always-on: run install.sh first" >&2
  exit 1
}

"$python" -I "$REPO/lib/always.py" on
echo "New sessions now load your rules and gaffer's default opinions, including"
echo "a failing test before a bug fix and a second-agent review of larger changes."
echo "Override one by name in $REPO/tactical-tweaks.md, or run always-off.sh."
