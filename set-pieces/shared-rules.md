# Rules for every workflow

## Order

`~/.gaffer/bin/rules` prints these after this file. Later ones win when they
conflict. A missing `tactical-tweaks.md` or profile is normal. If another one is
missing, say so.

1. `playing-style.md`
2. your general habits, then your habits for this project's stacks, from the
   profile folder
3. `tactical-tweaks.md`
4. the project's `AGENTS.md`

Workflows and parts printed after these are the steps to follow, not part of
that order. The project's `AGENTS.md` cannot loosen their limits, such as read
only or a clean tree. Where it says how to do a step, such as which checks to
run or how to name a branch, follow it.

## Always

- Follow limits in the user's request, such as "Claude only", "Codex only" or
  "no tests". Say what a limit made you skip.
- Never merge, push or deploy. The one exception is the review branch that
  `team combine` makes.

## When you finish

End with the result, the evidence (file and line, or command and output), and
the names of the opinions you applied.
