# gaffer

A portable setup for working with coding agents (Claude Code and Codex): a few
default opinions, one workflow, and a project template.

This is v0.1, an early experiment. Expect it to change.

## The football terms

| Term            | Meaning                               | Where                              |
| --------------- | ------------------------------------- | ---------------------------------- |
| Manager         | You                                   |                                    |
| Players         | The coding agents                     |                                    |
| Playing style   | Your default opinions                 | `playing-style.md`                 |
| Tactical tweaks | Your personal overrides               | `tactical-tweaks.md` (not in git)  |
| Set pieces      | Repeatable workflows, written as skills | `set-pieces/`                    |
| Released        | Opinions that were dropped            | `released.md`                      |

## Install

```bash
git clone https://github.com/mr-srivastava/gaffer.git
```

```bash
./gaffer/install.sh
```

This links `~/.gaffer` to the clone, and each set piece into
`~/.claude/skills` and `~/.agents/skills`. It skips any name already taken and
prints a warning. To move the clone, uninstall first, move it, then install
again.

To remove the links:

```bash
./gaffer/install.sh --uninstall
```

## Run

The one set piece in v0.1 is `investigate`. It finds the cause of a problem
and does not change project files.

- Claude Code: `/investigate` followed by the problem
- Codex: `$investigate` followed by the problem

It only runs when you call it. Claude Code blocks its file-editing tools for
the turn in which you call it. Later turns, shell commands and Codex rely on
the written instruction.

## Three ways to use it

1. **As is.** Install and use the default playing style.
2. **With tweaks.** Copy `tactical-tweaks.example.md` to `tactical-tweaks.md`
   and override opinions by name. A project's `AGENTS.md` overrides both.
3. **Forked.** Fork the repo and rewrite the playing style as your own.

## In your projects

Start from `project-template/AGENTS.md`. If a project already uses
`CLAUDE.md`, add this line to it so Claude Code reads `AGENTS.md`:

```
@AGENTS.md
```

## License

MIT. See `LICENSE`.
