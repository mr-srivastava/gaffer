#!/bin/bash
# Stops loading gaffer's rules in plain sessions. Works with bash 3.2.
# Usage: ./always-off.sh
set -eu

REPO="$(cd "$(dirname "$0")" && pwd -P)"

[ $# -eq 0 ] || {
  echo "usage: $0" >&2
  exit 2
}
command -v python3 >/dev/null || { echo "always-off: python3 is not installed" >&2; exit 1; }

python3 -I "$REPO/lib/always.py" off
echo "Plain sessions no longer load gaffer's rules."
