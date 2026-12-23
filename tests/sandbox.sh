#!/bin/bash
# Checks that the referee's Codex read limits hold on this machine. Needs codex
# installed. It does not sign in or call a model, so it costs nothing.
set -u

REPO="$(cd "$(dirname "$0")/.." && pwd -P)"
# shellcheck source=bin/codex-profile
. "$REPO/bin/codex-profile"

command -v codex >/dev/null || { echo "skip: codex is not installed"; exit 0; }
link="$(command -v codex)"
program="$(readlink -f "$link")"

# The same kind of folder the referee uses. Nothing here goes under /tmp
# except the file that must not be readable.
if ! base="$(getconf DARWIN_USER_TEMP_DIR 2>/dev/null)"; then
  base="${XDG_CACHE_HOME:-$HOME/.cache}/gaffer"
  mkdir -p "$base"
fi
copy="$(mktemp -d "${base%/}/sandbox.XXXXXX")"
copy="$(cd "$copy" && pwd -P)"
beside="$copy.outside"
under_tmp="$(mktemp /tmp/gaffer-outside.XXXXXX)"
trap 'rm -rf "$copy" "$beside" "$under_tmp"' EXIT
echo inside >"$copy/inside.txt"
echo outside >"$beside"
echo outside >"$under_tmp"

# Runs a shell command under the referee's profile and prints its output.
boxed() {
  codex sandbox -C "$copy" \
    -c 'default_permissions="referee"' \
    -c "permissions.referee.filesystem=$(codex_filesystem "$link" "$program")" \
    -c 'permissions.referee.network.enabled=false' \
    -P referee -- /bin/sh -c "$1" 2>&1 | cat
}

failed=0
check() {
  if [ "$2" = yes ]; then
    echo "ok   $1"
  else
    echo "FAIL $1"
    failed=1
  fi
}
blocked() { if [ "$(boxed "$1" | grep -cx outside)" -eq 0 ]; then echo yes; else echo no; fi; }

seen="$(boxed 'cat inside.txt')"
if [ "$seen" = inside ]; then
  check "the copy can be read" yes
else
  echo "$seen"
  check "the copy can be read" no
fi
check "a file beside the copy cannot be read" "$(blocked "cat '$beside'")"
check "a file under /tmp cannot be read" "$(blocked "cat '$under_tmp'")"
boxed 'echo x > made.txt' >/dev/null
check "nothing can be written" "$([ -e "$copy/made.txt" ] && echo no || echo yes)"
check "codex can restart itself" \
  "$(boxed "'$(codex_native "$program")' --version" | grep -q '^codex' && echo yes || echo no)"

exit "$failed"
