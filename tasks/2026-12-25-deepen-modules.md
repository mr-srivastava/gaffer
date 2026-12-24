# Deepen the modules from the architecture review

## Goal
Make the change for all six candidates, and delete the unused `codex_native`.
Done when `tests/run.sh` passes with a test for each new behavior. Agent tests
(`tests/agents.sh`) use paid agents and are not run.

## Branch
`build/deepen-modules` from `main`. Its first commit is the earlier `update.sh` fix.

## Interface
- `bin/review-record.sh`: `record_review REVIEWER STATE` (in the project),
  `read_review FOLDER` sets `review_commit`, `review_by`, `review_verdict`
  (`none|play-on|yellow|red`). The referee writes it in the worktree's git folder.
- `bin/links.sh`: `installed` — does `~/.gaffer` resolve to this repo?
- `bin/folders.sh`, `lib/folders.py`: `claude_folder`, `codex_folder`.
- `lib/always.py`: any `~/.gaffer/bin/rules plain <word>` hook is gaffer's.
- `bin/agent.sh`: `as_agent` prefix for every launch, `skill_call AGENT NAME`,
  `claude_result LOG [FIELD]`.
- `bin/python.sh`: `find_python` sets `python` to a python3 that starts.

## Assumptions
- `team check` fails when code changed after a PLAY ON. Changes after YELLOW
  pass, because the attack workflow allows fixing YELLOW without a new review.
- Commits that only touch `tasks/` never need a new review.
- One commit for each candidate.
