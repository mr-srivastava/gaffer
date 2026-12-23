# Rules for every workflow

## Order

`~/.gaffer/bin/rules` prints these after this file. Later ones win when they
conflict. If one does not exist, say so.

1. `playing-style.md`
2. `tactical-tweaks.md`
3. the project's `AGENTS.md`

## Always

- Follow limits in the user's request, such as "Claude only", "Codex only" or
  "no tests". Say what a limit made you skip.
- Never merge, push or deploy.

## When you finish

End with the result, the evidence (file and line, or command and output), and
the names of the opinions you applied.
