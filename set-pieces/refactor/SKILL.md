---
name: refactor
description: Restructure code without changing its behavior, then get it reviewed.
disable-model-invocation: true
---

# Refactor

Follow `~/.gaffer/set-pieces/build/SKILL.md` with these changes.

- Behavior must not change.
- Name the branch `refactor/short-name`.
- Before changing code, check that tests cover it. If they do not, add tests
  for its current behavior, see them pass, and commit them first.
- Do not change what existing tests expect.
- The same tests must pass before and after.
- If you find a bug, report it. Do not fix it here.
