# shellcheck shell=bash
# shellcheck disable=SC2154 # set by bin/team
# bin/team: starts, resumes, watches and cleans up agents.
# Sourced by bin/team. Works with bash 3.2.

request() { # TASK AGENT
  cat <<EOF
$(skill_call "$2" gaf-attack) $(field "$1" "do")

gaf-squad runs you as one of several agents working at the same time, each in
its own worktree, and sets the following.
Change only these files and folders: $(field "$1" files)
You may also add your task note in tasks/.
This worktree is already on the branch $(branch "$1"). Stay on it and do not
create another. Use $(cat "$run/base") as the base branch for the review.
You cannot ask questions while you run. If you need an answer, stop and write
the question.
Before you finish, run each of these checks and fix what fails in your files:
$(cat "$run/check")
End with three lines that start with "Done:", "Not done:" and "Questions:".
EOF
  if [ -f "$run/task/$1/resumed" ]; then
    echo "An earlier run of you stopped before it finished. The commits and"
    echo "uncommitted changes in this worktree are left over from it: check them"
    echo "and continue from them. Have the whole branch reviewed before you finish."
  fi
  if [ "$2" = codex ] && [ -f "$run/send-to-claude" ]; then
    echo "I allow this project's changes to be sent to Claude for review."
  fi
}

# planned_commands: each setup and check line, and each command in a line that
# joins several, because Claude matches those one at a time
planned_commands() {
  cat "$run/setup" "$run/check" |
    awk '{ print; n = split($0, part, /&&|[|][|]|[;|]/); if (n > 1) for (i = 1; i <= n; i++) print part[i] }' |
    sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//' -e '/^$/d'
}

# worker TASK AGENT, run inside the task's worktree
worker() {
  local task="$1" agent="$2" out="$run/task/$1" status=0 line allow limit=() agent_pid
  time_limit "${TEAM_TIMEOUT:-3600}"
  if [ "$agent" = claude ]; then
    allow=("Edit" "Write" "Bash(git:*)" "Bash(mkdir:*)" "Bash(date:*)"
      "Bash(~/.gaffer/bin/rules:*)" "Bash(~/.gaffer/bin/referee:*)")
    # The commands the user approved in the plan.
    while IFS= read -r line; do allow+=("Bash($line:*)"); done < <(planned_commands)
    while IFS= read -r line; do allow+=("$line"); done <"$run/allow"
    ${limit[@]+"${limit[@]}"} "${as_agent[@]}" \
      claude -p "$(request "$task" claude)" --output-format stream-json --verbose \
      --no-session-persistence --permission-mode default \
      --allowedTools "${allow[@]}" </dev/null >"$out/log" 2>&1 &
    agent_pid=$!
  else
    ${limit[@]+"${limit[@]}"} "${as_agent[@]}" codex exec --ephemeral --approve-for-me -o "$out/answer" \
      "$(request "$task" codex)" </dev/null >"$out/log" 2>&1 &
    agent_pid=$!
  fi
  # Kept so that status and resume can tell whether the agent is still running.
  echo "$agent_pid" >"$out/pid"
  trap 'kill "$agent_pid" 2>/dev/null; exit 130' TERM INT HUP
  wait "$agent_pid" || status=$?
  if [ "$agent" = claude ]; then
    # A stopped agent can leave half a line. Keep the exit code it stopped with.
    claude_result "$out/log" >"$out/answer" || [ "$status" -ne 0 ] || status=1
  fi
  echo "$status" >"$out/status"
  echo "$task ($agent) stopped with exit code $status"
}

start() {
  local task agent
  [ -f "$run/tasks" ] || die "no plan called $name, run: team plan $name"
  [ ! -e "$run/base" ] || die "$name was already started, see: team status $name"
  tool "$with"
  [ -z "$(dirty "$top")" ] || die "there are uncommitted changes"
  for task in $(tasks); do
    agent="$(field "$task" agent)"
    tool "${agent:-$with}"
  done
  git rev-parse HEAD >"$run/base"
  echo "$$" >"$run/pid"
  # shellcheck disable=SC2046 # task names hold no spaces
  run_agents $(tasks)
}

# prepare TASK: its worktree and branch, set up once
prepare() {
  local wt="$run/wt/$1"
  if [ ! -d "$wt" ]; then
    rm -f "$run/task/$1/ready"
    git worktree prune
    if git rev-parse -q --verify "refs/heads/$(branch "$1")" >/dev/null; then
      git worktree add -q "$wt" "$(branch "$1")"
    else
      git worktree add -q -b "$(branch "$1")" "$wt" "$(cat "$run/base")"
    fi
  fi
  [ ! -f "$run/task/$1/ready" ] || return 0
  setup "$wt"
  [ -z "$(dirty "$wt")" ] || die "setup left changes in the worktree of $1"
  : >"$run/task/$1/ready"
}

# run_agents TASK...
run_agents() {
  local task agent
  for task in "$@"; do
    prepare "$task"
  done
  trap 'kill $(jobs -p) 2>/dev/null || true' INT TERM HUP
  for task in "$@"; do
    agent="$(field "$task" agent)"
    echo "starting $task (${agent:-$with})"
    echo "${agent:-$with}" >"$run/task/$task/used"
    (cd "$run/wt/$task" && worker "$task" "${agent:-$with}") &
  done
  wait
  rm -f "$run/pid"
  echo "all agents have stopped. Next: team check $name"
}

alive() { # FILE holding a process id
  local pid
  pid="$(cat "$1" 2>/dev/null)" && [ -n "$pid" ] && kill -0 "$pid" 2>/dev/null
}

# state TASK
state() {
  if [ -f "$run/task/$1/status" ]; then
    if finished "$1"; then
      echo "finished"
    else
      echo "failed with exit code $(cat "$run/task/$1/status")"
    fi
  elif alive "$run/pid" || alive "$run/task/$1/pid"; then
    echo "running"
  elif [ -f "$run/task/$1/used" ]; then
    echo "interrupted"
  else
    echo "not started"
  fi
}

status() {
  local task wt commits changes
  [ -f "$run/tasks" ] || die "no plan called $name"
  [ -f "$run/base" ] || { echo "$name was planned and not started"; return 0; }
  for task in $(tasks); do
    wt="$run/wt/$task"
    commits="$(git rev-list --count "$(cat "$run/base")..$(branch "$task")" 2>/dev/null || echo 0)"
    changes="no worktree"
    if [ -d "$wt" ]; then
      changes=no
      [ -z "$(dirty "$wt")" ] || changes=yes
    fi
    printf '%s: %s\n  branch %s, commits: %s, uncommitted changes: %s\n' \
      "$task" "$(state "$task")" "$(branch "$task")" "$commits" "$changes"
    [ ! -f "$run/task/$task/log" ] || echo "  log: $run/task/$task/log"
  done
}

resume() {
  local task agent todo=()
  [ -e "$run/base" ] || die "$name was not started"
  [ ! -e "$run/wt/combined" ] || die "$name was already combined"
  tool "$with"
  for task in $(tasks); do
    case "$(state "$task")" in
      finished) ;;
      running) die "$task is still running" ;;
      *) todo+=("$task") ;;
    esac
  done
  [ ${#todo[@]} -gt 0 ] || die "every agent finished, nothing to resume"
  for task in "${todo[@]}"; do
    agent="$(field "$task" agent)"
    tool "${agent:-$with}"
  done
  echo "$$" >"$run/pid"
  rm -f "$run/results"
  for task in "${todo[@]}"; do
    [ ! -f "$run/task/$task/used" ] || : >"$run/task/$task/resumed"
    [ ! -f "$run/task/$task/log" ] || mv "$run/task/$task/log" "$run/task/$task/log.before"
    rm -f "$run/task/$task/status" "$run/task/$task/answer" "$run/task/$task/pid"
  done
  run_agents "${todo[@]}"
}

clean() {
  local wt
  for wt in "$run"/wt/*; do
    [ ! -d "$wt" ] || git worktree remove "$wt" || echo "kept, it has changes: $wt" >&2
  done
}
