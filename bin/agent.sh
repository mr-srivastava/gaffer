# shellcheck shell=bash
# shellcheck disable=SC2034 # used by the scripts that source this
# How gaffer runs another agent, shared by referee, team and the agent tests.
# Works with bash 3.2.

# Put before a claude command, so that it does not join the session that runs it.
outside_session=(env -u CLAUDECODE -u CLAUDE_CODE_SIMPLE -u CLAUDE_CODE_ENTRYPOINT
  -u CLAUDE_CODE_SESSION_ID -u CLAUDE_CODE_CHILD_SESSION
  -u CLAUDE_CODE_MESSAGING_SOCKET -u CLAUDE_CODE_MESSAGING_TOKEN GAFFER_NO_PLAIN=1)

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

# claude_result LOG: prints the answer in a stream-json log
claude_result() {
  python3 -I -c 'import json, sys
for line in open(sys.argv[1]):
    if line.startswith("{"):
        event = json.loads(line)
        if event.get("type") == "result":
            print(event.get("result", ""))' "$1"
}
