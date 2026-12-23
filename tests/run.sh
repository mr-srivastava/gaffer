#!/bin/bash
# Tests for gaffer. They use fake reviewers, so they cost nothing and send
# nothing. Run from anywhere: tests/run.sh
set -u

REPO="$(cd "$(dirname "$0")/.." && pwd -P)"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
failed=0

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
mkdir -p "$home/.claude/skills/build"
ln -s /nonexistent "$home/.gaffer"
HOME="$home" "$REPO/install.sh" >/dev/null 2>&1
HOME="$home" "$REPO/uninstall.sh" >/dev/null
check "a taken folder survives" yes "$([ -d "$home/.claude/skills/build" ] && echo yes)"
check "a taken link survives" /nonexistent "$(readlink "$home/.gaffer")"

# --- fake reviewers
bin="$WORK/bin"
mkdir "$bin"
cat >"$bin/codex" <<'FAKE'
#!/bin/bash
[ "$1 $2" = "login status" ] && exit 0
while [ $# -gt 0 ]; do
  case "$1" in -C) copy="$2" ;; -o) reply="$2" ;; esac
  shift
done
cat >"$SEEN/prompt"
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
export SEEN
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

printf '#!/bin/bash\nexit 2\n' >"$bin/betterleaks"
chmod +x "$bin/betterleaks"
check "broken scanner means no review" 1 "$(ref codex 'RESULT: PLAY ON\n')"
rm "$bin/betterleaks"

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

# --- bin/rules
"$REPO/bin/rules" build >"$WORK/out"
check "rules prints the opinions" yes "$(has 'show-evidence' "$WORK/out")"
check "rules prints a workflow" yes "$(has '# Build' "$WORK/out")"
check "rules refuses a bad name" 2 "$("$REPO/bin/rules" ../x >/dev/null 2>&1; echo $?)"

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
