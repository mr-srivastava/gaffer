# Your profile

gaffer's opinions are a starting guess. `/gaf-profile` reads your Claude Code
history, works out how you like to work and proposes changes. `/gaf-report`
reads one or a few sessions and says what got in your way.

```
/gaf-profile
/gaf-report
```

Claude Code history is read unless you ask for more. `--from codex` reads Codex
sessions, and `--from both` reads the two. Reading one tool's history with the
other sends it to another provider, so the workflow asks first. Codex subagents,
approval checks and `codex exec` runs are left out. Refused actions are not
counted for Codex, so they always show as 0.

## What is read

`~/.gaffer/bin/history` reads `~/.claude/projects`, and `~/.codex/sessions`
when asked, and keeps what you typed,
the questions the agent asked you with your answers, and how often you
interrupted, refused an action or a command failed. It notes which kinds of
files were edited, to tell your stacks apart. It leaves out tool output, the
agent's replies, pasted text, subagents and messages from other agents. It cuts
long messages and replaces keys, passwords, connection strings and email
addresses it recognizes.

**What is left is sent to the model when a workflow reads it**, and uses your
plan limits. In Codex that means another provider, so it asks first. The secret
check can miss things.

`/gaf-profile` asks which projects to leave out and how far back to go. You can
also say so up front:

```
/gaf-profile leave out work-app, last 90 days
```

To see for yourself what would be read, without sending it anywhere:

```bash
~/.gaffer/bin/history stats
```

```bash
~/.gaffer/bin/history extract --since 90 --exclude work-app
```

```bash
~/.gaffer/bin/history show 1
```

The extract is kept in `~/.cache/gaffer/history`, readable only by you. The
workflows delete it when they finish. `~/.gaffer/bin/history clean` does the
same.

Claude Code deletes old sessions after a while, so history only goes back so
far. Its format is not a promise either: if `stats` shows nothing, it may have
changed.

## What is saved

Nothing is saved to your profile until you approve it. It goes in
`~/.config/gaffer`, outside this repo and every project:

| File | Holds |
| --- | --- |
| `general.md` | Habits seen across stacks |
| `stacks/<stack>.md` | How you work in one stack |
| `reports/` | Match reports |

Set `GAFFER_PROFILE` to keep it somewhere else. You may put the folder under
git. The `gaf-` workflows load `general.md`, and the stack files that match the
project you are in. With `always-on`, other sessions do too.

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
