---
name: gaf-scout
description: Find the cause of a problem without changing project files.
disable-model-invocation: true
argument-hint: "<problem>"
allowed-tools: Bash(~/.gaffer/bin/rules:*)
disallowed-tools: Edit Write NotebookEdit
---

# Scout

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

1. Run `~/.gaffer/bin/rules` as a command on its own, and follow what
   it prints. Do not read those files yourself.
2. Restate the problem: what happens, and what should happen instead. If you
   cannot tell either one, ask.
3. Reproduce it if possible. If you cannot, say why.
4. List the likely causes. If it used to work, look in the git history for
   what changed.
5. Test each cause against evidence. Say which ones you ruled out, and how.
   - If a similar path works, compare the two and find the first place they
     differ.
   - Say what you would see if your leading cause were wrong, then check for it.
   - Where you can without changing project files, change one condition at a
     time and see whether the problem goes away.
   - The cause must explain why it fails, and why it works when it does.

## Report

- **Cause:** if it is not proven, say so.
- **Evidence:** file and line, or command and output.
- **Confidence:** high, medium or low.
- **Suggested fix:** describe it, do not apply it.
- **Still unknown:** what you could not check.
- **Opinions applied:** the names of the opinions you used.
