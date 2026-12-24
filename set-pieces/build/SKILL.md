---
name: build
description: Build a feature or fix a bug on a new branch, then get it reviewed.
disable-model-invocation: true
allowed-tools: Bash(~/.gaffer/bin/rules:*)
---

# Build

1. Run `~/.gaffer/bin/rules referee` as a command on its own, and follow what
   it prints. Do not read those files yourself.
2. Run `git status --porcelain`. If there is any output, or this is not a git
   repository, stop and ask. Do not commit, stash, move or delete those changes
   to get past this step. Ignore the untracked folder `.serena/`, which a
   coding tool creates for itself. Never add, edit or delete it.
3. Note the current branch. It is the base branch. Create a new branch from it,
   named `build/short-name`. If the request names a branch you are already on,
   stay on it and use the base branch the request gives.
4. Run the project's existing checks. Note what already fails.
5. If the task is unclear, write a plan and ask before coding.
6. For a bug, write a test that fails because of it, and run it to see it fail
   before you change the code. This also applies to bugs that a review finds and
   to bugs the user asks you to fix later on this branch.
7. Make the smallest change that works. Run the checks again.
8. Commit on the branch. Add files by name, only ones you changed.
9. Review, unless the change only touches comments, docs or formatting, or a
   limit rules it out. Follow the referee workflow printed in step 1, with the
   base branch from step 3.
   - Check each RED problem. Fix the real ones as in step 6, run the checks,
     commit and review once more.
   - Review at most twice. If a RED problem remains, stop and show what is left.
   - Report YELLOW problems. Fix them only if the fix is small and safe.
10. Write `tasks/YYYY-MM-DD-name.md` with these headings: Goal, Decisions,
    Evidence, Open questions. Keep it short. Commit it.

Leave the branch for the user to review.
End your answer as the shared rules say, including the names of the opinions
you applied.
