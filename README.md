# gaffer

**One agent writes the code. The other one checks it.**

gaffer is a small set of workflows for Claude Code and Codex. You discuss,
investigate, build and review with the same rules in either tool, from any
project. You stay in charge of merging.

```
/build fix: the export button does nothing on large reports
```

That creates a branch, runs your checks, writes a failing test, fixes the bug,
has the other agent review the change and leaves the branch for you to read.

This is v0.3, an early experiment. Expect it to change.

## Start

You need macOS or Linux, git, and Claude Code or Codex signed in. A review by
the other agent needs both. Linux support is untested.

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

Then open a new session in any project and type `/brainstorm` in Claude Code or
`$brainstorm` in Codex.

## Why

An agent that reviews its own work tends to agree with itself. An agent with no
standing rules skips the failing test, or says "done" without showing you why.
And what you teach one tool, the other never hears.

gaffer keeps your rules in one file that both tools read, and gets a second
opinion from the one that did not write the code.

## The workflows

| Say | What happens | Changes your project |
| --- | --- | --- |
| `/brainstorm <idea>` | Gives 2 or 3 options and recommends one | No |
| `/investigate <problem>` | Finds the cause and shows the evidence | No |
| `/build <task>` | Builds a feature or fixes a bug, then gets it reviewed | On a new branch |
| `/refactor <task>` | Restructures code without changing behavior | On a new branch |
| `/referee [base]` | Reviews the current branch | No |
| `/team <large task>` | Splits it between up to 3 agents, checks each, reviews all together | On new branches |

Codex uses `$` in place of `/`. Workflows run only when you call them. Add
limits such as "Claude only", "Codex only" or "no tests".

```
you:  idea or bug
        |
        v
brainstorm / investigate      no changes
        |
        v
build / refactor              new branch, checks, commits
        |
        v
referee (the other agent)     PLAY ON, YELLOW or RED
        |
        v
you:  read, merge, push
```

For a task that splits into separate parts, use [`team`](docs/team.md):

```
/team add CSV export and fix the date bug on the settings page
```

## What it may touch

- `build` and `refactor` create a branch, commit to it and save a note in
  `tasks/`. They stop if you have uncommitted work.
- No workflow pushes or deploys. None merges, except that `team` merges its
  agents' branches into one new branch for you to review.
- **A review sends your code to the reviewer's provider and uses that plan's
  limits.** [What is sent and what is left out](docs/referee.md).
- These are written instructions, not locks. Only the referee's read-only
  reviewer is enforced by the tools. Claude Code also blocks its editing tools
  for the first turn of `brainstorm`, `investigate` and `referee`.
- `install.sh` only adds links: `~/.gaffer`, and one for each workflow in
  `~/.claude/skills` and `~/.agents/skills`. It skips any name already taken.

To remove the links:

```bash
./gaffer/uninstall.sh
```

To move the clone, uninstall first, move it, then install again.

## Block pushes

"Never push" is a written instruction. To have the tools refuse as well, add
either of these. They also block pushes that you ask an agent to make.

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

A project's `AGENTS.md` wins over both. Start one from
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
| Referee | The reviewing agent | `bin/referee` |
| Team | Several agents working at once | `bin/team` |
| Play on, yellow, red | No problems, worth fixing, must fix | |
| Released | Opinions that were dropped | `released.md` |

## Tests

To check that the agents follow the workflows, run them for real in throwaway
projects. This uses your Claude and Codex plans.

```bash
./tests/agents.sh                  # both tools, every workflow
./tests/agents.sh claude build     # one tool, one workflow
```

To check the scripts only, with fake reviewers that cost nothing and send
nothing:

```bash
./tests/run.sh
```

## License

[MIT](LICENSE)
