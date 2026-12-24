# shellcheck shell=bash
# shellcheck disable=SC2034 # used by the scripts that source this
# How gaffer runs another agent, shared by referee, team and the agent tests.
# Works with bash 3.2.

# shellcheck source=bin/python.sh
. "$(dirname "${BASH_SOURCE[0]}")/python.sh"

# Put before every agent gaffer starts, claude or codex: it must not join the
# session that runs it, nor load the rules meant for plain sessions.
as_agent=(env -u CLAUDECODE -u CLAUDE_CODE_SIMPLE -u CLAUDE_CODE_ENTRYPOINT
  -u CLAUDE_CODE_SESSION_ID -u CLAUDE_CODE_CHILD_SESSION
  -u CLAUDE_CODE_MESSAGING_SOCKET -u CLAUDE_CODE_MESSAGING_TOKEN GAFFER_NO_PLAIN=1)

# skill_call AGENT NAME: how that agent is asked to run a skill
skill_call() {
  local prefix="/"
  [ "$1" = claude ] || prefix='$'
  printf '%s%s' "$prefix" "$2"
}

# time_limit SECONDS: sets limit to the command prefix, or to nothing
time_limit() {
  local cmd
  limit=()
  for cmd in timeout gtimeout; do
    command -v "$cmd" >/dev/null || continue
    limit=("$cmd" -k 10 "$1")
    break
  done
}

# claude_result LOG [FIELD]: prints the answer in a stream-json log, or another
# field of its result
claude_result() {
  find_python || return 1
  "$python" -I -c 'import json, sys
for line in open(sys.argv[1]):
    if line.startswith("{"):
        event = json.loads(line)
        if event.get("type") == "result":
            print(event.get(sys.argv[2], ""))' "$1" "${2:-result}"
}
