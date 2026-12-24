#!/bin/bash
# Links this repo into your home folder, and removes links to workflows that no
# longer exist. Safe to run again. Works with bash 3.2.
# Usage: ./install.sh
set -eu

REPO="$(cd "$(dirname "$0")" && pwd -P)"
# shellcheck source=bin/links.sh
. "$REPO/bin/links.sh"

warn() { echo "warning: $*" >&2; }

# link SOURCE DESTINATION
link() {
  if [ -L "$2" ] && [ "$(readlink "$2")" = "$1" ]; then
    echo "already linked: $2"
  elif [ -e "$2" ] || [ -L "$2" ]; then
    # The repo may have been cloned straight into the destination.
    if [ ! -L "$2" ] && [ -d "$2" ] && [ "$(cd "$2" && pwd -P)" = "$1" ]; then
      echo "already in place: $2"
    else
      warn "$2 already exists, skipped"
    fi
  elif mkdir -p "$(dirname "$2")" && ln -s "$1" "$2"; then
    echo "linked: $2"
  else
    warn "could not link $2, skipped"
  fi
}

[ $# -eq 0 ] || {
  echo "usage: $0 (to remove the links, run uninstall.sh)" >&2
  exit 2
}

while IFS= read -r entry; do
  [ -z "$entry" ] || { rm "$entry" && echo "removed old link: $entry"; }
done < <(stale)
while IFS="$(printf '\t')" read -r destination source; do
  link "$source" "$destination"
done < <(wanted)
