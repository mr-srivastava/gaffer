---
name: team
description: Split a large task between up to three agents, check their work and review it together.
disable-model-invocation: true
allowed-tools: Bash(~/.gaffer/bin/rules:*)
---

# Team

You lead the work. You do not write the code yourself.

1. Run `~/.gaffer/bin/rules` as a command on its own, and follow what
   it prints. Do not read those files yourself.
2. Run `git status --porcelain`. If there is any output, stop and ask. Do not
   commit, stash, move or delete those changes. Ignore `.serena/`.
3. Read enough of the project to split the task into 1 to 3 parts that can be
   built at the same time. No two parts may need the same file, and no part may
   need another part's result. If the task cannot be split like that, say so and
   stop.
4. Write the plan and give it to the script:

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
5. Show the user the plan, the commands in it, and how many agents will run.
   Ask them to approve it, unless they already did in their request. Agents use
   the user's plan limits, and send code to their own provider and to the
   reviewer's. If an agent is
   Codex, also ask whether its changes may be sent to Claude for review. If
   yes, add the line `send-to-claude: yes` to the plan.
6. Run `~/.gaffer/bin/team start NAME <claude|codex>`, using your own tool
   unless the user asked for another. It can take an hour. Run it in the
   background, or with a long time limit, and ask to run it outside the sandbox.
7. Run `~/.gaffer/bin/team check NAME`.
8. If every check passed, run `~/.gaffer/bin/team combine NAME <reviewer>`.
   The reviewer is the tool that did not write the code. It merges the parts
   into a new branch kept only for review. Do not merge anything yourself.
9. If a check or the review failed, do not fix it. Say what failed.
10. Run `~/.gaffer/bin/team report NAME`, then tell the user:
    - a table with one row per agent: what it built, checks that failed, and
      questions it left
    - what the combined review found
    - rules that were missed. If one was missed twice, propose a rule and wait
      for the user to approve it
    - the branch to review

    Take pass or fail from the script, not from what an agent says about itself.

Run `~/.gaffer/bin/team clean NAME` only when the user asks.
End your answer as the shared rules say, including the names of the opinions
you applied.
