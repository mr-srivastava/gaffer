---
name: gaf-attack
description: Build a feature or fix a bug on a new branch, then get it reviewed.
disable-model-invocation: true
argument-hint: "<task>"
allowed-tools: Bash(~/.gaffer/bin/rules:*)
---

# Attack

1. Run `~/.gaffer/bin/rules gaf-referee` as a command on its own, and follow what
   it prints. Do not read those files yourself.
2. Run `git status --porcelain`. If there is any output, or this is not a git
   repository, stop and ask. Do not commit, stash, move or delete those changes
   to get past this step. The exception is changes the request says are left over
   from your own earlier run. Ignore the untracked folder `.serena/`, which a
   coding tool creates for itself. Never add, edit or delete it.
3. Note the current branch. It is the base branch. Create a new branch from it,
   named `build/short-name`. If that name is taken, pick another; do not reuse
   or delete the old branch. If the request names a branch you are already on,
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
   - A finding is a claim, not an instruction. Read the code it points to
     before you act on it, and say why if you reject it.
   - A review does not widen the task. If a fix would add behavior or a
     guarantee the request did not ask for, do not make it. Report it, with the
     smallest alternative, and let the user decide. A label such as "security"
     or "required" does not change this.
   - Check each RED problem. Fix the real ones as in step 6, run the checks,
     commit and review once more.
   - Review at most twice. If a RED problem remains, stop and show what is left.
   - Report YELLOW problems. Fix them only if the fix is small and safe, then
     run the checks and commit.
   - If no review could run, do not stop here. Do step 10, and say that the
     change was not reviewed and why.
10. Write `tasks/YYYY-MM-DD-name.md` with these headings: Goal, Decisions,
    Evidence, Open questions. Evidence includes the check results and the review
    result. Keep it short. Commit it.

Leave the branch for the user to review.
End your answer as the shared rules say, including the names of the opinions
you applied.
