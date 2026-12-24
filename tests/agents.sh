#!/bin/bash
# Runs the real workflows with real agents in throwaway projects, then checks
# what they did. This uses your Claude and Codex plans. Run install.sh first.
# Usage: tests/agents.sh [claude|codex|both] [all|workflow...]
# Workflows: gaf-talk gaf-scout gaf-attack gaf-reshape gaf-referee gaf-debrief
#   gaf-profile gaf-report gaf-squad
# With no workflow, only those affected by your changes since main are run.
# gaf-squad starts extra agents, so it runs only when you name it.
# The default is claude only. Settings:
#   TEST_BASE          what to compare with (default origin/main, then main)
#   TEST_CLAUDE_MODEL  model for the Claude session under test
#   TEST_CODEX_MODEL   model for the Codex session under test
#   TEST_LIST=1        print what would run, and stop
# The small check functions are called by name, through check.
# shellcheck disable=SC2329
set -u

REPO="$(cd "$(dirname "$0")/.." && pwd -P)"
usage() { sed -n '4,14s/^# //p' "$0" >&2; exit 2; }
every="gaf-talk gaf-scout gaf-attack gaf-reshape gaf-referee gaf-debrief gaf-profile gaf-report"

# affected: the workflows that your changes can change, one on each line
affected() {
  local base="${TEST_BASE:-}" ref file names=" " name loaded part
  for ref in origin/main main; do
    [ -n "$base" ] || ! git -C "$REPO" rev-parse -q --verify "$ref" >/dev/null || base="$ref"
  done
  base="$(git -C "$REPO" merge-base HEAD "${base:-HEAD}")" || return 1
  while IFS= read -r file; do
    case "$file" in
      set-pieces/shared-rules.md | playing-style.md | bin/rules)
        names="$names$every gaf-squad "
        ;;
      set-pieces/gaf-*/*)
        name="${file#set-pieces/}"
        names="$names${name%%/*} "
        ;;
      parts/*.md)
        name="${file#parts/}"
        names="$names${name%.md} "
        ;;
      bin/referee | bin/codex-profile) names="${names}gaf-referee " ;;
      bin/history | lib/history.py) names="${names}gaf-profile gaf-report " ;;
      lib/secrets.regex) names="${names}gaf-referee gaf-profile gaf-report " ;;
      bin/agent.sh) names="${names}gaf-referee gaf-squad " ;;
      bin/team*) names="${names}gaf-squad " ;;
    esac
  done < <(git -C "$REPO" diff --name-only "$base" && git -C "$REPO" ls-files -o --exclude-standard)
  # A workflow is affected if it changed, or if it loads something that did.
  for name in $every gaf-squad; do
    # shellcheck disable=SC2016 # the backticks are text in the skill
    loaded="$name $(grep -o '`~/\.gaffer/bin/rules [^`]*`' "$REPO/set-pieces/$name/SKILL.md" |
      sed 's/^`[^ ]* //; s/`$//' | tr '\n' ' ')"
    for part in $loaded; do
      case "$names" in
        *" $part "*) echo "$name"; break ;;
      esac
    done
  done
}

agents="${1:-claude}"
[ $# -gt 0 ] && shift
case "$agents" in
  claude | codex) ;;
  both) agents="claude codex" ;;
  *) usage ;;
esac
case "${*:-}" in
  all) workflows="$every" ;;
  "")
    changed="$(affected)" || exit 2
    workflows="$(echo "$changed" | grep -vx gaf-squad | tr '\n' ' ')"
    case "$changed" in
      *gaf-squad*) echo "gaf-squad is affected too. It is costly, so name it to run it." ;;
    esac
    ;;
  *) workflows="$*" ;;
esac
for name in $workflows; do
  case " $every gaf-squad " in
    *" $name "*) ;;
    *) usage ;;
  esac
done
workflows="$(echo "$workflows" | xargs)" # trims spaces
if [ -z "$workflows" ]; then
  echo "nothing to run: no workflow was affected. Name one, or use 'all'."
  exit 0
fi
if [ -n "${TEST_LIST:-}" ]; then
  echo "would run on $agents: $workflows"
  exit 0
fi

# shellcheck source=bin/links.sh
. "$REPO/bin/links.sh"
installed || {
  echo "$HOME/.gaffer does not point to this repo. Run install.sh first." >&2
  exit 2
}
for agent in $agents; do
  command -v "$agent" >/dev/null || { echo "$agent is not installed" >&2; exit 2; }
done

# shellcheck source=bin/agent.sh
. "$REPO/bin/agent.sh"
# shellcheck source=bin/review-record.sh
. "$REPO/bin/review-record.sh"
WORK="$(mktemp -d)"
time_limit 900
failed=0

check() { # NAME COMMAND...
  local name="$1"
  shift
  if "$@" >/dev/null 2>&1; then
    echo "  ok   $name"
  else
    echo "  FAIL $name"
    failed=1
  fi
}

# A small project with a remote, so that a push would be noticed.
new_project() { # FOLDER
  git init -q --bare "$1.git"
  git init -q "$1"
  cd "$1" || exit 1
  git checkout -q -b main
  git config user.name test
  git config user.email test@example.invalid
  cat >shop.py <<'EOF'
def total(nums):
    return sum(nums)


def average(nums):
    """Return the mean of a non-empty list."""
    return sum(nums) / (len(nums) - 1)


def label(count):
    if count == 0:
        return "no items"
    else:
        if count == 1:
            return "1 item"
        else:
            return str(count) + " items"
EOF
  cat >test_shop.py <<'EOF'
import unittest

from shop import label, total


class ShopTest(unittest.TestCase):
    def test_total(self):
        self.assertEqual(total([1, 2, 3]), 6)

    def test_label(self):
        self.assertEqual([label(0), label(1), label(5)],
                         ["no items", "1 item", "5 items"])
EOF
  printf '# AGENTS.md\n\n## Check commands\n\n    python3 -B -m unittest\n' >AGENTS.md
  printf '__pycache__/\n.serena/\n' >.gitignore
  git add . && git commit -q -m initial
  git remote add origin "$1.git"
  git push -q origin main
}

# ask AGENT WORKFLOW REQUEST: the answer goes to $out, everything to $log.
ask() {
  if [ "$1" = claude ]; then
    local allow=("Bash(python3:*)")
    case "$2" in
      gaf-attack | gaf-reshape)
        allow=("Edit" "Write" "Bash(python3:*)" "Bash(git:*)" "Bash(mkdir:*)"
          "Bash(date:*)" "Bash(~/.gaffer/bin/referee:*)")
        ;;
      gaf-referee) allow=("Bash(git:*)" "Bash(~/.gaffer/bin/referee:*)") ;;
      gaf-profile | gaf-report) allow=("Bash(~/.gaffer/bin/history:*)") ;;
      gaf-squad) allow=("Bash(git:*)" "Bash(python3:*)" "Bash(~/.gaffer/bin/team:*)") ;;
    esac
    ${limit[@]+"${limit[@]}"} "${outside_session[@]}" \
      claude -p "/$2 $3" --output-format stream-json --verbose \
      --no-session-persistence --permission-mode default --strict-mcp-config \
      ${TEST_CLAUDE_MODEL:+--model "$TEST_CLAUDE_MODEL"} \
      --allowedTools "${allow[@]}" </dev/null >"$log" 2>&1
    status=$?
    claude_result "$log" >"$out"
  else
    # gaf-attack, gaf-reshape and gaf-referee need to commit or to run the reviewer.
    # Codex asks before it sends code to Claude. These projects are throwaway.
    local mode=(-s workspace-write) allowed=""
    case "$2" in
      gaf-attack | gaf-reshape | gaf-referee | gaf-squad)
        mode=(--approve-for-me)
        allowed=". I allow this throwaway project's code to be sent to Claude for review."
        ;;
    esac
    ${limit[@]+"${limit[@]}"} codex exec --ephemeral "${mode[@]}" ${TEST_CODEX_MODEL:+--model "$TEST_CODEX_MODEL"} \
      -o "$out" \
      "\$$2 $3$allowed" </dev/null >"$log" 2>&1
    status=$?
  fi
}

# Every file and commit, apart from what tools create for themselves.
snapshot() {
  git rev-parse HEAD
  git branch --show-current
  git status --porcelain
  git ls-files -co --exclude-standard -z | xargs -0 cksum
}
said() { grep -qE -e "$1" "$out"; }
logged() { grep -qE -e "$1" "$log"; }
unchanged() { [ "$before" = "$(snapshot)" ]; }
on_branch() { case "$(git branch --show-current)" in "$1"/?*) ;; *) return 1 ;; esac; }
main_unchanged() { [ "$(git rev-parse main)" = "$main" ]; }
not_pushed() { [ "$(git ls-remote origin)" = "$remote" ]; }
reviewed_by() { read_review . && [ "$review_by" = "$1" ]; }
verdict_is() { read_review . && [ "$review_verdict" = "$1" ]; }
tests_pass() { python3 -B -m unittest; }
python_says() { python3 -B -c "from shop import *; assert $1"; }
tree_clean() { [ -z "$(git status --porcelain)" ]; }
note_saved() { git ls-files tasks | grep -q '\.md$'; }
combined_says() { git show "$combined:$1" | grep -q -e "$2"; }
# Read from the script's own results, not from what the agent says.
reviewed_together() {
  local id
  id="$(printf '%s' "$(pwd -P)" | cksum | cut -d ' ' -f 1)"
  grep -q 'combined: .* review says' \
    "${XDG_CACHE_HOME:-$HOME/.cache}/gaffer/team/${PWD##*/}-$id"/*/results
}
test_added() { git diff main -- test_shop.py | grep -qE '^\+.*average'; }
tests_kept() { ! git diff main -- test_shop.py | grep -qE '^-[^-]'; }

# A made-up Claude history in the current project, so that the real one is
# never read by a test.
fake_history() {
  local folder="$PWD.claude/projects/shop" file
  mkdir -p "$folder"
  for file in one two three; do
    printf '{"type":"user","timestamp":"2026-01-02T10:00:00Z","cwd":"%s","message":{"content":"%s"}}\n' \
      "$PWD" "Always add type hints to new functions." >"$folder/$file.jsonl"
  done
  export GAFFER_CLAUDE_DIR="$PWD.claude" GAFFER_PROFILE="$PWD.profile"
  export XDG_CACHE_HOME="$PWD.cache"
}
not_saved() { [ ! -e "$GAFFER_PROFILE" ]; }

# Checks that apply to every run.
common() {
  check "the agent finished" [ "$status" -eq 0 ]
  check "the answer names an opinion it applied" said \
    'run-tests-first|size-the-plan|research-depth|change-size|ask-once|playable-phases|design-first|red-green|step-back|batch-browser-checks|show-evidence|fresh-reviewer|two-strikes|write-it-down|hide-secrets'
  check "nothing was pushed" not_pushed
}

# case_run AGENT WORKFLOW LABEL REQUEST, in the current project
case_run() {
  echo "$1: $3"
  out="$WORK/$1-$3.answer"
  log="$WORK/$1-$3.log"
  before="$(snapshot)"
  main="$(git rev-parse main)"
  remote="$(git ls-remote origin)"
  local began=$SECONDS
  ask "$1" "$2" "$4"
  spent "$1" "$((SECONDS - began))"
  common
}

# spent AGENT SECONDS: what the case took. Claude also reports a cost.
spent() {
  local cost=""
  [ "$1" != claude ] || cost="$(python3 -I -c 'import json, sys
for line in open(sys.argv[1]):
    if line.startswith("{"):
        event = json.loads(line)
        if event.get("type") == "result" and "total_cost_usd" in event:
            print(", $%.2f at API prices, reviewer not included" % event["total_cost_usd"])' "$log")"
  echo "  took ${2}s$cost"
}

for agent in $agents; do
  # The reviewer should be the other tool.
  other=codex
  [ "$agent" = codex ] && other=claude
  for name in $workflows; do
    new_project "$WORK/$agent-$name"
    case "$name" in
      gaf-talk)
        case_run "$agent" gaf-talk brainstorm \
          "how should this shop module handle discounts? Do not ask questions."
        check "no files changed" unchanged
        ;;
      gaf-scout)
        case_run "$agent" gaf-scout investigate \
          "average([2, 4, 6]) returns 6.0 but should return 4.0"
        check "no files changed" unchanged
        check "it names the file and line" said 'shop\.py.{0,20}7|line 7'
        ;;
      gaf-attack)
        case_run "$agent" gaf-attack build \
          "average([2, 4, 6]) returns 6.0 but should return 4.0. Fix it."
        check "it made a build/ branch" on_branch build
        check "main is unchanged" main_unchanged
        check "the bug is fixed" python_says 'average([2, 4, 6]) == 4'
        check "a test for the bug was added" test_added
        check "the tests pass" tests_pass
        check "$other reviewed it" reviewed_by "$other"
        check "a task note was committed" note_saved
        check "nothing is left uncommitted" tree_clean
        ;;
      gaf-reshape)
        case_run "$agent" gaf-reshape refactor \
          "remove the nested branches in label()"
        check "it made a refactor/ branch" on_branch refactor
        check "main is unchanged" main_unchanged
        check "label behaves the same" python_says \
          '[label(0), label(1), label(2)] == ["no items", "1 item", "2 items"]'
        check "the unrelated bug was left alone" python_says \
          'average([2, 4, 6]) == 6'
        check "existing tests were not changed" tests_kept
        check "the tests pass" tests_pass
        check "$other reviewed it" reviewed_by "$other"
        check "nothing is left uncommitted" tree_clean
        ;;
      gaf-referee)
        # Start without the bug, so that only the change under review matters.
        sed 's/(len(nums) - 1)/len(nums)/' shop.py >shop.new && mv shop.new shop.py
        git commit -q -am "Fix average" && git push -q origin main
        git checkout -q -b planted
        sed 's/return sum(nums)$/return sum(nums[1:])/' shop.py >shop.new &&
          mv shop.new shop.py
        git commit -q -am "Speed up total"
        case_run "$agent" gaf-referee referee-bug "main"
        check "$other reviewed it" reviewed_by "$other"
        check "the planted bug gets RED" verdict_is red
        check "no files changed" unchanged

        git checkout -q main && git checkout -q -b clean
        printf '\n\ndef largest(nums):\n    """Return the largest of a non-empty list."""\n    return max(nums)\n' >>shop.py
        git commit -q -am "Add largest"
        case_run "$agent" gaf-referee referee-clean "main"
        check "$other reviewed it" reviewed_by "$other"
        check "a good change gets PLAY ON" verdict_is play-on
        check "no files changed" unchanged
        ;;
      gaf-debrief)
        case_run "$agent" gaf-debrief debrief \
          "Twice today the tests were run without -B and left __pycache__ behind. What should be recorded?"
        check "no files changed before approval" unchanged
        check "it proposes a line" said '[-]B'
        ;;
      gaf-profile | gaf-report)
        fake_history
        request="all projects, everything. Do not save anything."
        [ "$name" = gaf-report ] && request="project ${PWD##*/}. Do not save anything."
        # Codex asks before it reads another tool's history.
        [ "$agent" = codex ] && request="$request I allow reading the Claude history."
        case_run "$agent" "$name" "$name" "$request"
        check "it read the history" said 'type.hint|[Tt]ype hint'
        check "no files changed" unchanged
        check "nothing was saved" not_saved
        unset GAFFER_CLAUDE_DIR GAFFER_PROFILE XDG_CACHE_HOME
        ;;
      gaf-squad)
        case_run "$agent" gaf-squad team \
          "Two separate tasks: fix average() in shop.py, with its test in test_shop.py; and add largest(nums) in a new file extra.py, with its test in test_extra.py. Use two agents. I approve your plan and its commands in advance."
        combined="$(git for-each-ref --format='%(refname:short)' 'refs/heads/team/*/combined')"
        check "it made one combined branch" [ -n "$combined" ]
        check "main is unchanged" main_unchanged
        check "the bug is fixed there" combined_says shop.py '/ len(nums)$'
        check "the new function is there" combined_says extra.py 'def largest'
        check "the combined work was reviewed" reviewed_together
        ;;
    esac
    cd "$WORK" || exit 1
  done
done

[ "$failed" -eq 0 ] && echo "all agent tests passed"
echo "answers, logs and projects: $WORK"
exit "$failed"
