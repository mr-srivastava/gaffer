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
  # Not "git pull": when something else fetches at the same moment, it can see
  # two branches to merge and refuse.
  # Fetching that one branch by name fails if it has gone, without pruning
  # anything else.
  remote="$(git config "branch.$branch.remote")"
  ref="$(git config --get-all "branch.$branch.merge" | head -n 1)"
  { git fetch -q "$remote" "$ref" && git merge --ff-only -q '@{upstream}'; } || {
    echo "update: could not fast-forward $branch, nothing was relinked" >&2
    exit 1
  }
  echo "$branch: $before -> $(git rev-parse --short HEAD)"
  ./install.sh
  exit
}
