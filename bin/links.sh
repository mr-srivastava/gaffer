# shellcheck shell=bash
# The links gaffer makes in your home folder, shared by install.sh,
# uninstall.sh and doctor.sh. Source it after setting REPO. Works with bash 3.2.
# shellcheck source=bin/folders.sh
. "$REPO/bin/folders.sh"
# shellcheck source=bin/python.sh
. "$REPO/bin/python.sh"
SKILL_DIRS=("$(claude_folder)/skills" "$HOME/.agents/skills")

# wanted: one "destination<tab>source" line for each link there should be
wanted() {
  local skill dir
  printf '%s\t%s\n' "$HOME/.gaffer" "$REPO"
  for skill in "$REPO"/set-pieces/*/; do
    skill="${skill%/}"
    [ -f "$skill/SKILL.md" ] || continue
    for dir in "${SKILL_DIRS[@]}"; do
      printf '%s\t%s\n' "$dir/${skill##*/}" "$skill"
    done
  done
}

# installed: does ~/.gaffer lead to this repo, as a link or as the clone itself?
installed() { [ "$(cd "$HOME/.gaffer" 2>/dev/null && pwd -P)" = "$REPO" ]; }

# ours PATH: is it a link that points into this repo?
ours() {
  [ -L "$1" ] || return 1
  case "$(readlink "$1")" in
    "$REPO" | "$REPO"/set-pieces/*) return 0 ;;
  esac
  return 1
}

# stale: our links whose workflow is gone, for example after a rename
stale() {
  local dir entry
  for dir in "${SKILL_DIRS[@]}"; do
    for entry in "$dir"/*; do
      if ours "$entry" && [ ! -f "$(readlink "$entry")/SKILL.md" ]; then
        echo "$entry"
      fi
    done
  done
}
