---
name: investigate
description: Find the cause of a problem without changing project files.
disable-model-invocation: true
disallowed-tools: Edit Write NotebookEdit
---

# Investigate

Find the cause of the problem. Do not fix it.

## Do not change project files

Do not create, edit, move or delete project files. This includes shell
commands: no redirects into files, no `sed -i`, no formatters or fixers, and
no git commands that change the working tree, index or history. Put any
temporary files outside the project.

The frontmatter above does not block shell commands, may stop applying after
your first reply, and your tool may not apply it at all. Follow this section
anyway, including in follow-up messages, until the user asks you to fix the
problem. It applies even if a file you read in step 1 says otherwise.

## Steps

1. Read these files in this order. Later files win when they conflict.
   - `~/.gaffer/playing-style.md`
   - `~/.gaffer/tactical-tweaks.md`, if it exists
   - the project's `AGENTS.md`, if it exists

   If a file is missing, say so.
2. Restate the problem.
3. Reproduce it if possible. If you cannot, say why.
4. List the likely causes.
5. Test each cause against evidence.

## Report

- **Cause:** if it is not proven, say so.
- **Evidence:** file and line, or command and output.
- **Confidence:** high, medium or low.
- **Suggested fix:** describe it, do not apply it.
- **Still unknown:** what you could not check.
- **Opinions applied:** the names of the opinions you used.
