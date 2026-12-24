---
name: gaf-talk
description: Discuss an idea and compare options without changing files.
disable-model-invocation: true
argument-hint: "<idea>"
allowed-tools: Bash(~/.gaffer/bin/rules:*)
disallowed-tools: Edit Write NotebookEdit
---

# Talk

Discuss the idea. Do not build it.

Do not change any file. The read-only rules printed in step 1 apply.

1. Run `~/.gaffer/bin/rules read-only` as a command on its own, and follow what
   it prints. Do not read those files yourself.
2. Read enough of the project to give grounded advice. Name the files your
   advice rests on, and say what you assumed but did not check.
3. If something important is unclear, ask up to 3 questions and wait.
4. Give 2 or 3 options with their tradeoffs.
5. Recommend one.
6. Say what would change your mind.
