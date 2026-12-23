#!/bin/bash
# Links this repo into your home folder. Works with bash 3.2.
# Usage: ./install.sh [--uninstall]
set -eu

REPO="$(cd "$(dirname "$0")" && pwd -P)"
SKILL_DIRS=("$HOME/.claude/skills" "$HOME/.agents/skills")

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

# Remove a link only if it points into this repo.
unlink_ours() {
  [ -L "$1" ] || return 0
  case "$(readlink "$1")" in
    "$REPO" | "$REPO"/set-pieces/*)
      rm "$1"
      echo "removed: $1"
      ;;
  esac
}

install() {
  link "$REPO" "$HOME/.gaffer"
  for skill in "$REPO"/set-pieces/*/; do
    skill="${skill%/}"
    [ -d "$skill" ] || continue
    for dir in "${SKILL_DIRS[@]}"; do
      link "$skill" "$dir/${skill##*/}"
    done
  done
}

uninstall() {
  unlink_ours "$HOME/.gaffer"
  for dir in "${SKILL_DIRS[@]}"; do
    for entry in "$dir"/*; do
      unlink_ours "$entry"
    done
  done
}

case "$#:${1:-}" in
  0:) install ;;
  1:--uninstall) uninstall ;;
  *)
    echo "usage: $0 [--uninstall]" >&2
    exit 2
    ;;
esac
