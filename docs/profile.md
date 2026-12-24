# Your profile

gaffer's opinions are a starting guess. `/gaf-profile` reads your Claude Code
history, works out how you like to work and proposes changes. `/gaf-report`
reads one or a few sessions and says what got in your way.

```
/gaf-profile
/gaf-report
```

Only Claude Code history is read for now.

## What is read

`~/.gaffer/bin/history` picks out of `~/.claude/projects` only what you typed,
how often you interrupted the agent or refused an action, and which options you
picked when asked. It leaves out tool output, the agent's replies, pasted text,
subagents and messages from other agents. It cuts long messages and replaces
keys, passwords, connection strings and email addresses it recognizes.

**What is left is sent to Claude when a workflow reads it**, and uses your plan
limits. The secret check can miss things. Leave out a project you would rather
not include:

```bash
~/.gaffer/bin/history stats
~/.gaffer/bin/history extract --since 90 --exclude work-app
```

The extract is kept in `~/.cache/gaffer/history`, readable only by you. The
workflows delete it when they finish. `~/.gaffer/bin/history clean` does the
same.

Claude Code deletes old sessions after a while, so history only goes back so
far. Its format is not a promise either: if `stats` shows nothing, it may have
changed.

## What is saved

Nothing is saved until you approve it. It goes in `~/.config/gaffer`, outside
this repo and every project:

| File | Holds |
| --- | --- |
| `general.md` | Habits seen across stacks |
| `stacks/<stack>.md` | How you work in one stack |
| `reports/` | Match reports |

Set `GAFFER_PROFILE` to keep it somewhere else. You may put the folder under
git. `bin/rules` loads `general.md`, and the stack files that match the project
you are in.

Entries have the same shape as the opinions, so an entry with the name of an
opinion replaces it. Later ones win: opinions, `general.md`, stack files,
`tactical-tweaks.md`, then the project's `AGENTS.md`. What you wrote by hand in
`tactical-tweaks.md` beats what was learned.

## What goes where

- A habit seen in **two or more stacks** is general, written as the principle.
- How it shows up in one stack goes in that stack's file.
- Something about one project belongs in its `AGENTS.md`.
- A preference seen in fewer than three sessions is not proposed.
- A habit that costs you time is shown to you and not adopted.
- A mistake the agent keeps making is a gap in gaffer, not a habit of yours.

## Improving gaffer

A match report ends with a part to share: what gaffer did badly, with counts and
no code, project names or quotes. Read it, then paste it into a session in the
gaffer repo to work on it.
