---
name: gaf-debrief
description: Propose lessons from this session for the project's AGENTS.md, and add the ones you approve.
disable-model-invocation: true
argument-hint: "[focus]"
allowed-tools: Bash(~/.gaffer/bin/rules:*)
disallowed-tools: Edit Write NotebookEdit
---

# Debrief

Save what this session learned, so the next one does not learn it again. Change
no file until the user approves the exact lines.

1. Run `~/.gaffer/bin/rules` as a command on its own, and follow what
   it prints. Do not read those files yourself.
2. Look for lessons in this conversation and in the notes in `tasks/`. A lesson
   is one of these:
   - a mistake that happened twice
   - something the user corrected or asked you to always do
   - a fact about the project that took work to find and is not plain from the
     code, such as a command, a required setting or a trap
3. Drop what `AGENTS.md` already says, what only mattered to one task and
   anything you are guessing. Never include a password, key or connection
   string.
4. Propose at most 3, each as the exact line to add, the section it goes under
   (`Rules` or `Gotchas`) and the evidence for it. If a new line replaces an old
   one, say which. If there is nothing worth saving, say so and stop.
5. Wait for the user to choose.
6. Add only the approved lines to the project's `AGENTS.md`. If the file does
   not exist, ask before creating it. Do not commit.

A preference that applies to every project belongs in gaffer's
`tactical-tweaks.md`, not in this project. Say so and let the user decide.
