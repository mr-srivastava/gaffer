#!/bin/bash
# Tests for gaffer. They use fake reviewers, so they cost nothing and send
# nothing. Run from anywhere: tests/run.sh
set -u

REPO="$(cd "$(dirname "$0")/.." && pwd -P)"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
failed=0
# Never read the real profile of whoever runs the tests.
export GAFFER_PROFILE="$WORK/profile"
# Nor change their Claude Code or Codex setup.
unset CLAUDE_CONFIG_DIR CODEX_HOME GAFFER_NO_PLAIN

# check NAME EXPECTED ACTUAL
check() {
  if [ "$2" = "$3" ]; then
    echo "ok   $1"
  else
    echo "FAIL $1: expected '$2', got '$3'"
    failed=1
  fi
}
count_links() { find "$1" -type l | wc -l | tr -d ' '; }
has() { if grep -q -e "$1" "$2"; then echo yes; else echo no; fi; }

# --- install.sh and uninstall.sh
home="$WORK/home"
mkdir "$home"
skills=$(find "$REPO/set-pieces" -mindepth 1 -maxdepth 1 -type d | wc -l)
links=$((skills * 2 + 1))
HOME="$home" "$REPO/install.sh" >/dev/null
check "install links everything" "$links" "$(count_links "$home")"
HOME="$home" "$REPO/install.sh" >/dev/null
check "install twice changes nothing" "$links" "$(count_links "$home")"
HOME="$home" "$REPO/uninstall.sh" >/dev/null
check "uninstall removes the links" 0 "$(count_links "$home")"
mkdir -p "$home/.claude/skills/gaf-attack"
ln -s /nonexistent "$home/.gaffer"
HOME="$home" "$REPO/install.sh" >/dev/null 2>&1
HOME="$home" "$REPO/uninstall.sh" >/dev/null
check "a taken folder survives" yes "$([ -d "$home/.claude/skills/gaf-attack" ] && echo yes)"
check "a taken link survives" /nonexistent "$(readlink "$home/.gaffer")"

# A workflow that was renamed or removed leaves no link behind.
copy="$WORK/copy"
home2="$WORK/home2"
mkdir "$home2"
mkdir "$copy"
cp -R "$REPO/bin" "$REPO/set-pieces" "$REPO/parts" "$REPO/install.sh" "$REPO/uninstall.sh" \
  "$REPO/update.sh" "$REPO/doctor.sh" "$copy/"
copy="$(cd "$copy" && pwd -P)"
HOME="$home2" "$copy/install.sh" >/dev/null
mv "$copy/set-pieces/gaf-talk" "$copy/set-pieces/gaf-chat"
HOME="$home2" "$copy/doctor.sh" >"$WORK/out" 2>&1
check "doctor fails on an old link" yes "$(has 'gaf-talk is an old link' "$WORK/out")"
HOME="$home2" "$copy/install.sh" >/dev/null
check "install removes old links" no "$([ -L "$home2/.claude/skills/gaf-talk" ] && echo yes || echo no)"
check "and adds the new one" yes "$([ -L "$home2/.claude/skills/gaf-chat" ] && echo yes)"
HOME="$home2" "$copy/doctor.sh" >"$WORK/out" 2>&1
check "then doctor finds nothing to fix" no "$(has '^FIX.*link' "$WORK/out")"

# update.sh, against a local remote
git init -q --bare "$WORK/origin.git"
git init -q -b main "$WORK/seed"
cp -R "$copy/bin" "$copy/set-pieces" "$copy/install.sh" "$copy/update.sh" "$WORK/seed/"
(cd "$WORK/seed" && git add -A && git -c user.name=t -c user.email=t@example.invalid commit -qm one &&
  git push -q "$WORK/origin.git" main)
git clone -q -b main "$WORK/origin.git" "$WORK/user"
home3="$WORK/home3"
mkdir "$home3"
HOME="$home3" "$WORK/user/install.sh" >/dev/null
(cd "$WORK/seed" && git mv set-pieces/gaf-chat set-pieces/gaf-talk &&
  git -c user.name=t -c user.email=t@example.invalid commit -qm two &&
  git push -q "$WORK/origin.git" main)
HOME="$home3" "$WORK/user/update.sh" >"$WORK/out" 2>&1
check "update pulls and relinks" yes "$([ -d "$home3/.claude/skills/gaf-talk" ] && echo yes)"
check "and drops the renamed link" no "$([ -L "$home3/.claude/skills/gaf-chat" ] && echo yes || echo no)"
# Two fetches at once can leave Git seeing two branches to merge, which a pull
# refuses. Two merge settings bring about the same, with a real Git.
(cd "$WORK/seed" && git push -q "$WORK/origin.git" main:second &&
  git -c user.name=t -c user.email=t@example.invalid commit -q --allow-empty -m three &&
  git push -q "$WORK/origin.git" main)
git -C "$WORK/user" config --add branch.main.merge refs/heads/second
HOME="$home3" "$WORK/user/update.sh" >"$WORK/out" 2>&1
check "update gets there when a pull would see two branches" \
  "$(git -C "$WORK/seed" rev-parse HEAD)" "$(git -C "$WORK/user" rev-parse HEAD)"
git -C "$WORK/user" config --replace-all branch.main.merge refs/heads/main
git -C "$WORK/user" fetch -q
git -C "$WORK/user" checkout -q -b gone --track origin/second
git -C "$WORK/seed" push -q "$WORK/origin.git" :second
HOME="$home3" "$WORK/user/update.sh" >"$WORK/out" 2>&1
check "update stops when the branch was deleted upstream" 1 $?
git -C "$WORK/user" checkout -q main
git -C "$WORK/user" checkout -q -b local-only
HOME="$home3" "$WORK/user/update.sh" >"$WORK/out" 2>&1
check "update stops on a branch with no upstream" 1 $?
check "and says why" yes "$(has 'local-only has nothing to pull from' "$WORK/out")"

# --- rules in plain sessions
home4="$WORK/home4"
mkdir -p "$home4/.claude" "$home4/.codex"
echo '{"model":"x","hooks":{"SessionStart":[{"hooks":[{"type":"command","command":"mine"}]}]}}' \
  >"$home4/.claude/settings.json"
printf 'my notes\n' >"$home4/.codex/AGENTS.md"
always() { HOME="$home4" "$REPO/$1.sh" >"$WORK/out" 2>&1; }
hooks() { grep -c 'bin/rules plain' "$home4/.claude/settings.json"; }
always always-on
check "always-on needs gaffer installed" 1 $?
HOME="$home4" "$REPO/install.sh" >/dev/null
always always-on
always always-on
check "always-on adds each hook once" 3 "$(hooks)"
check "and keeps the other hooks" yes "$(has '"mine"' "$home4/.claude/settings.json")"
check "and adds one Codex section" 1 "$(grep -c GAFFER_START "$home4/.codex/AGENTS.md")"
always always-off
check "always-off removes the hooks" 0 "$(hooks)"
check "and keeps the other hooks" yes "$(has '"mine"' "$home4/.claude/settings.json")"
check "and leaves AGENTS.md as it was" "my notes" "$(cat "$home4/.codex/AGENTS.md")"
always always-on
always uninstall
check "uninstall turns it off" 0 "$(hooks)"
HOME="$home4" "$REPO/install.sh" >/dev/null
echo 'keep' >"$home4/victim"
ln -sf "$home4/victim" "$home4/.claude/settings.json.gaffer-tmp"
echo '{"hooks":{"SessionStart":[{"hooks":[{"type":"command","command":"~/.gaffer/bin/rules plain && mine"}]}]}}' \
  >"$home4/.claude/settings.json"
always always-on
always always-off
check "a planted temporary link is not written through" keep "$(cat "$home4/victim")"
check "a hook of your own that looks alike survives" yes "$(has '&& mine' "$home4/.claude/settings.json")"
printf '<!-- GAFFER_END -->\nabove\n<!-- GAFFER_START -->\nbelow\n' >"$home4/.codex/AGENTS.md"
cp "$home4/.codex/AGENTS.md" "$WORK/agents.before"
always always-off
check "markers out of order stop always-off" 1 $?
check "and the Codex file is left alone" "" "$(diff "$WORK/agents.before" "$home4/.codex/AGENTS.md")"
printf 'my notes\n' >"$home4/.codex/AGENTS.md"
always always-on
mkdir "$WORK/other"
cp -R "$REPO/bin" "$REPO/set-pieces" "$REPO/lib" "$REPO/uninstall.sh" "$WORK/other/"
HOME="$home4" "$WORK/other/uninstall.sh" >/dev/null
check "uninstalling another copy leaves it on" 3 "$(grep -o 'bin/rules plain [a-z]' "$home4/.claude/settings.json" | wc -l | tr -d ' ')"
echo 'not json' >"$home4/.claude/settings.json"
always always-off
check "broken settings still let Codex turn off" "my notes" "$(cat "$home4/.codex/AGENTS.md")"
always always-on
check "broken settings stop always-on" 1 $?
check "and are left alone" "not json" "$(cat "$home4/.claude/settings.json")"
echo '{"hooks":{"SessionStart":[null]}}' >"$home4/.claude/settings.json"
printf '\n\nspaced notes\n\n\n' >"$home4/.codex/AGENTS.md"
cp "$home4/.codex/AGENTS.md" "$WORK/agents.before"
printf '{}' >"$WORK/empty"
cp "$home4/.claude/settings.json" "$WORK/settings.null"
cp "$WORK/empty" "$home4/.claude/settings.json"
always always-on
cp "$WORK/settings.null" "$home4/.claude/settings.json"
always always-off
check "a malformed hook is reported, not a crash" no "$(has Traceback "$WORK/out")"
check "and Codex still turns off, leaving your lines as they were" "" \
  "$(diff "$WORK/agents.before" "$home4/.codex/AGENTS.md")"
always uninstall
check "uninstall stops when it cannot turn the rules off" 1 $?
check "and keeps gaffer linked" yes "$([ -L "$home4/.gaffer" ] && echo yes)"
echo '{}' >"$home4/.claude/settings.json"
echo '<!-- GAFFER_START -->' >"$home4/.codex/AGENTS.md"
always doctor
check "doctor reports damaged markers" yes "$(has 'damaged gaffer markers' "$WORK/out")"

# A clone made straight into ~/.gaffer is as installed as a linked one.
home5="$WORK/home5"
mkdir -p "$home5/.claude" "$home5/.gaffer"
cp -R "$REPO/bin" "$REPO/set-pieces" "$REPO/parts" "$REPO/lib" "$REPO/install.sh" "$REPO/uninstall.sh" \
  "$REPO/always-on.sh" "$home5/.gaffer/"
HOME="$home5" "$home5/.gaffer/install.sh" >/dev/null
HOME="$home5" "$home5/.gaffer/always-on.sh" >/dev/null
HOME="$home5" "$home5/.gaffer/uninstall.sh" >/dev/null
check "uninstalling an in-place clone turns the rules off" 0 \
  "$(grep -c 'bin/rules plain' "$home5/.claude/settings.json")"
check "and keeps the clone" yes "$([ -x "$home5/.gaffer/install.sh" ] && echo yes)"

# The shell and Python say the same about where the tools keep their files.
folders() {
  (
    . "$REPO/bin/folders.sh"
    claude_folder
    codex_folder
  )
}
python_folders() {
  python3 -I -c 'import sys; sys.dont_write_bytecode = True; sys.path.insert(0, sys.argv[1])
from folders import claude_folder, codex_folder
print(claude_folder()); print(codex_folder())' "$REPO/lib"
}
check "shell and Python agree on the folders" "$(folders)" "$(python_folders)"
check "also when they are moved" "$(CLAUDE_CONFIG_DIR=/a CODEX_HOME=/b folders)" \
  "$(CLAUDE_CONFIG_DIR=/a CODEX_HOME=/b python_folders)"

# A moved Claude Code folder is followed by everything that uses it.
home6="$WORK/home6"
moved="$WORK/moved"
mkdir -p "$home6/.claude/skills" "$moved/projects/-work-shop"
moved_run() { HOME="$home6" CLAUDE_CONFIG_DIR="$moved" XDG_CACHE_HOME="$WORK/cache" "$REPO/$1" "${@:2}" >"$WORK/out" 2>&1; }
# A link left from before the folder was moved.
ln -s "$REPO/set-pieces/gaf-talk" "$home6/.claude/skills/gaf-talk"
# And hooks and a Codex section that always-on wrote there back then.
mkdir "$home6/.codex"
HOME="$home6" "$REPO/install.sh" >/dev/null
HOME="$home6" "$REPO/always-on.sh" >/dev/null
moved_run install.sh
check "workflows are linked into the moved folder" yes "$([ -L "$moved/skills/gaf-attack" ] && echo yes)"
moved_run doctor.sh
check "doctor looks there too" yes "$(has "^ok    $moved/skills/gaf-attack" "$WORK/out")"
printf '{"type":"user","timestamp":"2026-01-02T10:00:00Z","cwd":"/work/shop","message":{"content":"hello"}}\n' \
  >"$moved/projects/-work-shop/one.jsonl"
moved_run bin/history stats
check "history reads it" yes "$(has '^shop: sessions 1' "$WORK/out")"
moved_run uninstall.sh
check "uninstall removes the links there" 0 "$(count_links "$moved")"
check "and the ones left in ~/.claude" 0 "$(count_links "$home6/.claude")"
check "and the hooks left there" 0 "$(grep -c 'bin/rules plain' "$home6/.claude/settings.json")"
check "and the Codex section" no "$(has GAFFER_START "$home6/.codex/AGENTS.md")"

# Hooks written by an earlier gaffer, with a part that has since gone.
home7="$WORK/home7"
mkdir -p "$home7/.claude"
HOME="$home7" "$REPO/install.sh" >/dev/null
echo '{"hooks":{"SessionStart":[{"hooks":[{"type":"command","command":"~/.gaffer/bin/rules plain retired"}]}]}}' \
  >"$home7/.claude/settings.json"
HOME="$home7" "$REPO/doctor.sh" >"$WORK/out" 2>&1
check "doctor reports old hooks" yes "$(has '^FIX.*run always-on.sh' "$WORK/out")"
HOME="$home7" "$REPO/always-on.sh" >/dev/null
check "always-on replaces them" no "$(has 'plain retired' "$home7/.claude/settings.json")"
"$REPO/bin/rules" plain retired >"$WORK/out" 2>&1
check "a retired part does not fail its hook" 0 $?
check "and says what to do" yes "$(has 'run always-on.sh' "$WORK/out")"
# Every hook always-on writes is one that rules knows.
while IFS= read -r command; do
  (HOME="$home7" bash -c "$command") >"$WORK/out" 2>&1
  code=$?
  check "the hook runs: $command" 0,no "$code,$(has 'no longer has' "$WORK/out")"
done < <(python3 -I -c 'import json, sys
for group in json.load(open(sys.argv[1]))["hooks"]["SessionStart"]:
    for hook in group["hooks"]:
        print(hook["command"])' "$home7/.claude/settings.json")
# Without python3, uninstall cannot edit the files, so it has to say so.
nopython="$WORK/nopython"
mkdir "$nopython"
for tool in bash dirname readlink grep rm; do ln -s "$(command -v "$tool")" "$nopython/$tool"; done
HOME="$home7" PATH="$nopython" "$nopython/bash" "$REPO/uninstall.sh" >"$WORK/out" 2>&1
check "uninstall without python3 stops while the rules are on" 1 $?
check "and keeps gaffer linked" yes "$([ -L "$home7/.gaffer" ] && echo yes)"

"$REPO/bin/rules" plain >"$WORK/out"
check "plain rules hold the opinions" yes "$(has '^change-size:' "$WORK/out")"
check "and no workflow limits" no "$(has 'Never merge, push or deploy' "$WORK/out")"
check "gaffer's own agents get nothing" "" "$(GAFFER_NO_PLAIN=1 "$REPO/bin/rules" plain)"
mkdir -p "$GAFFER_PROFILE"
head -c 12000 /dev/zero | tr '\0' a >"$GAFFER_PROFILE/general.md"
"$REPO/bin/rules" plain habits >"$WORK/out"
check "rules too long for a hook say where to look" yes "$(has 'bin/rules plain' "$WORK/out")"
rm "$GAFFER_PROFILE/general.md"

# A python3 that cannot start, like a pyenv shim in a read-only sandbox.
broken="$WORK/broken"
mkdir -p "$broken" "$GAFFER_PROFILE/stacks"
printf '#!/bin/sh\nexit 1\n' >"$broken/python3"
chmod +x "$broken/python3"
echo 'python-habit: yes' >"$GAFFER_PROFILE/stacks/python.md"
pyproject="$WORK/pyproject"
git init -q "$pyproject"
touch "$pyproject/app.py"
(cd "$pyproject" && PATH="$broken:$PATH" "$REPO/bin/rules" plain habits) >"$WORK/out" 2>&1
check "a broken python3 is passed over" yes "$(has 'python-habit' "$WORK/out")"
# No python3 on the PATH works at all.
tools="$WORK/tools"
mkdir "$tools"
for tool in bash cat dirname git; do ln -s "$(command -v "$tool")" "$tools/$tool"; done
(cd "$pyproject" && PATH="$broken:$tools" "$tools/bash" "$REPO/bin/rules" plain habits) >"$WORK/out" 2>&1
check "and rules say so when stack habits cannot load" yes "$(has 'stack habits were not loaded' "$WORK/out")"
rm -r "$GAFFER_PROFILE/stacks"

# Every script passes over it, not only history.
home8="$WORK/home8"
mkdir -p "$home8/.claude"
HOME="$home8" "$REPO/install.sh" >/dev/null
broken_run() { HOME="$home8" PATH="$broken:$PATH" "$REPO/$1" >"$WORK/out" 2>&1; }
broken_run always-on.sh
check "always-on passes over a broken python3" 0 $?
broken_run doctor.sh
check "so does doctor" yes "$(has 'rules in plain sessions: Claude Code' "$WORK/out")"
broken_run always-off.sh
check "and always-off" 0 $?
broken_run always-on.sh
broken_run uninstall.sh
check "and uninstall" 0,0 "$?,$(grep -c 'bin/rules plain' "$home8/.claude/settings.json")"
check "squads and agent tests read answers with it too" hi "$(
  printf '{"type":"result","result":"hi"}\n' >"$WORK/answer.log"
  PATH="$broken:$PATH" bash -c '. "$1/bin/agent.sh"; claude_result "$2"' _ "$REPO" "$WORK/answer.log"
)"

# --- the skills agree with each other
# The patterns below match text in the skills, so nothing should expand.
# shellcheck disable=SC2016,SC2088
{
# The rules commands a skill runs, and what each one loads.
commands() { grep -o '`~/\.gaffer/bin/rules[^`]*`' "$1"; }
names() { commands "$1" | sed 's/^`[^ `]*//; s/`$//'; }
for skill in "$REPO"/set-pieces/*/; do
  skill="${skill%/}"
  name="${skill##*/}"
  file="$skill/SKILL.md"
  check "$name: its name matches its folder" "name: $name" "$(grep '^name:' "$file")"
  check "$name: Codex will not start it unasked" yes \
    "$(has 'allow_implicit_invocation: false' "$skill/agents/openai.yaml")"
  check "$name: it loads the shared rules" yes "$(has '~/.gaffer/bin/rules' "$file")"
  # A command broken over two lines would otherwise be skipped without a word.
  check "$name: every rules command can be read" \
    "$(grep -v '^allowed-tools:' "$file" | grep -o '~/\.gaffer/bin/rules' | wc -l | tr -d ' ')" \
    "$(commands "$file" | wc -l | tr -d ' ')"
  # shellcheck disable=SC2046 # one argument for each name
  "$REPO/bin/rules" $(names "$file") >/dev/null 2>&1
  check "$name: everything it loads exists" 0 $?
done
loads() { names "$REPO/set-pieces/$1/SKILL.md" | tr ' ' '\n'; }
check "reshape loads everything attack needs" "" \
  "$(comm -23 <(loads gaf-attack | sort) <(loads gaf-reshape | sort))"
# It cannot read gaffer's files from another project, so they have to be printed.
check "attack loads what referee needs" "" \
  "$(comm -23 <(loads gaf-referee | grep . | sort) <(loads gaf-attack | sort))"
check "profile loads the steps it checks habits against" "gaf-attack gaf-reshape" \
  "$(loads gaf-profile | grep '^gaf-' | xargs)"
# A rule written in two places will drift. Keep it in parts/ or shared-rules.md.
check "no rule is copied between skills" "" "$(
  for file in "$REPO"/set-pieces/*/SKILL.md "$REPO"/parts/*.md; do
    awk 'length($0) > 60 && !/^description:/ && !/bin\/rules/' "$file" | sort -u
  done | sort | uniq -d
)"

}

# --- fake reviewers
bin="$WORK/bin"
mkdir "$bin"
cat >"$bin/codex" <<'FAKE'
#!/bin/bash
[ "$1 $2" = "login status" ] && exit "${FAKE_LOGIN:-0}"
copy="" role=codex
while [ $# -gt 0 ]; do
  case "$1" in -C) copy="$2" ;; -o) reply="$2" ;; esac
  shift
done
cat >"$SEEN/prompt"
[ -n "$copy" ] || role=codex-worker
echo "$role ${GAFFER_NO_PLAIN:-unset}" >>"$SEEN/marks"
[ -z "${FAKE_DURING:-}" ] || bash -c "$FAKE_DURING"
echo "$copy" >"$SEEN/copy"
(cd "$copy" && find . -type f) >"$SEEN/files"
sleep "${FAKE_SLEEP:-0}"
printf '%b' "$FAKE_REPLY" >"$reply"
exit "${FAKE_EXIT:-0}"
FAKE
cat >"$bin/claude" <<'FAKE'
#!/bin/bash
[ "$1 $2" = "auth status" ] && echo '"loggedIn": true' && exit 0
cat >"$SEEN/prompt"
echo "claude ${GAFFER_NO_PLAIN:-unset}" >>"$SEEN/marks"
printf '%b' "$FAKE_REPLY"
exit "${FAKE_EXIT:-0}"
FAKE
chmod +x "$bin/codex" "$bin/claude"
for tool in timeout gtimeout; do
  if command -v "$tool" >/dev/null; then ln -s "$(command -v "$tool")" "$bin/$tool"; fi
done

# --- a project with one change and some secrets. The made-up secrets are put
# together here so that no scanner flags this file.
project="$WORK/project"
git init -q "$project"
cd "$project" || exit 1
git checkout -q -b main
git config user.name test
git config user.email test@example.invalid
printf 'x = 1\n' >app.py
git add . && git commit -q -m one
git checkout -q -b change
printf 'x = 2\n' >app.py
printf 'K=MARK-ENV\n' >.env
printf 't = "gh%s_%s"  # MARK-KEY\n' p "$(printf 'a%.0s' {1..36})" >key.txt
made_up="$(printf '%s' 'Zx9#' 'kQ2m!' 'vL7pR' '4tWn8' 'sHd3f')"
printf 'pass%s = "%s"  # MARK-PASSWORD\n' word "$made_up" >conf.txt
mkdir .serena && printf 'MARK-SERENA\n' >.serena/project.yml

SEEN="$WORK/seen"
mkdir "$SEEN"
export SEEN GAFFER_REPO="$REPO"
# ref REVIEWER REPLY: prints the exit code. Scanners are not on this PATH.
ref() {
  PATH="$bin:/usr/bin:/bin" XDG_CACHE_HOME="$WORK/cache" FAKE_REPLY="$2" "$REPO/bin/referee" "$1" main >"$WORK/out" 2>&1
  echo $?
}

for who in codex claude; do
  check "$who: PLAY ON" 0 "$(ref $who 'RESULT: PLAY ON\n')"
  check "$who: YELLOW" 10 "$(ref $who '- [YELLOW] app.py:1 - x\nRESULT: YELLOW\n')"
  check "$who: RED" 20 "$(ref $who '- [RED] app.py:1 - x\nRESULT: RED\n')"
  check "$who: no result line" 1 "$(ref $who 'Looks good.\n')"
  check "$who: empty reply" 1 "$(ref $who '')"
  check "$who: PLAY ON with a problem" 1 "$(ref $who '- [RED] app.py:1 - x\nRESULT: PLAY ON\n')"
  check "$who: problem without a line" 1 "$(ref $who '- [RED] app.py - x\nRESULT: RED\n')"
  check "$who: reviewer fails" 1 "$(FAKE_EXIT=7 ref $who 'RESULT: PLAY ON\n')"
done

# gaffer's own agents must not load the rules meant for plain sessions.
marked() { grep "^$1 " "$SEEN/marks" | tail -n 1; }
for who in codex claude; do
  ref $who 'RESULT: PLAY ON\n' >/dev/null
  check "the $who reviewer is marked as gaffer's own" "$who 1" "$(marked $who)"
done

ref codex 'RESULT: PLAY ON\n' >/dev/null
check "the change is sent" yes "$(has 'x = 2' "$SEEN/prompt")"
check ".env is not sent" no "$(has MARK-ENV "$SEEN/prompt")"
check "a known key is not sent" no "$(has MARK-KEY "$SEEN/prompt")"
check ".serena is not sent" no "$(has MARK-SERENA "$SEEN/prompt")"
check "key file is not copied" no "$(has key.txt "$SEEN/files")"
if expected="$(getconf DARWIN_USER_TEMP_DIR 2>/dev/null)"; then
  expected="$(cd "$expected" && pwd -P)"
else
  expected="$(cd "$WORK/cache/gaffer" && pwd -P)"
fi
copy="$(cat "$SEEN/copy")"
# Parentheses on both sides of a pattern keep bash 3.2 happy.
in_expected() {
  case "$copy" in
    ("$expected"/referee.*) echo yes ;;
    (*) echo "$copy" ;;
  esac
}
check "the copy is in the expected folder" yes "$(in_expected)"
check "the copy is removed afterwards" no "$([ -e "$copy" ] && echo yes || echo no)"

if command -v timeout >/dev/null || command -v gtimeout >/dev/null; then
  check "slow reviewer is stopped" 1 \
    "$(FAKE_SLEEP=5 REFEREE_TIMEOUT=1 ref codex 'RESULT: PLAY ON\n')"
  check "and says why" yes "$(has 'did not finish' "$WORK/out")"
else
  echo "skip time limit: no timeout command"
fi

# The record says what was reviewed, and nothing once a later review fails.
recorded() { cut -d ' ' -f "$1" .git/gaffer-review; }
git init -q -b main "$WORK/record" && cd "$WORK/record" || exit 1
git config user.name test
git config user.email test@example.invalid
printf 'x = 1\n' >app.py
git add . && git commit -q -m one
git checkout -q -b change
printf 'x = 2\n' >app.py
ref codex 'RESULT: PLAY ON\n' >/dev/null
check "a review of uncommitted changes covers no commit" uncommitted "$(recorded 1)"
git commit -q -am two
reviewed_head="$(git rev-parse HEAD)"
FAKE_DURING='git commit -q --allow-empty -m during' ref codex 'RESULT: PLAY ON\n' >/dev/null
check "a commit made during a review is not covered" "$reviewed_head" "$(recorded 1)"
ref codex '- [YELLOW] app.py:1 - x\nRESULT: YELLOW\n' >/dev/null
check "a verdict is recorded" yellow "$(recorded 3)"
FAKE_LOGIN=1 ref codex 'RESULT: PLAY ON\n' >/dev/null
check "a signed-out reviewer clears the old verdict" none "$(recorded 3)"
ref codex '- [YELLOW] app.py:1 - x\nRESULT: YELLOW\n' >/dev/null

printf '#!/bin/bash\nexit 2\n' >"$bin/betterleaks"
chmod +x "$bin/betterleaks"
check "broken scanner means no review" 1 "$(ref codex 'RESULT: PLAY ON\n')"
check "and clears the old verdict" none "$(recorded 3)"
rm "$bin/betterleaks"
ref codex '- [YELLOW] app.py:1 - x\nRESULT: YELLOW\n' >/dev/null
PATH="$bin:/usr/bin:/bin" REFEREE_TIMEOUT=soon "$REPO/bin/referee" codex main >/dev/null 2>&1
check "so does a bad time limit" none "$(recorded 3)"
ref codex '- [YELLOW] app.py:1 - x\nRESULT: YELLOW\n' >/dev/null
"$REPO/bin/referee" nobody >/dev/null 2>&1
check "and a bad reviewer name" none "$(recorded 3)"
ref codex '- [YELLOW] app.py:1 - x\nRESULT: YELLOW\n' >/dev/null
chmod 444 .git/gaffer-review
ref codex '- [RED] app.py:1 - x\nRESULT: RED\n' >/dev/null
check "a read-only record is still replaced" red "$(recorded 3)"
cd "$project" || exit 1

for tool in betterleaks gitleaks; do
  real="$(command -v "$tool")" || { echo "skip $tool: not installed"; continue; }
  ln -s "$real" "$bin/$tool"
  code="$(ref codex 'RESULT: PLAY ON\n')"
  [ "$code" = 0 ] || sed 's/^/     /' "$WORK/out"
  check "$tool: review still runs" 0 "$code"
  check "$tool: password is not sent" no "$(has MARK-PASSWORD "$SEEN/prompt")"
  check "$tool: password file is not copied" no "$(has conf.txt "$SEEN/files")"
  check "$tool: it is listed as not reviewed" yes "$(has conf.txt "$WORK/out")"
  check "$tool: the change is still sent" yes "$(has 'x = 2' "$SEEN/prompt")"
  rm "$bin/$tool"
done

# An example env file is judged by what is in it. A test left out is named beside
# the verdict.
printf 'PORT=MARK-EXAMPLE\n' >.env.example
mkdir -p tests && printf 't = "gh%s_%s"\n' p "$(printf 'a%.0s' {1..36})" >tests/key_test.py
check "a review with a test left out still ends" 0 "$(ref codex 'RESULT: PLAY ON\n')"
check "an example env file is sent" yes "$(has MARK-EXAMPLE "$SEEN/prompt")"
check "and says which tests were not reviewed" yes "$(has 'PLAY ON, but not reviewed: tests/key_test.py' "$WORK/out")"
printf 'K=gh%s_%s\n' p "$(printf 'a%.0s' {1..36})" >.env.example
ref codex 'RESULT: PLAY ON\n' >/dev/null
check "an example env file with a key is not sent" no "$(has 'env.example' "$SEEN/files")"
rm -r .env.example tests

# A scanner that flags one file, and a file you have said is safe.
cat >"$bin/betterleaks" <<'FAKE'
#!/bin/bash
[ "$1" != --help ] || exit 0
while [ $# -gt 0 ]; do
  case "$1" in --report-path) report="$2" ;; snapshot | diffs) folder="$1" ;; esac
  shift
done
: >"$report"
[ "$folder" != snapshot ] || [ ! -f snapshot/conf.txt ] ||
  printf '[\n {\n  "RuleID": "generic-password",\n  "File": "snapshot/conf.txt"\n }\n]\n' >"$report"
FAKE
chmod +x "$bin/betterleaks"
ref codex 'RESULT: PLAY ON\n' >/dev/null
check "a file the scanner flags is left out" no "$(has conf.txt "$SEEN/files")"
mkdir -p "$GAFFER_PROFILE"
# A folder and a file that would read the same if joined with a space.
printf '%s conf.txt\n' "$(cd "$project" && pwd -P)" >"$GAFFER_PROFILE/safe-to-review"
ref codex 'RESULT: PLAY ON\n' >/dev/null
check "only a whole file path marks a file safe" no "$(has conf.txt "$SEEN/files")"
# The path as git gives it, which differs where the temporary folder is a link.
printf '%s\n' "$(cd "$project" && pwd -P)/conf.txt" "$(cd "$project" && pwd -P)/key.txt" >"$GAFFER_PROFILE/safe-to-review"
ref codex 'RESULT: PLAY ON\n' >/dev/null
check "unless you listed it as safe" yes "$(has conf.txt "$SEEN/files")"
check "a known key is held back even then" no "$(has key.txt "$SEEN/files")"
rm -r "$bin/betterleaks" "$GAFFER_PROFILE"

chmod 000 app.py
if [ -r app.py ]; then
  echo "skip unreadable file: this user can read everything"
else
  check "an unreadable change means no review" 1 "$(ref codex 'RESULT: PLAY ON\n')"
  check "and names the file" yes "$(has 'cannot read app.py' "$WORK/out")"
fi
chmod 644 app.py

# A tracked folder replaced by a link must not bring outside files along.
git init -q -b main "$WORK/linked" && cd "$WORK/linked" || exit 1
git config user.name test
git config user.email test@example.invalid
mkdir d "$WORK/outside" && echo tracked >d/note.txt && echo other >"$WORK/outside/note.txt"
git add . && git commit -q -m one
rm -r d && ln -s "$WORK/outside" d
check "a linked folder can be reviewed" 0 "$(ref codex 'RESULT: PLAY ON\n')"
check "nothing behind the link is copied" no "$(has note.txt "$SEEN/files")"
check "the removed file is still reviewed" yes "$(has '^-tracked' "$SEEN/prompt")"
cd "$project" || exit 1

# --- bin/rules
"$REPO/bin/rules" gaf-attack >"$WORK/out"
check "rules prints the opinions" yes "$(has 'show-evidence' "$WORK/out")"
check "rules prints a workflow" yes "$(has '# Attack' "$WORK/out")"
check "rules refuses an unknown name" 2 "$("$REPO/bin/rules" nothing >/dev/null 2>&1; echo $?)"
check "rules refuses a bad name" 2 "$("$REPO/bin/rules" ../x >/dev/null 2>&1; echo $?)"

# --- bin/history, on a made-up history. The secrets are put together here.
claude_dir="$WORK/claude"
folder="$claude_dir/projects/-work-shop"
mkdir -p "$folder/one/subagents" "$WORK/shop"
git init -q "$WORK/shop" && touch "$WORK/shop/api.py"
# entry TYPE CONTENT-AS-JSON [MORE-FIELDS]
entry() {
  printf '{"type":"%s","timestamp":"2026-01-02T10:00:00Z","cwd":"%s","message":{"content":%s}%s}\n' \
    "$1" "$WORK/shop" "$2" "${3:-}"
}
{
  entry user '"MARK-TYPED please add a total"'
  entry user '[{"type":"tool_result","content":"MARK-OUTPUT"}]' ',"toolUseResult":{}'
  entry user '"MARK-META"' ',"isMeta":true'
  entry user '"MARK-PEER"' ',"origin":{"kind":"peer"}'
  entry user '"look <pasted_content id=\"1\">MARK-PASTED</pasted_content id=\"1\"> here"'
  entry user '"<system-reminder>MARK-REMINDER</system-reminder>"'
  entry user '"<command-message>gaf-attack</command-message><command-name>/gaf-attack</command-name><command-args>MARK-ARGS</command-args>"'
  entry user "\"key gh$(printf 'p_%s' "$(printf 'a%.0s' {1..36})") pass$(printf 'word=%s' MARK-PASSWORD) me@example.invalid\""
  entry user '[{"type":"text","text":"[Request interrupted by user]"}]'
  entry user '[{"type":"tool_result","is_error":true,"content":"The user doesn'"'"'t want to proceed with this tool use."}]' ',"toolUseResult":"x"'
  entry user '[{"type":"tool_result","content":"ok"}]' ',"toolUseResult":{"answers":{"Which one?":"The first (Recommended)"}}'
  echo 'not json'
  echo '[1]'
} >"$folder/one.jsonl"
entry user '"MARK-SUBAGENT"' >"$folder/one/subagents/two.jsonl"
history() {
  GAFFER_CLAUDE_DIR="$claude_dir" XDG_CACHE_HOME="$WORK/cache" "$REPO/bin/history" "$@"
}
history stats >"$WORK/out" 2>&1
check "history counts the session" yes "$(has '^shop: sessions 1 (1 with gaffer)' "$WORK/out")"
check "and what went wrong" yes "$(has 'interrupted 1, refused 1' "$WORK/out")"
check "and the answers" yes "$(has 'answered 1 (1 took the recommendation)' "$WORK/out")"
check "and the stack" yes "$(has 'stacks: python' "$WORK/out")"
check "stats shows no message text" no "$(has MARK- "$WORK/out")"
history extract >/dev/null
history show 1 >"$WORK/out"
check "typed words are kept" yes "$(has MARK-TYPED "$WORK/out")"
check "and commands" yes "$(has '/gaf-attack MARK-ARGS' "$WORK/out")"
for mark in OUTPUT META PEER PASTED REMINDER SUBAGENT PASSWORD; do
  check "history leaves out $mark" no "$(has "MARK-$mark" "$WORK/out")"
done
check "history removes known keys" no "$(has aaaaaaaaaa "$WORK/out")"
check "and email addresses" no "$(has example.invalid "$WORK/out")"
# The owner's permissions only. ls is the same on macOS and Linux.
# shellcheck disable=SC2012
check "the extract is private" "-rw-------" \
  "$(ls -l "$WORK/cache/gaffer/history/001.md" | cut -c 1-10)"
check "a project can be left out" 1 \
  "$(history extract --exclude shop >/dev/null 2>&1; echo $?)"
history clean >/dev/null
check "clean removes the extract" no "$([ -e "$WORK/cache/gaffer/history" ] && echo yes || echo no)"

# Codex sessions are read only when asked for.
codex_dir="$WORK/codexhome"
day="$codex_dir/sessions/2026/01/02"
mkdir -p "$day"
# rollout NAME THREAD-SOURCE ORIGINATOR MARK
# shellcheck disable=SC2016 # $gaf-talk is text, as Codex records it
rollout() {
  {
    printf '{"type":"session_meta","timestamp":"2026-01-02T10:00:00Z","payload":{"id":"%s","cwd":"/work/cart","thread_source":"%s","originator":"%s"}}\n' "$1" "$2" "$3"
    printf '{"type":"response_item","payload":{"type":"message","role":"user","content":[{"type":"input_text","text":"MARK-INJECTED"}]}}\n'
    printf '{"type":"event_msg","timestamp":"2026-01-02T10:01:00Z","payload":{"type":"item_completed","item":{"type":"UserMessage","content":[{"type":"text","text":"[$gaf-talk](/x/SKILL.md) %s"}]}}}\n' "$4"
    printf '{"type":"event_msg","payload":{"type":"turn_aborted","reason":"interrupted"}}\n'
    printf '{"type":"event_msg","payload":{"type":"item_completed","item":{"type":"UserMessage","content":[{"type":"text","text":"<send_user_message_question_reply>\\n[{\\"question\\":\\"Which one?\\",\\"answer\\":\\"MARK-ANSWER\\"}]\\n</send_user_message_question_reply>"}]}}}\n'
    printf '{"type":"event_msg","payload":{"type":"item_completed","item":{"type":"CommandExecution","status":"failed"}}}\n'
  } >"$day/rollout-$1.jsonl"
}
rollout one user "Codex Desktop" MARK-CODEX
rollout two guardian_review "Codex Desktop" MARK-GUARD
rollout three user codex_exec MARK-EXEC
both() { GAFFER_CODEX_DIR="$codex_dir" history "$@"; }
both stats >"$WORK/out" 2>&1
check "Codex history is not read unasked" no "$(has '^cart:' "$WORK/out")"
both stats --from codex >"$WORK/out" 2>&1
check "it is when asked" yes "$(has '^cart: sessions 1 (1 with gaffer)' "$WORK/out")"
check "with what went wrong" yes "$(has 'interrupted 1, refused 0, failed commands 1' "$WORK/out")"
check "and the form answers" yes "$(has 'questions answered 1 ' "$WORK/out")"
both stats --from both >"$WORK/out" 2>&1
check "both tools can be read together" yes "$(has '^all: sessions 2' "$WORK/out")"
both extract --from codex >/dev/null
both show 1 >"$WORK/out"
check "what was typed in Codex is kept" yes "$(has 'gaf-talk MARK-CODEX' "$WORK/out")"
for mark in INJECTED GUARD EXEC; do
  check "Codex history leaves out $mark" no "$(has "MARK-$mark" "$WORK/out")"
done
both clean >/dev/null

# Older Codex sessions record what was typed in another way. Ids are whole.
old=01234567-89ab-cdef-0123-456789abcdef
{
  printf '{"type":"session_meta","payload":{"id":"%s","cwd":"/work/old"}}\n' "$old"
  printf '{"type":"event_msg","timestamp":"2026-01-02T10:00:00Z","payload":{"type":"user_message","message":"MARK-OLDER"}}\n'
} >"$day/rollout-2026-01-02T10-00-00-$old.jsonl"
both extract --from codex --session "$old" >/dev/null 2>&1
both show 1 >"$WORK/out" 2>&1
check "an older Codex session is read" yes "$(has MARK-OLDER "$WORK/out")"
check "part of a Codex id matches nothing" 1 \
  "$(both extract --from codex --session 456789abcdef >/dev/null 2>&1; echo $?)"
both clean >/dev/null

# A session begun before a Codex upgrade and resumed after it. Some events are
# recorded both ways. Subagents and exec runs may only say so in "source".
new=11111111-2222-3333-4444-555555555555
# said KIND-OF-EVENT TEXT-AS-JSON
said() {
  if [ "$1" = old ]; then
    printf '{"type":"event_msg","timestamp":"2026-01-02T10:00:00Z","payload":{"type":"user_message","message":%s}}\n' "$2"
  else
    printf '{"type":"event_msg","timestamp":"2026-01-02T11:00:00Z","payload":{"type":"item_completed","item":{"type":"UserMessage","content":[{"type":"text","text":%s}]}}}\n' "$2"
  fi
}
form='"<send_user_message_question_reply>[{\\"question\\":\\"Q\\",\\"answer\\":\\"MARK-ONCE\\"}]</send_user_message_question_reply>"'
form="${form//\\\\/\\}"
{
  printf '{"type":"session_meta","payload":{"id":"%s","cwd":"/work/up"}}\n' "$new"
  said old '"MARK-BEFORE"'
  said old '"MARK-AGAIN"'
  said new "$form" | sed 's/T11:00:00Z/T11:00:00.100Z/'
  said old "$form" | sed 's/T10:00:00Z/T11:00:00.300Z/'
  said new '"MARK-AGAIN"'
  said new '"MARK-AFTER"'
} >"$day/rollout-2026-01-02T11-00-00-$new.jsonl"
# hidden NAME SOURCE-AS-JSON MARK
hidden() {
  {
    printf '{"type":"session_meta","payload":{"id":"%s","cwd":"/work/up","source":%s}}\n' "$1" "$2"
    said new "\"$3\""
  } >"$day/rollout-$1.jsonl"
}
hidden four '{"subagent":{"other":"guardian"}}' MARK-SUB
hidden five '"exec"' MARK-RUN
# No folder in the first line, then one that does not say what the file is.
{
  printf '{"type":"session_meta","payload":{"id":"six","thread_source":"subagent"}}\n'
  printf '{"type":"session_meta","payload":{"id":"six","cwd":"/work/up"}}\n'
  said new '"MARK-NOFOLDER"'
} >"$day/rollout-six.jsonl"
# A message that is not text, and two times within one second.
{
  printf '{"type":"session_meta","payload":{"id":"seven","cwd":"/work/up"}}\n'
  printf '{"type":"event_msg","payload":{"type":"user_message","message":["x"]}}\n'
  said old '"MARK-FIRST"'
  said old '"MARK-SECOND"' | sed 's/T10:00:00Z/T10:00:00.500Z/'
} >"$day/rollout-seven.jsonl"
CODEX_THREAD_ID="$new" both extract --from codex --session current >/dev/null 2>&1
both show 1 >"$WORK/out" 2>&1
check "the current Codex session can be read" yes "$(has MARK-AFTER "$WORK/out")"
check "with what was said before an upgrade" yes "$(has MARK-BEFORE "$WORK/out")"
check "a form answer recorded twice counts once" 1 "$(grep -c MARK-ONCE "$WORK/out")"
check "a message typed again later is kept" 2 "$(grep -c MARK-AGAIN "$WORK/out")"
both extract --from codex --project up >/dev/null 2>&1
both show 1 >"$WORK/out" 2>&1
check "a subagent named only by source is left out" no "$(has MARK-SUB "$WORK/out")"
check "so is an exec run" no "$(has MARK-RUN "$WORK/out")"
check "a later line cannot make a subagent yours" no "$(has MARK-NOFOLDER "$WORK/out")"
check "messages stay in the order they were typed" MARK-FIRST,MARK-SECOND \
  "$(grep -oE 'MARK-(FIRST|SECOND)' "$WORK/out" | paste -sd, -)"
both clean >/dev/null

# --- bin/rules loads the profile
mkdir -p "$GAFFER_PROFILE/stacks"
echo MARK-GENERAL >"$GAFFER_PROFILE/general.md"
echo MARK-PYTHON >"$GAFFER_PROFILE/stacks/python.md"
echo MARK-GO >"$GAFFER_PROFILE/stacks/go.md"
(cd "$WORK/shop" && "$REPO/bin/rules") >"$WORK/out"
check "rules loads the general habits" yes "$(has MARK-GENERAL "$WORK/out")"
check "and those of the project's stack" yes "$(has MARK-PYTHON "$WORK/out")"
check "and no other stack" no "$(has MARK-GO "$WORK/out")"
rm -r "$GAFFER_PROFILE"

# --- bin/team, with fake agents that do what each task's script says
team="$WORK/teambin"
mkdir "$team"
cp "$bin/codex" "$team/codex"
cat >"$team/claude" <<'FAKE'
#!/bin/bash
printf '%s\n' "$2" >"$SEEN/request-${PWD##*/}"
echo "worker ${GAFFER_NO_PLAIN:-unset}" >>"$SEEN/marks"
printf '%s\n' "$@" >"$SEEN/args-${PWD##*/}"
code=0
bash "$SEEN/do-${PWD##*/}" >/dev/null || code=$?
# As if the time limit struck while a line was being written.
[ "$code" != 124 ] || { printf '{"type":"res'; exit 124; }
[ "$code" = 0 ] || exit 1
# The real referee, with the fake codex above as the reviewer.
FAKE_REPLY="${REVIEW_REPLY-RESULT: PLAY ON\n}" "$GAFFER_REPO/bin/referee" codex "${REVIEW_BASE:-main}" >/dev/null 2>&1
[ ! -f "$SEEN/after-${PWD##*/}" ] || bash "$SEEN/after-${PWD##*/}" >/dev/null
echo '{"type":"result","result":"Done: it\nNot done: -\nQuestions: -"}'
FAKE
chmod +x "$team/claude"
new_app() { # FOLDER
  git init -q "$1" && cd "$1" || exit 1
  git checkout -q -b main
  git config user.name test
  git config user.email test@example.invalid
  printf 'bad\n' >a.txt
  printf 'one\n' >b.txt
  mkdir tests && printf 'true\n' >tests/all.sh
  git add . && git commit -q -m one
}
tm() {
  PATH="$team:/usr/bin:/bin" XDG_CACHE_HOME="$WORK/cache" FAKE_REPLY='RESULT: PLAY ON\n' \
    "$REPO/bin/team" "$@" >"$WORK/out" 2>&1
  echo $?
}
plan() { # NAME FILES-OF-SECOND-TASK
  tm plan "$1" <<PLAN
check: for f in tests/*.sh; do sh "\$f" || exit 1; done
check: test -f a.txt
check: true && test -f b.txt
task: first
kind: fix
files: a.txt tests/a.sh
do: fix a
task: second
kind: feature
files: $2
do: change b
PLAN
}
# shellcheck disable=SC2016 # expanded later, by the fake agent
note='mkdir -p tasks && echo note >tasks/$(basename "$PWD").md && git add -A && git commit -qm done'
new_app "$WORK/app"
check "two tasks may not share a file" 1 "$(plan clash 'a.txt')"
check "nor a folder and a file in it" 1 "$(plan clash2 'tests')"
check "a good plan is accepted" 0 "$(plan good 'b.txt')"
echo "echo good >a.txt && echo 'grep -q good a.txt' >tests/a.sh && $note" >"$SEEN/do-first"
echo "echo two >b.txt && $note" >"$SEEN/do-second"
check "agents run" 0 "$(tm start good claude)"
check "each is told its files" yes "$(has 'folders: a.txt tests/a.sh' "$SEEN/request-first")"
allows() { if grep -qxF -e "$1" "$SEEN/args-first"; then echo yes; else echo no; fi; }
check "a planned command is allowed" yes "$(allows 'Bash(test -f a.txt:*)')"
check "so is each part of a joined line" yes "$(allows 'Bash(test -f b.txt:*)')"
check "but not every use of its first word" no "$(allows 'Bash(test:*)')"
check "the claude worker is marked too" "worker 1" "$(marked worker)"
check "and to run every check before it finishes" yes \
  "$(has '^test -f a.txt$' "$SEEN/request-first")"
check "good work passes" 0 "$(tm check good)"
check "the fix test fails on old code" yes "$(has 'ok   first: its tests fail' "$WORK/out")"
check "the parts are combined and reviewed" 0 "$(tm combine good codex)"
check "the combined branch has both" good,two \
  "$(git show team/good/combined:a.txt),$(git show team/good/combined:b.txt)"
check "main is untouched" bad "$(git show main:a.txt)"
# A fix for the combined review is one more run, from the folder it names.
combined="$(sed -n 's/^combined branch for you to review: .*, in //p' "$WORK/out")"
check "combine says where the combined branch is" yes "$([ -d "$combined" ] && echo yes)"
# Through tm, so that the fake agents run and not the real ones.
check "another run can start from there" 0,0,0 "$(cd "$combined" && {
  tm plan again <<PLAN
check: test -f a.txt
task: mend
kind: feature
files: b.txt
do: write b
PLAN
  echo "echo three >b.txt && $note" >"$SEEN/do-mend"
  tm start again claude
  tm check again
} | paste -sd, -)"
check "the report shows the review" 0 "$(tm report good)"
check "and names the verdict" yes "$(has 'review says PLAY ON' "$WORK/out")"
check "clean removes the worktrees" 0 "$(tm clean good)"
check "and keeps the branches" yes "$(git rev-parse -q --verify team/good/first >/dev/null && echo yes)"

new_app "$WORK/app3"
check "commas do not hide a shared file" 1 "$(plan commas 'a.txt, x.txt')"
check "a comma-separated list is accepted" 0 "$(plan commas2 'b.txt, c.txt')"
echo "echo good >a.txt && echo 'grep -q good a.txt' >tests/a.sh && $note" >"$SEEN/do-first"
echo "echo two >b.txt && $note" >"$SEEN/do-second"
tm start commas2 claude >/dev/null
check "and its files are recognised" 0 "$(tm check commas2)"

new_app "$WORK/app2"
plan bad 'b.txt' >/dev/null
# The test passes without the fix, and the second agent leaves its own files.
echo "echo good >a.txt && echo true >tests/a.sh && $note" >"$SEEN/do-first"
echo "echo two >b.txt && echo x >other.txt && $note" >"$SEEN/do-second"
tm start bad claude >/dev/null
check "bad work fails" 1 "$(tm check bad)"
check "a test that proves nothing is caught" yes "$(has 'FAIL first: its tests fail' "$WORK/out")"
check "a file outside the task is caught" yes "$(has 'FAIL second: it changed only' "$WORK/out")"
check "bad work is not combined" 1 "$(tm combine bad codex)"
check "no combined branch is made" "" "$(git branch --list team/bad/combined)"
new_app "$WORK/app4"
plan stop 'b.txt' >/dev/null
echo "echo good >a.txt && echo 'grep -q good a.txt' >tests/a.sh && $note" >"$SEEN/do-first"
echo "echo half >b.txt && sleep 20" >"$SEEN/do-second"
PATH="$team:/usr/bin:/bin" XDG_CACHE_HOME="$WORK/cache" \
  "$REPO/bin/team" start stop claude >"$WORK/background" 2>&1 &
runner=$!
for _ in $(seq 100); do
  tm status stop >/dev/null
  if [ "$(has 'first: finished' "$WORK/out")" = yes ] &&
    [ "$(has 'uncommitted changes: yes' "$WORK/out")" = yes ]; then break; fi
  sleep 0.2
done
check "status shows a running agent" yes "$(has 'second: running' "$WORK/out")"
check "a running agent is not resumed" 1 "$(tm resume stop claude)"
kill "$runner" && wait "$runner" 2>/dev/null
tm status stop >/dev/null
check "status shows an interrupted agent" yes "$(has 'second: interrupted' "$WORK/out")"
rm "$SEEN/request-first"
echo "echo two >b.txt && $note" >"$SEEN/do-second"
check "resume restarts it" 0 "$(tm resume stop claude)"
check "and tells it to continue" yes "$(has 'earlier run of you' "$SEEN/request-second")"
check "and leaves finished agents alone" no "$([ -f "$SEEN/request-first" ] && echo yes || echo no)"
check "the resumed work passes" 0 "$(tm check stop)"
check "nothing is left to resume" 1 "$(tm resume stop claude)"
new_app "$WORK/app5"
plan late 'b.txt' >/dev/null
echo "echo good >a.txt && echo 'grep -q good a.txt' >tests/a.sh && $note" >"$SEEN/do-first"
echo "exit 124" >"$SEEN/do-second"
tm start late claude >/dev/null
tm status late >/dev/null
check "a timed out agent keeps its exit code" yes \
  "$(has 'second: failed with exit code 124' "$WORK/out")"
# What the review said comes from the referee's record, not from the log.
new_app "$WORK/app6"
plan seen 'b.txt' >/dev/null
echo "echo good >a.txt && echo 'grep -q good a.txt' >tests/a.sh && $note" >"$SEEN/do-first"
echo "echo two >b.txt && $note" >"$SEEN/do-second"
REVIEW_REPLY='Looks good.\n' tm start seen claude >/dev/null
check "a review with no result fails the check" 1 "$(tm check seen)"
check "and counts as not run" yes "$(has 'FAIL first: a review ran' "$WORK/out")"
new_app "$WORK/app7"
plan moved 'b.txt' >/dev/null
echo "echo good >a.txt && echo 'grep -q good a.txt' >tests/a.sh && $note" >"$SEEN/do-first"
echo "echo two >b.txt && $note" >"$SEEN/do-second"
echo "echo more >>a.txt && git commit -qam late" >"$SEEN/after-first"
echo "echo more >>tasks/second.md && git commit -qam note" >"$SEEN/after-second"
tm start moved claude >/dev/null
tm check moved >/dev/null
check "code changed after PLAY ON is caught" yes "$(has 'FAIL first: the review covers' "$WORK/out")"
check "a task note after it is fine" yes "$(has 'ok   second: the review covers' "$WORK/out")"
rm "$SEEN/after-first" "$SEEN/after-second"
new_app "$WORK/app8"
plan fixed 'b.txt' >/dev/null
echo "echo good >a.txt && echo 'grep -q good a.txt' >tests/a.sh && $note" >"$SEEN/do-first"
echo "echo two >b.txt && $note" >"$SEEN/do-second"
echo "echo '# more' >>tests/a.sh && git commit -qam small" >"$SEEN/after-first"
REVIEW_REPLY='- [YELLOW] a.txt:1 - x\nRESULT: YELLOW\n' tm start fixed claude >/dev/null
check "a small fix after YELLOW still passes" 0 "$(tm check fixed)"
rm "$SEEN/after-first"
# A review of the last commit only leaves the earlier ones unseen.
new_app "$WORK/app10"
plan part 'b.txt' >/dev/null
echo "echo good >a.txt && git commit -qam early && echo 'grep -q good a.txt' >tests/a.sh && $note" >"$SEEN/do-first"
echo "echo two >b.txt && $note" >"$SEEN/do-second"
REVIEW_BASE=HEAD~1 tm start part claude >/dev/null
tm check part >/dev/null
check "a review of part of the branch is caught" yes "$(has 'FAIL first: the review covers' "$WORK/out")"
# Rewriting the reviewed commit leaves nothing that was reviewed.
new_app "$WORK/app11"
plan swapped 'b.txt' >/dev/null
echo "echo good >a.txt && echo 'grep -q good a.txt' >tests/a.sh && $note" >"$SEEN/do-first"
echo "echo two >b.txt && $note" >"$SEEN/do-second"
echo "echo other >>a.txt && git commit -q --amend -am replaced" >"$SEEN/after-first"
REVIEW_REPLY='- [YELLOW] a.txt:1 - x\nRESULT: YELLOW\n' tm start swapped claude >/dev/null
tm check swapped >/dev/null
check "a commit replaced after YELLOW is caught" yes "$(has 'FAIL first: the review covers' "$WORK/out")"
rm "$SEEN/after-first"
new_app "$WORK/app9"
plan codexer 'b.txt' >/dev/null
tm start codexer codex >/dev/null
check "and so is the codex worker" "codex-worker 1" "$(marked codex-worker)"
cd "$project" || exit 1

# --- which agent tests a change asks for
git init -q -b main "$WORK/sel"
cp -R "$REPO/tests" "$REPO/set-pieces" "$REPO/parts" "$WORK/sel/"
(cd "$WORK/sel" && git add -A && git -c user.name=t -c user.email=t@example.invalid commit -qm one)
listed() { TEST_LIST=1 "$WORK/sel/tests/agents.sh" 2>&1 | grep -e would -e nothing; }
check "no change, no agent tests" "nothing to run: no workflow was affected. Name one, or use 'all'." "$(listed)"
echo >>"$WORK/sel/parts/read-only.md"
check "a part runs the workflows that load it" "would run on claude: gaf-talk gaf-scout" "$(listed)"
git -C "$WORK/sel" checkout -q .
echo >>"$WORK/sel/set-pieces/gaf-referee/SKILL.md"
check "a workflow runs those that load it" \
  "would run on claude: gaf-attack gaf-reshape gaf-referee" "$(listed)"

# --- the shell scripts
if command -v shellcheck >/dev/null; then
  # From the repo root, so that the "source=" paths in the scripts resolve.
  (cd "$REPO" && shellcheck -x ./*.sh bin/* tests/*.sh) >"$WORK/out" 2>&1
  code=$?
  [ "$code" = 0 ] || sed 's/^/     /' "$WORK/out"
  check "shellcheck finds nothing" 0 "$code"
else
  echo "skip shellcheck: not installed"
fi

# --- guards
if command -v codex >/dev/null; then
  decision() {
    codex execpolicy check --rules "$REPO/guards/codex-no-push.rules" -- "$@" |
      grep -c '"forbidden"'
  }
  check "codex rule blocks git push" 1 "$(decision git push origin main)"
  check "codex rule allows git status" 0 "$(decision git status)"
else
  echo "skip codex rules: codex is not installed"
fi

[ "$failed" -eq 0 ] && echo "all tests passed"
exit "$failed"
