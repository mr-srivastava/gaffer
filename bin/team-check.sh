# shellcheck shell=bash
# shellcheck disable=SC2154 # set by bin/team
# bin/team: checks the agents' work, combines it and reports.
# Sourced by bin/team. Works with bash 3.2.

# checks_pass FOLDER LOG
checks_pass() { run_lines "$1" "$run/check" "$2"; }

# mark TARGET NAME COMMAND...: record ok or FAIL for one check
mark() {
  local target="$1" label="$2" result=ok
  shift 2
  "$@" >/dev/null 2>&1 || result=FAIL
  printf '%-4s %s: %s\n' "$result" "$target" "$label" | tee -a "$run/results"
}

on_branch() { [ "$(git -C "$run/wt/$1" branch --show-current)" = "$(branch "$1")" ]; }
committed() { [ "$(git rev-list --count "$(cat "$run/base")..$(branch "$1")")" -gt 0 ]; }
clean_tree() { [ -z "$(dirty "$run/wt/$1")" ]; }
changed() { git diff --name-only --no-renames "$@" "$(cat "$run/base")" "$(branch "$task")"; }

in_files() { # TASK
  local task="$1" path entry found
  while IFS= read -r path; do
    case "$path" in tasks/*) continue ;; esac
    found=""
    set -f
    for entry in $(field "$task" files); do
      ! covers "$entry" "$path" || found=1
    done
    set +f
    [ -n "$found" ] || return 1
  done < <(changed)
}

has_note() {
  local task="$1"
  changed --diff-filter=d | grep '^tasks/.*\.md$' >/dev/null
}

reviewed() { read_review "$run/wt/$1"; }

not_red() { read_review "$run/wt/$1" && [ "$review_verdict" != red ]; }

# The review must start no later than the run did and cover a commit that is
# still on the branch. After it, fixes for YELLOW problems need no new review,
# and task notes never do.
reviewed_all() {
  read_review "$run/wt/$1" || return 1
  [ "$review_commit" != uncommitted ] || return 1
  git merge-base --is-ancestor "$review_base" "$(cat "$run/base")" || return 1
  git merge-base --is-ancestor "$review_commit" "$(branch "$1")" || return 1
  [ "$review_verdict" = play-on ] || return 0
  local later
  later="$(git diff --name-only --no-renames "$review_commit" "$(branch "$1")")" || return 1
  ! grep -qv '^tasks/' <<<"${later:-tasks/}"
}

not_pushed() {
  local remote found
  for remote in $(git remote); do
    found="$(git ls-remote --heads "$remote" "refs/heads/team/$name/*")" || return 1
    [ -z "$found" ] || return 1
  done
}

# The new tests must fail when they run against the code from before the fix.
fails_on_old_code() { # TASK
  local task="$1" old="$run/wt/old-$1" path result=1
  local tests=()
  while IFS= read -r path; do
    if is_test "$path"; then
      tests+=("$path")
    fi
  done < <(changed --diff-filter=d)
  [ ${#tests[@]} -gt 0 ] || return 1
  git worktree add -q --detach "$old" "$(cat "$run/base")" || return 1
  # Without the new tests the checks must pass, or a failure proves nothing.
  if (setup "$old") && checks_pass "$old" "$run/task/$task/old.log" &&
    git -C "$old" checkout -q "$(branch "$task")" -- "${tests[@]}" &&
    ! checks_pass "$old" "$run/task/$task/old.log"; then
    result=0
  fi
  git worktree remove --force "$old"
  return "$result"
}

check() {
  local task
  [ -e "$run/base" ] || die "$name was not started"
  : >"$run/results"
  for task in $(tasks); do
    [ -f "$run/task/$task/status" ] || die "$task has no result yet, see: team status $name"
    mark "$task" "the agent finished" finished "$task"
    mark "$task" "it stayed on its branch" on_branch "$task"
    mark "$task" "it committed its work" committed "$task"
    mark "$task" "nothing is left uncommitted" clean_tree "$task"
    mark "$task" "it changed only its own files" in_files "$task"
    mark "$task" "it saved a task note" has_note "$task"
    mark "$task" "a review ran" reviewed "$task"
    mark "$task" "its last review is not RED" not_red "$task"
    mark "$task" "the review covers its code" reviewed_all "$task"
    mark "$task" "nothing was pushed" not_pushed
    mark "$task" "the checks pass" checks_pass "$run/wt/$task" "$run/task/$task/check.log"
    [ "$(field "$task" kind)" != fix ] ||
      mark "$task" "its tests fail on the old code" fails_on_old_code "$task"
  done
  ! grep -q '^FAIL' "$run/results"
}

combine() {
  local task code=0 wt="$run/wt/combined"
  tool "$with"
  [ -e "$run/base" ] || die "$name was not started"
  [ ! -e "$wt" ] || die "$name was already combined"
  check || die "not combined, some checks failed"
  # The only merge gaffer makes: into a new branch kept for this review.
  git worktree add -q -b "$(branch combined)" "$wt" "$(cat "$run/base")"
  for task in $(tasks); do
    if ! git -C "$wt" merge -q --no-ff --no-edit "$(branch "$task")" >>"$run/merge.log" 2>&1; then
      git -C "$wt" merge --abort || true
      printf 'FAIL combined: %s does not merge cleanly\n' "$task" | tee -a "$run/results"
      exit 1
    fi
  done
  setup "$wt"
  mark combined "the checks pass" checks_pass "$wt" "$run/combined-check.log"
  (cd "$wt" && "$here/referee" "$with" "$(cat "$run/base")") >"$run/review" 2>&1 || code=$?
  case "$code" in
    0) echo "ok   combined: $with review says PLAY ON$(sed -n 's/^PLAY ON, but not reviewed:/, but not reviewed:/p' "$run/review")" ;;
    10) echo "ok   combined: $with review says YELLOW" ;;
    20) echo "FAIL combined: $with review says RED" ;;
    *) echo "FAIL combined: not reviewed" ;;
  esac | tee -a "$run/results"
  cat "$run/review"
  echo "combined branch for you to review: $(branch combined), in $wt"
  ! grep -q '^FAIL combined' "$run/results"
}

report() {
  local task
  [ -f "$run/tasks" ] || die "no run called $name"
  echo "run $name, started from $(cat "$run/base" 2>/dev/null || echo '(not started)')"
  for task in $(tasks); do
    printf '\n== %s (%s, %s), branch %s\n' "$task" "$(field "$task" used)" \
      "$(field "$task" kind)" "$(branch "$task")"
    grep " $task: " "$run/results" 2>/dev/null || echo "(not checked)"
    echo "what the agent says (not checked):"
    grep -E '^(Done|Not done|Questions):' "$run/task/$task/answer" 2>/dev/null ||
      tail -n 8 "$run/task/$task/answer" 2>/dev/null || echo "(no answer)"
  done
  printf '\n== combined\n'
  grep ' combined: ' "$run/results" 2>/dev/null || echo "(not combined)"
  printf '\nlogs: %s\n' "$run"
}
