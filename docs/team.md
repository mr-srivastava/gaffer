# Team

`/gaf-squad <task>` in Claude Code, `$gaf-squad <task>` in Codex. Use it when a task
splits into parts that do not need the same files or each other's results. It
needs `python3`, no uncommitted work and checks that pass before it starts.

1. **Plan.** The agent you are talking to splits the task into 1 to 3 parts and
   shows you the plan and its commands to approve. The script refuses parts
   that share a file.
2. **Play.** Each part gets its own worktree and branch, and an agent that runs
   `gaf-attack` there and is told to run your checks before it finishes.
3. **Checks.** A script checks each agent: it finished, stayed on its branch,
   committed everything, changed only its own files, saved a note, was
   reviewed, pushed nothing and passes your checks. Its last review must not be
   RED. A review counts only for committed code on the whole branch, and code
   changed after a PLAY ON needs a new one. For a fix, the new tests must fail
   on the old code.
4. **Combine.** If every check passed, the branches are merged into
   `team/<name>/combined`, your checks run again, and the tool that did not
   write the code reviews it as a whole. Nothing is merged into your branch.
5. **Report.** You get one row per agent: what failed, what it left open, and
   the branch to review.

If the combined review is RED, the agent offers one more agent to fix it. That
is a new run, started from the combined branch.

## If a run is interrupted

Run these from inside the project. `<name>` is the run's name, which the agent
gave the plan.

```bash
~/.gaffer/bin/team status <name>
```

shows whether each agent finished, failed, is running or was interrupted, with
its commits, uncommitted changes and log.

```bash
~/.gaffer/bin/team resume <name> <claude|codex>
```

restarts the ones that did not finish, in the same worktrees, and tells them to
continue from what is there. A task that names its own agent in the plan keeps
it. The others use the tool you give.

## Limits

- Every agent uses your plan limits and sends code to its provider. A review
  sends it to the reviewer's provider too, so for a Codex agent you are asked
  whether its changes may go to Claude. To be asked no more for a project, say
  so in `tactical-tweaks.md`, naming it.
- Agents cannot ask you questions while they run. They write them down and stop.
- Claude agents may edit files and run git, `mkdir`, `date`, gaffer's rules and
  referee scripts, and the commands named in the plan, with any further
  arguments. An `allow:` line adds more. These permissions do not confine an
  agent to its worktree. Read the plan before you approve it.
- Codex agents run with `--approve-for-me`: requests to go beyond their sandbox
  are reviewed automatically, not shown to you.
- Each agent is stopped after an hour. Set `TEAM_TIMEOUT` to change the number
  of seconds. This needs a `timeout` or `gtimeout` command; without one there is
  no limit.
- A check that needs something a new worktree does not have, such as `.env`,
  will fail.

## When you are done

To remove the worktrees, keeping the branches:

```bash
~/.gaffer/bin/team clean <name>
```

A worktree with uncommitted changes is kept. The plan, logs and results stay in
`~/.cache/gaffer/team/`, so a name cannot be used twice in one project.
