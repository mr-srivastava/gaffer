# shellcheck shell=bash
# shellcheck disable=SC2034 # python is read by the scripts that source this
# Which python3 gaffer runs. The first one on the PATH may not start: a pyenv
# shim cannot in a read-only sandbox. Works with bash 3.2.

# find_python: sets python to the first python3 that starts
find_python() {
  local candidate
  python=""
  while IFS= read -r candidate; do
    "$candidate" -I -c '' >/dev/null 2>&1 || continue
    python="$candidate"
    return 0
  done < <(type -a -P python3)
  return 1
}
