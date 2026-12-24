#!/bin/bash
# Loads gaffer's rules in sessions that run no workflow. Works with bash 3.2.
# Usage: ./always-on.sh
set -eu

REPO="$(cd "$(dirname "$0")" && pwd -P)"

[ $# -eq 0 ] || {
  echo "usage: $0 (to turn it off, run always-off.sh)" >&2
  exit 2
}
command -v python3 >/dev/null || { echo "always-on: python3 is not installed" >&2; exit 1; }
# shellcheck source=bin/links.sh
. "$REPO/bin/links.sh"
installed || {
  echo "always-on: run install.sh first" >&2
  exit 1
}

python3 -I "$REPO/lib/always.py" on
echo "New sessions now load your rules and gaffer's default opinions, including"
echo "a failing test before a bug fix and a second-agent review of larger changes."
echo "Override one by name in $REPO/tactical-tweaks.md, or run always-off.sh."
