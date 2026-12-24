# shellcheck shell=bash
# shellcheck disable=SC2034 # read by the scripts that source this
# What the last review in a worktree covered and said. The referee writes it,
# squads and the agent tests read it. It lives in the worktree's git folder, so
# it is never committed. Works with bash 3.2.

# record_review COMMIT REVIEWER VERDICT, in the project. COMMIT is HEAD as the
# review began. VERDICT is none until there is one, then play-on, yellow or red.
record_review() {
  local file
  file="$(git rev-parse --git-path gaffer-review)"
  printf '%s %s %s\n' "$1" "$2" "$3" >"$file" ||
    echo "referee: could not record the review" >&2
}

# read_review FOLDER: sets review_commit, review_by and review_verdict. Fails if
# no review finished there.
read_review() {
  local file
  review_commit="" review_by="" review_verdict=""
  file="$(git -C "$1" rev-parse --absolute-git-dir)/gaffer-review"
  [ -f "$file" ] || return 1
  read -r review_commit review_by review_verdict <"$file" || return 1
  [ -n "$review_verdict" ] && [ "$review_verdict" != none ]
}
