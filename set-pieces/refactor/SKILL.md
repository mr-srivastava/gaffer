---
name: refactor
description: Restructure code without changing its behavior, then get it reviewed.
disable-model-invocation: true
allowed-tools: Bash(~/.gaffer/bin/rules:*)
---

# Refactor

Run `~/.gaffer/bin/rules build referee` as a command on its own. Do not read
those files yourself. Follow the build workflow it prints, with these changes.
In its step 1, do not run the command again.

- Behavior must not change.
- Name the branch `refactor/short-name`.
- Before changing code, check that tests cover it. If they do not, add tests
  for its current behavior, see them pass, and commit them first.
- Do not change what existing tests expect.
- The same tests must pass before and after.
- If you find a bug, report it. Do not fix it here.
