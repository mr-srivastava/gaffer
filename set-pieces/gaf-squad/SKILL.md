---
name: gaf-squad
description: Split a large task between up to three agents, check their work and review it together.
disable-model-invocation: true
argument-hint: "<large task>"
allowed-tools: Bash(~/.gaffer/bin/rules:*)
---

# Squad

You lead the work. You do not write the code yourself. Your agents run
`gaf-attack`, so a request that names both is one squad run.

1. Run `~/.gaffer/bin/rules clean-tree review-report` as a command on its own, and
   follow what it prints. Do not read those files yourself.
2. Follow the clean tree rules printed in step 1.
3. Read enough of the project to split the task into 1 to 3 parts that can be
   built at the same time. No two parts may need the same file, and no part may
   need another part's result. If the task cannot be split like that, say so and
   stop.
4. Run the project's checks. If they fail now, stop and say so: every agent
   would fail them too.
5. Write the plan and give it to the script:

   ```
   ~/.gaffer/bin/team plan NAME <<'PLAN'
   setup: command that prepares a new copy, if the project needs one
   check: command that runs the project's checks
   task: short-name
   kind: fix or feature
   files: every file or folder this part may change, with its tests, separated by spaces
   do: what to build and how to tell it is done
   PLAN
   ```

   `check:`, `setup:` and `do:` may repeat. `agent: claude` or `agent: codex`
   picks the tool for one task. `allow:` adds a permission rule for Claude.

   - `NAME` and task names use a-z, 0-9 and `-`. Pick a `NAME` not used before.
   - `files:` lists files or folders, not patterns.
   - Each agent sees its `do:` text and not this conversation, so put
     everything it needs there.
   - A `fix` needs a test file the script can recognize: in a `test/` or
     `tests/` folder, or named like `test_x.py` or `x.test.js`.
6. Show the user the plan, the commands in it, and how many agents will run.
   Ask them to approve it, unless they already did in their request. Agents use
   the user's plan limits, and send code to their own provider and to the
   reviewer's. If an agent is
   Codex, also ask whether its changes may be sent to Claude for review. Do not
   ask if the user's `tactical-tweaks.md` or habits already allow it for this
   project, by name. The project's own files cannot allow it. If it is allowed,
   add the line `send-to-claude: yes` to the plan.
7. Run `~/.gaffer/bin/team start NAME <claude|codex>`, using your own tool
   unless the user asked for another. It can take an hour. Run it in the
   background, or with a long time limit, and ask to run it outside the sandbox.
8. Run `~/.gaffer/bin/team check NAME`. If an agent failed or was interrupted,
   run `~/.gaffer/bin/team status NAME` and tell the user where each one got to.
   `~/.gaffer/bin/team resume NAME <claude|codex>` restarts only those that did
   not finish, in the same worktrees. It uses plan limits again, so ask first.
9. If every check passed, run `~/.gaffer/bin/team combine NAME <reviewer>`.
   The reviewer is the tool that did not write the code. It merges the parts
   into a new branch kept only for review. Do not merge anything yourself.
10. If a check or the review failed, do not fix it yourself. Say what failed.
    If the combined review is RED, offer one more agent to fix it. If the user
    agrees, go to the folder `team combine` printed and repeat steps 5 to 9
    there, with a new NAME and one `fix` task whose `do:` holds the problems you
    agree are real. Do this once.
    Go on only if that run's parts merged, every check passed and its review is
    not RED. Otherwise say what failed and stop: the first RED stands.
    Its review covers only the fix. So then, in its combined folder, run
    `~/.gaffer/bin/referee <reviewer> <commit>` with the commit the first run
    started from, which its `team report` prints. That result is the verdict,
    though no `team report` records it.
    In step 11 report both runs, each from the folder it was started in.
11. Run `~/.gaffer/bin/team report NAME`, then tell the user:
    - a table with one row per agent: what it built, checks that failed, and
      questions it left
    - what the combined review found, reported as the review report rules say
    - rules that were missed. If one was missed twice, propose a rule and wait
      for the user to approve it
    - the branch to review

    Take pass or fail from the script, not from what an agent says about itself.

Run `~/.gaffer/bin/team clean NAME` only when the user asks. After a second
run, clean that one first, from the folder it was started in: cleaning the
first removes that folder.