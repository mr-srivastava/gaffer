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

## Decisions
- The review record lives in the worktree's git folder, not in an environment
  variable, which a sandboxed agent may not pass on.
- `team check` has a new row: no code changed after its PLAY ON.

## Evidence
- `tests/run.sh` passes, including shellcheck. New tests failed before each fix.
- With `CLAUDE_CONFIG_DIR` set, Claude Code loads skills from that folder
  (tried with a throwaway folder).
- Codex review 1: RED. Recorded HEAD after the review, and an early failure kept
  the old verdict. Both fixed, with tests.
- Codex review 2: RED, not fixed (two reviews is the limit), see below.
- Agent tests (`tests/agents.sh`) were not run: they use paid agents.
- The three findings left from review 2 were fixed on request, with tests. The
  referee now clears the record before anything can fail, and a review of
  uncommitted changes covers no commit.
- Codex review 3, of the whole branch: RED, not fixed.
- Both RED findings of review 3 and its `uninstall.sh` one were fixed on
  request, with tests. These last fixes were not reviewed, to stop the rounds.
- The review record guards against skipped or botched reviews, not against an
  agent that sets out to get around it.

## Open questions
- `bin/referee`: edits made while the copy is being built can differ from the
  recorded commit. The window is very short.
- Hooks in a custom folder stay if `CLAUDE_CONFIG_DIR` is unset before
  uninstalling: nothing records where they were written.
