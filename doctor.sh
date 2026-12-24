#!/bin/bash
# Checks the links and the tools gaffer uses. Changes nothing. Exits 1 if
# something needs fixing. Works with bash 3.2.
# Usage: ./doctor.sh
set -eu

REPO="$(cd "$(dirname "$0")" && pwd -P)"
# shellcheck source=bin/links.sh
. "$REPO/bin/links.sh"

[ $# -eq 0 ] || {
  echo "usage: $0" >&2
  exit 2
}

failed=0
problem() {
  echo "FIX   $*"
  failed=1
}

while IFS="$(printf '\t')" read -r destination source; do
  if [ -d "$destination" ] && [ "$(cd "$destination" && pwd -P)" = "$source" ]; then
    echo "ok    $destination"
  elif [ -L "$destination" ]; then
    problem "$destination points to $(readlink "$destination"), remove it and run install.sh"
  elif [ -e "$destination" ]; then
    problem "$destination is taken by something else"
  else
    problem "$destination is missing, run install.sh"
  fi
done < <(wanted)
while IFS= read -r entry; do
  [ -z "$entry" ] || problem "$entry is an old link, run install.sh"
done < <(stale)

if command -v python3 >/dev/null && [ -f "$REPO/lib/always.py" ]; then
  python3 -I "$REPO/lib/always.py" status || failed=1
fi

command -v git >/dev/null || problem "git is not installed"
if ! command -v claude >/dev/null && ! command -v codex >/dev/null; then
  problem "neither claude nor codex is installed"
fi
for tool in claude codex; do
  command -v "$tool" >/dev/null || echo "note  $tool is not installed, so reviews are not independent"
done
command -v python3 >/dev/null ||
  echo "note  no python3, so gaf-profile, gaf-report and squads cannot run"
command -v timeout >/dev/null || command -v gtimeout >/dev/null ||
  echo "note  no timeout command, so reviews and squad agents have no time limit"
command -v gitleaks >/dev/null || command -v betterleaks >/dev/null ||
  echo "note  no secret scanner, so only the built-in checks run before a review"

exit "$failed"
