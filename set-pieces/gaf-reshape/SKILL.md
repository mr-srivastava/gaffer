---
name: gaf-reshape
description: Restructure code without changing its behavior, then get it reviewed.
disable-model-invocation: true
argument-hint: "<task>"
allowed-tools: Bash(~/.gaffer/bin/rules:*)
---

# Reshape

Run `~/.gaffer/bin/rules gaf-attack clean-tree match-plan gaf-referee review-report` as a command on its
own. Do not read those files yourself. Run the attack workflow it prints, setting
this:

- Behavior must not change.
- Name the branch `refactor/short-name`.
- Before changing code, check that tests cover it. If they do not, add tests
  for its current behavior, see them pass, and commit them first.
- Do not change what existing tests expect.
- The same tests must pass before and after.
- If you find a bug that was there before your change, report it. Do not fix
  it here. A bug your change caused is yours to fix, including one the review
  finds.
