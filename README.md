# gaffer

**One agent writes the code. The other one checks it.**

gaffer is a small set of workflows for Claude Code and Codex. You discuss,
investigate, build and review with the same rules in either tool, from any
project. You stay in charge of merging.

```
/gaf-attack fix: the export button does nothing on large reports
```

That creates a branch, runs your checks, writes a failing test, fixes the bug,
has the other agent review the change and leaves the branch for you to read.

This is v0.3, an early experiment. Expect it to change.

## Start

You need macOS or Linux, git, and Claude Code or Codex signed in. A review by
the other agent needs both. `gaf-profile`, `gaf-report`, `gaf-squad` and
`always-on` also need `python3`. Linux support is untested.

```bash
git clone https://github.com/mr-srivastava/gaffer.git
```

```bash
./gaffer/install.sh
```

Or paste this into an agent you already use:

```text
Clone https://github.com/mr-srivastava/gaffer into ~/gaffer. Read install.sh,
tell me what it will link, and run it after I agree.
```

Then open a new session in any project. If you have used Claude Code for a
while, start with `/gaf-profile`: it reads your history and proposes a setup
that fits how you work. [What it reads and saves](docs/profile.md). Otherwise
type `/gaf-talk` in Claude Code or `$gaf-talk` in Codex.

## Why

An agent that reviews its own work tends to agree with itself. An agent with no
standing rules skips the failing test, or says "done" without showing you why.
And what you teach one tool, the other never hears.

gaffer keeps your rules in one place that both tools read, and gets a second
opinion from the one that did not write the code.

## The workflows

| Say | What happens | Changes your project |
| --- | --- | --- |
| `/gaf-talk <idea>` | Gives 2 or 3 options and recommends one | No |
| `/gaf-scout <problem>` | Finds the cause and shows the evidence | No |
| `/gaf-attack <task>` | Builds a feature or fixes a bug, then gets it reviewed | On a new branch |
| `/gaf-reshape <task>` | Restructures code without changing behavior | On a new branch |
| `/gaf-referee [base]` | Reviews the current branch | No |
| `/gaf-squad <large task>` | Splits it between up to 3 agents, checks each, reviews all together | On new branches |
| `/gaf-debrief [focus]` | Proposes lessons from this session for `AGENTS.md` | Only the lines you approve |
| `/gaf-profile` | Learns how you work from your Claude Code and Codex history | No, saves outside it |
| `/gaf-report` | Says what got in your way in a session | No, saves outside it |

For anything beyond a small change, `gaf-attack` writes a plan in `tasks/`
first. It waits for your approval when the task is unclear, or changes a data
model, a public interface or the architecture, or adds a dependency. It splits
large work into phases you can try, one for each session. To go on to the next
phase, type `/gaf-attack continue <note>` in a new session.

Codex uses `$` in place of `/`. Workflows run only when you call them. Add
limits such as "Claude only", "Codex only" or "no tests". Name more than one and
they run in that order, each with its own limits.

gaffer asks the agent to use its question form. Codex may offer it only in Plan
mode, or with its experimental `default_mode_request_user_input` feature.

```
you:  idea or bug
        |
        v
gaf-talk / gaf-scout          no changes
        |
        v
gaf-attack / gaf-reshape      new branch, checks, commits
        |
        v
gaf-referee (other agent)     PLAY ON, YELLOW or RED
        |
        v
you:  read, merge, push
```

For a task that splits into separate parts, use [`gaf-squad`](docs/team.md):

```
/gaf-squad add CSV export and fix the date bug on the settings page
```

## What it may touch

- `gaf-attack` and `gaf-reshape` create a branch, commit to it and save a note in
  `tasks/`. They stop if you have uncommitted work.
- No workflow pushes or deploys. None merges, except that `gaf-squad` merges its
  agents' branches into one new branch for you to review.
- **A review sends your code to the reviewer's provider and uses that plan's
  limits.** [What is sent and what is left out](docs/referee.md).
- These are written instructions, not locks. Only the referee's read-only
  reviewer is enforced by the tools. Claude Code also blocks its editing tools
  for the first turn of `gaf-talk`, `gaf-scout`, `gaf-referee` and `gaf-debrief`.
- `install.sh` only makes links: `~/.gaffer`, and one for each workflow in
  `~/.claude/skills` and `~/.agents/skills`. It skips any name already taken,
  and removes its own links to workflows that no longer exist. If you set
  `CLAUDE_CONFIG_DIR` or `CODEX_HOME`, gaffer uses that folder in place of
  `~/.claude` or `~/.codex`.

The rules apply inside the workflows. To load them in every session, run:

```bash
./gaffer/always-on.sh
```

It adds `SessionStart` hooks to `~/.claude/settings.json` and a section to
`~/.codex/AGENTS.md`. New sessions then get your habits and gaffer's default
opinions, including a failing test before a bug fix and a second-agent review of
larger changes. `./gaffer/always-off.sh` undoes it.

To get the newest version of the branch you are on, check your setup, or
remove gaffer:

```bash
./gaffer/update.sh
```

```bash
./gaffer/doctor.sh
```

```bash
./gaffer/uninstall.sh
```

`uninstall.sh` also turns off `always-on`. It leaves your profile in place.
To move the clone, uninstall first, move it, then install again.

## Block pushes

"Never push" is a written instruction. To have the tools refuse as well, add
either of these. They block merging a pull request with `gh` too, and apply
even when you ask an agent to push or merge.

- **Codex:** copy [guards/codex-no-push.rules](guards/codex-no-push.rules) to
  `~/.codex/rules/`. Codex rules are experimental.
- **Claude Code:** merge the `deny` list from
  [guards/claude-no-push.json](guards/claude-no-push.json) into
  `~/.claude/settings.json`, or into one project's `.claude/settings.json`.

They match the text of a command, so they stop ordinary mistakes, not every way
of pushing. Use branch protection for anything that must not change.

## Make it yours

The default opinions are in [playing-style.md](playing-style.md). Run tests
first, write a failing test for a bug, show evidence, and so on.

1. **As is.** Install and use them.
2. **With tweaks.** Copy `tactical-tweaks.example.md` to `tactical-tweaks.md`
   and override opinions by name.
3. **Forked.** Fork the repo and rewrite them as your own.

Or let `/gaf-profile` write them for you from your history. It keeps them in
`~/.config/gaffer`, and `tactical-tweaks.md` wins over them.

A project's `AGENTS.md` wins over them all. Start one from
[project-template/AGENTS.md](project-template/AGENTS.md). If a project already
uses `CLAUDE.md`, add this line to it so Claude Code reads `AGENTS.md`:

```
@AGENTS.md
```

## The football terms

You are the manager. The agents are your players.

| Term | Meaning | Where |
| --- | --- | --- |
| Playing style | Default opinions | `playing-style.md` |
| Tactical tweaks | Your overrides, not in git | `tactical-tweaks.md` |
| Set pieces | Workflows | `set-pieces/` |
| Talk, scout, attack, reshape, squad, debrief, profile, report | Brainstorm, investigate, build, refactor, team, lessons learned, setup from history, retrospective | `set-pieces/gaf-*/` |
| Referee | The reviewing agent | `bin/referee` |
| Team | Several agents working at once | `bin/team` |
| Play on, yellow, red | No problems, worth fixing, must fix | |
| Released | Opinions that were dropped | `released.md` |

## Change it

[How the skills and scripts fit together](docs/development.md), and how to add a
workflow.

## Tests

To check that the agents follow the workflows, run them for real in throwaway
projects. This uses your Claude and Codex plans. Run `./install.sh` first.

```bash
./tests/agents.sh                  # Claude, what your changes affect
./tests/agents.sh both all         # both tools, every workflow but squad
./tests/agents.sh claude gaf-attack  # one tool, one workflow
```

To check the scripts only, with fake reviewers that cost nothing and send
nothing:

```bash
./tests/run.sh
```

## License

[MIT](LICENSE)
