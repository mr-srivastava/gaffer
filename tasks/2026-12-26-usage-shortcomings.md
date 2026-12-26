# Fix the shortcomings found in usage history

## Goal
Make the 17 changes the user approved from the review of their Claude Code and
Codex sessions. Done when `tests/run.sh` passes with tests for the new script
behavior. Agent tests (`tests/agents.sh`) use paid agents and are not run.

## Branch
`fix/usage-shortcomings` from `main`, in a worktree, because a squad was running
from the main checkout.

## Decisions
- Codex history is read only with `--from`, so nothing crosses providers unasked.
- Safe files are listed in the profile folder, never in the project, and only
  pass over the scanner.
- A PLAY ON with tests left out keeps exit code 0 and says so on its own line.
- Only the user's files can allow Codex changes to go to Claude.
- Behavior the agents follow (question forms, stages, re-review) is written as
  instructions and is not enforced.

## Evidence
- `tests/run.sh` passes, including shellcheck.
- Codex reviewed four times: RED, RED, YELLOW, RED, and fixes followed each.
  The findings were in the new Codex history reader, apart from one in the
  safe-file list. All are fixed with tests, except that Codex refusals are not
  counted, which `docs/profile.md` says.
- The fixes for the last review were not reviewed, to stop the rounds.

## Open questions
- Whether the agents use the question form in practice has not been tried.
