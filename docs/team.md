# Team

`/team <task>` in Claude Code, `$team <task>` in Codex. Use it when a task
splits into parts that do not need the same files or each other's results.

1. **Plan.** The agent you are talking to splits the task into 1 to 3 parts and
   shows you the plan. The script refuses parts that share a file.
2. **Play.** Each part gets its own worktree and branch, and an agent that runs
   `build` there.
3. **Checks.** A script checks each branch: it finished, committed, changed only
   its own files, saved a note, was reviewed, pushed nothing and passes your
   checks. For a fix, the new tests must fail on the old code.
4. **Combine.** If everything passed, the branches are merged into
   `team/<name>/combined`, which the other tool reviews as a whole. Nothing is
   merged into your branch.
5. **Report.** You get one row per agent: what failed, what it left open, and
   the branch to review.

## Limits

- Every agent uses your plan limits and sends code to its provider.
- Agents cannot ask you questions while they run. They write them down and stop.
- Claude agents may edit files and run git, the referee, and the commands named
  in the plan. Read the plan before you approve it. These permissions do not
  confine an agent to its worktree.
- A check that needs something a new worktree does not have, such as `.env`,
  will fail.

To remove the worktrees when you are done, keeping the branches:

```bash
~/.gaffer/bin/team clean <name>
```
