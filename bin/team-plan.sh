# shellcheck shell=bash
# shellcheck disable=SC2154 # set by bin/team
# bin/team: reads and validates a plan.
# Sourced by bin/team. Works with bash 3.2.

read_plan() {
  local line key value task="" count=0 a b x y
  [ ! -e "$run" ] || die "the name $name is already used, choose another"
  mkdir -p "$run/task"
  trap 'rm -rf "$run"' EXIT
  : >"$run/tasks"
  : >"$run/check"
  : >"$run/setup"
  : >"$run/allow"
  while IFS= read -r line || [ -n "$line" ]; do
    case "$line" in "" | "#"*) continue ;; esac
    key="${line%%:*}"
    value="${line#*:}"
    value="${value# }"
    [ "$key" != "$line" ] && [ -n "$value" ] || die "cannot read this line of the plan: $line"
    case "$key" in
      check | setup | allow) printf '%s\n' "$value" >>"$run/$key" ;;
      send-to-claude) [ "$value" != yes ] || : >"$run/send-to-claude" ;;
      task)
        case "$value" in *[!a-z0-9-]* | combined) die "bad task name: $value" ;; esac
        [ ! -e "$run/task/$value" ] || die "two tasks are called $value"
        task="$value"
        count=$((count + 1))
        mkdir "$run/task/$task"
        echo "$task" >>"$run/tasks"
        ;;
      files)
        [ -n "$task" ] || die "$key: must come after task:"
        # People separate files with commas as often as with spaces.
        printf '%s\n' "${value//,/ }" >>"$run/task/$task/files"
        ;;
      kind | agent | do)
        [ -n "$task" ] || die "$key: must come after task:"
        printf '%s\n' "$value" >>"$run/task/$task/$key"
        ;;
      *) die "unknown key in the plan: $key" ;;
    esac
  done
  [ "$count" -ge 1 ] && [ "$count" -le 3 ] || die "a plan needs 1 to 3 tasks, this one has $count"
  [ -s "$run/check" ] || die "a plan needs at least one check: line"
  set -f # file lists are split on spaces and never expanded
  for task in $(tasks); do
    case "$(field "$task" kind)" in fix | feature) ;; *) die "$task: kind must be fix or feature" ;; esac
    case "$(field "$task" agent)" in "" | claude | codex) ;; *) die "$task: agent must be claude or codex" ;; esac
    [ -n "$(field "$task" "do")" ] || die "$task: has no do: line"
    [ -n "$(field "$task" files)" ] || die "$task: has no files: line"
    for a in $(field "$task" files); do
      case "/$a/" in //* | */../* | */./*) die "$task: use paths inside the project: $a" ;; esac
      case "$a" in *[*?]*) die "$task: list files or folders, not patterns: $a" ;; esac
    done
  done
  for x in $(tasks); do
    for y in $(tasks); do
      [ "$x" != "$y" ] || continue
      for a in $(field "$x" files); do
        for b in $(field "$y" files); do
          ! covers "$a" "${b%/}" || die "$x and $y both own $b"
        done
      done
    done
  done
  set +f
  trap - EXIT
  echo "plan $name is valid: $count tasks, no shared files"
}
