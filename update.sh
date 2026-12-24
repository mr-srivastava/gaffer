#!/bin/bash
# Pulls the newest version of the branch you are on, then links it.
# Works with bash 3.2.
# Usage: ./update.sh
set -eu

# Braces make bash read the whole script before the pull can change this file.
{
  [ $# -eq 0 ] || {
    echo "usage: $0" >&2
    exit 2
  }
  cd "$(dirname "$0")"
  branch="$(git symbolic-ref -q --short HEAD)" || {
    echo "update: not on a branch, check one out first" >&2
    exit 1
  }
  git rev-parse -q --verify '@{upstream}' >/dev/null 2>&1 || {
    echo "update: $branch has nothing to pull from, nothing was changed" >&2
    echo "update: switch to your main branch first (git checkout main)," >&2
    echo "update: or run install.sh to link this branch as it is" >&2
    exit 1
  }
  before="$(git rev-parse --short HEAD)"
  git pull --ff-only -q || {
    echo "update: could not fast-forward $branch, nothing was relinked" >&2
    exit 1
  }
  echo "$branch: $before -> $(git rev-parse --short HEAD)"
  ./install.sh
  exit
}
