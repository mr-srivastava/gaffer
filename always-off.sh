#!/bin/bash
# Stops loading gaffer's rules in plain sessions. Works with bash 3.2.
# Usage: ./always-off.sh
set -eu

REPO="$(cd "$(dirname "$0")" && pwd -P)"

[ $# -eq 0 ] || {
  echo "usage: $0" >&2
  exit 2
}
# shellcheck source=bin/python.sh
. "$REPO/bin/python.sh"
find_python || { echo "always-off: no python3 that runs was found" >&2; exit 1; }

"$python" -I "$REPO/lib/always.py" off
echo "Plain sessions no longer load gaffer's rules."
