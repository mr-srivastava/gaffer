# shellcheck shell=bash
# shellcheck disable=SC2034 # read by the scripts that source this
# What the last review in a worktree covered and said. The referee writes it,
# squads and the agent tests read it. It lives in the worktree's git folder, so
# it is never committed. Works with bash 3.2.

# git status of FOLDER, without the folder a coding tool creates for itself
dirty() { git -C "$1" status --porcelain | grep -v '^?? \.serena/' || true; }

# is_test PATH: does its name or folder mark it as a test?
is_test() {
  grep -qE '(^|/)(tests?|__tests__|e2e)/|[._-](test|spec)\.|(^|/)test_[^/]*$' <<<"$1"
}

# record_review COMMIT REVIEWER VERDICT BASE, in the project. COMMIT is HEAD as
# the review began, or uncommitted if there was more than HEAD to review. BASE is
# the commit the reviewed changes start from. VERDICT is none until there is one,
# then play-on, yellow or red. It replaces the file, so that an old verdict
# cannot stay behind in one that is read only.
record_review() {
  local file
  file="$(git rev-parse --git-path gaffer-review)"
  printf '%s %s %s %s\n' "$1" "$2" "$3" "$4" >"$file.new" && mv -f "$file.new" "$file"
}

# read_review FOLDER: sets review_commit, review_by, review_verdict and
# review_base. Fails if no review finished there.
read_review() {
  local file
  review_commit="" review_by="" review_verdict="" review_base=""
  file="$(git -C "$1" rev-parse --absolute-git-dir)/gaffer-review"
  [ -f "$file" ] || return 1
  read -r review_commit review_by review_verdict review_base <"$file" || return 1
  [ -n "$review_verdict" ] && [ "$review_verdict" != none ]
}
