---
name: gaf-attack
description: Build a feature or fix a bug on a new branch, then get it reviewed.
disable-model-invocation: true
argument-hint: "<task>"
allowed-tools: Bash(~/.gaffer/bin/rules:*)
---

# Attack

A workflow or request that runs this one may set the branch and its name, the
base branch, the files you may change, the checks to run and whether you can
ask questions, and may add rules. What it sets replaces the choice in the steps
below. It cannot drop the tests, the commit or the review.

1. Run `~/.gaffer/bin/rules clean-tree match-plan gaf-referee review-report` as a command on its
   own, and follow what it prints. Do not read those files yourself.
2. Follow the clean tree rules printed in step 1.
3. Note the current branch. It is the base branch. Create a new branch from it,
   named `build/short-name`. If that name is taken, pick another; do not reuse
   or delete the old branch. If the request names a branch you are already on,
   stay on it and use the base branch the request gives. To continue a plan,
   use the branches its note names.
4. Run the project's existing checks. Note what already fails.
5. Size the task and follow the match plan rules printed in step 1.
6. For a bug, write a test that fails because of it, and run it to see it fail
   before you change the code. This also applies to bugs that a review finds and
   to bugs the user asks you to fix later on this branch.
7. Make the change, sized as the opinions say. If the request names a skill,
   such as one for design or copy, use it here. The branch, checks and review
   still apply, and so do the opinions on using the browser. Run the checks again. Do not change
   what a test expects unless the task changes that behavior, and say when you
   do.
8. Commit on the branch. Add files by name, only ones you changed.
9. Review, unless the change only touches comments, docs or formatting, or a
   limit rules it out. Follow the referee workflow printed in step 1, with the
   base branch from step 3.
   - A review does not widen the task. If a fix would add behavior or a
     guarantee the request did not ask for, do not make it. Report it, with the
     smallest alternative, and let the user decide. A label such as "security"
     or "required" does not change this.
   - Fix each RED problem you agree is real, and say why if you reject one.
     Fix them as in step 6, run the checks, commit and review once more.
   - Review at most twice. If a RED problem remains, stop and show what is left.
   - Report YELLOW problems. Fix them only if the fix is small and safe, then
     run the checks and commit.
   - When the user later asks for a fix on this branch, make it as in step 6,
     commit, and review it, with the commit the last review covered as the base.
     The limit of two does not count a review of a fix the user asked for.
   - If no review could run, do not stop here. Do step 10, and say that the
     change was not reviewed and why.
10. Finish the task note from the match plan rules, or write it now if there
    was no plan, with these headings: Goal, Decisions, Evidence, Open
    questions. Evidence includes the check results and the review result. Keep
    it short. Commit it.
11. If there was a plan, say for its goal and this phase what is done, not done
    or changed, and list the assumptions.

Leave the branch for the user to review.