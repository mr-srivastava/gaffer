---
name: brainstorm
description: Discuss an idea and compare options without changing files.
disable-model-invocation: true
allowed-tools: Bash(~/.gaffer/bin/rules:*)
disallowed-tools: Edit Write NotebookEdit
---

# Brainstorm

Discuss the idea. Do not build it.

Do not create, edit or delete any file, including through shell commands. This
applies to follow-up messages too, until the user asks you to build.

1. Run `~/.gaffer/bin/rules` as a command on its own, and follow what
   it prints. Do not read those files yourself.
2. Read enough of the project to give grounded advice.
3. If something important is unclear, ask up to 3 questions and wait.
4. Give 2 or 3 options with their tradeoffs.
5. Recommend one.
6. Say what would change your mind.
