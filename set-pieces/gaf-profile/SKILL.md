---
name: gaf-profile
description: Learn how you work from your Claude Code and Codex history and propose your own gaffer setup.
disable-model-invocation: true
argument-hint: "[focus or filters]"
allowed-tools: Bash(~/.gaffer/bin/rules:*) Bash(~/.gaffer/bin/history:*)
---

# Profile

Learn how this user works, and propose rules that make gaffer fit them. They
should not have to change how they think.

## Read

1. Run `~/.gaffer/bin/rules history gaf-attack gaf-reshape` as a command on
   its own, and follow what it prints. Do not read those files yourself. The
   two workflows are there to compare your rules with: do not carry them out.
2. Run `~/.gaffer/bin/history stats`. Unless the request already says what to
   read, show the projects and ask once which to leave out, such as work code,
   how far back to go, and whether to add the other tool's history. Recommend
   everything. Add `--from codex` to `stats` to count the Codex ones.
3. Run `~/.gaffer/bin/history extract` with those filters, then show each part.

## Judge

4. Note habits for each project before you compare projects. Look for what the
   user asks for again and again, what they correct, stop or refuse, what they
   accept without a word, how they plan, how much they want to be asked and
   what they think good code is.
5. Sort each finding:
   - **Preference:** a way of working worth following.
   - **Costly habit:** something that costs the user time or quality, such as
     approving without reading, or restarting instead of saying what is wrong.
     Tell them, with a better way. Never turn it into a rule.
   - **Agent mistake:** something the agent keeps getting wrong. That is for
     gaffer to fix, not a fact about the user.
6. Decide where a preference applies:
   - Seen in two or more stacks: general. Write the principle, not the form it
     takes in one language.
   - Seen in one stack: that stack's file, under the name `history` gives it.
   - About one project: a suggested line for its `AGENTS.md`.
   Leave out what you saw in fewer than three sessions, unless the user said it
   was how they always want it.
   A tool or library preference applies to new setup only, and says not to
   migrate an existing one unasked. Leave out a rule too vague to change what
   an agent does.
   Before you propose a rule, check it against the steps of the workflows
   printed in step 1, such as running checks first, making a branch and fixing
   review findings. Reword it where they would clash.

## Propose

7. Show, in this order:
   - a few lines on how they work
   - the proposed rules, numbered, each with its file and evidence
   - which opinions from the playing style they replace
   - costly habits, with a better way
   - agent mistakes, as things gaffer should handle
   - what the history could not tell you
8. Wait for them to choose and correct. History shows what they did, not always
   what they want, so ask about the two or three findings you trust least.
9. Save only what they approve, in the profile folder, as `general.md` and
   `stacks/<stack>.md`. Write each rule like an opinion, with the same name as
   the opinion it replaces:

   ```
   name: The rule.
   Why: the reason.
   Seen: 5 sessions, last 2026-01-31.
   ```

   A rule with an opinion's name replaces the whole opinion, so keep every part
   of it that the user did not change. Say that "Seen" counts are estimates.

   If a file exists, show what you would change before changing it.
10. Run `~/.gaffer/bin/history clean`.
11. These rules load in `gaf-` workflows. Tell the user that
    `~/.gaffer/always-on.sh` also loads them, and the default opinions, in every
    session. Do not run it for them.
