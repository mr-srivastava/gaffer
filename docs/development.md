# Development

## Where each rule lives

A rule is written once. Skills load it, they do not repeat it.

| Kind of rule | File |
| --- | --- |
| Applies to every workflow | `set-pieces/shared-rules.md` |
| An opinion about how to work | `playing-style.md` |
| Shared by some workflows | `parts/<name>.md` |
| One workflow only | `set-pieces/gaf-<name>/SKILL.md` |

An opinion is a way of working that someone else could reasonably want
different, such as when to ask. Users override it by name in
`tactical-tweaks.md`. What gaffer needs in order to work, such as where the plan
is kept, or must hold for everyone, such as asking before deleting data, goes in
a part or a skill.

A skill loads what it needs with `bin/rules`, which prints the shared rules,
the opinions, your profile and tweaks, the project's `AGENTS.md`, and then each
name you pass: a part or another workflow.

```bash
~/.gaffer/bin/rules clean-tree gaf-referee
```

## Reuse between workflows

Every workflow runs on its own. One can also run another: it loads it with
`bin/rules`, or starts an agent with it, and only says what it sets. A rule that
two workflows need goes in a part. `gaf-attack` lists what a caller may set.

## Add a workflow

1. Create `set-pieces/gaf-<name>/SKILL.md`. Copy the frontmatter from a similar
   one, and make `name:` match the folder.
2. Copy `agents/openai.yaml` from another workflow.
3. Load parts instead of writing their rules again.
4. Add it to the table in the README and to `tests/agents.sh`.
5. Run `tests/run.sh`, then `./install.sh`.

## Scripts

| Script | What it does |
| --- | --- |
| `install.sh` | Links gaffer and its workflows, drops links to old ones |
| `update.sh` | Fetches and fast-forwards the current branch, then installs |
| `doctor.sh` | Reports broken links and missing tools, changes nothing |
| `uninstall.sh` | Removes gaffer's links, and turns off `always-on` |
| `always-on.sh`, `always-off.sh` | Load rules in plain sessions or stop, with `lib/always.py` |
| `bin/links.sh` | The list of links, shared by the scripts above |
| `bin/rules` | Prints the rules a workflow or plain session follows |
| `bin/referee` | Runs a review |
| `bin/codex-profile` | What a Codex reviewer may read |
| `bin/history` | Reads Claude Code and Codex history, with `lib/history.py` |
| `bin/python.sh` | Finds a `python3` that starts |
| `bin/folders.sh`, `lib/folders.py` | Where Claude Code and Codex keep their files |
| `bin/review-record.sh` | What a review covered and said, written by the referee |
| `lib/secrets.regex` | Key formats, shared by the referee and history |
| `bin/agent.sh` | How another agent is run, shared by the referee, squad and agent tests |
| `bin/team` | Runs a squad: the command line and what its files share |
| `bin/team-plan.sh` | Reads and validates a plan |
| `bin/team-run.sh` | Starts, resumes, watches and cleans up agents |
| `bin/team-check.sh` | Checks the work, combines it and reports |

`tests/run.sh` checks the scripts and that the skills agree with each other. It
costs nothing, and runs `shellcheck` on every script if it is installed.
`tests/agents.sh` runs real agents and uses your plans. By default it runs
only what your changes since `main` affect, on Claude, and never `gaf-squad`
unless you name it. It needs `install.sh` run from this clone. `TEST_LIST=1`
shows what would run without running it. Before a release, run
`tests/agents.sh both all` and `tests/agents.sh both gaf-squad`.

## Send a change

Changes to `main` go through a pull request. There is no CI, so run
`tests/run.sh` yourself first.
