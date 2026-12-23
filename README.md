# gaffer

A portable setup for working with coding agents (Claude Code and Codex): a few
default opinions, five workflows, and a project template.

This is v0.2, an early experiment. Expect it to change.

## The football terms

| Term            | Meaning                               | Where                              |
| --------------- | ------------------------------------- | ---------------------------------- |
| Manager         | You                                   |                                    |
| Players         | The coding agents                     |                                    |
| Playing style   | Your default opinions                 | `playing-style.md`                 |
| Tactical tweaks | Your personal overrides               | `tactical-tweaks.md` (not in git)  |
| Set pieces      | Repeatable workflows, written as skills | `set-pieces/`                    |
| Referee         | The second agent that reviews         | `bin/referee`                      |
| Red, yellow     | Must fix, worth fixing                |                                    |
| Play on         | No problems found                     |                                    |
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

## The loop

Start in Claude Code or Codex, from any project. Each step is optional.

1. **brainstorm** an idea. It changes no files.
2. **investigate** a problem. It changes no project files.
3. **build** or **refactor** on a new branch. It runs your checks, has the
   other agent review, and saves a note in `tasks/`.
4. **referee** the branch again whenever you like.
5. You read the branch, then merge and push it yourself.

Type `/name` in Claude Code or `$name` in Codex. They run only when you call
them.

```
/brainstorm how should we cache search results?
/investigate the export button does nothing on large reports
/build add a --json flag to the status command. Claude only
/refactor split the config loader into smaller functions
/referee main
```

You can add limits such as "Claude only", "Codex only" or "no tests".

## The referee

`bin/referee <claude|codex> [base-branch]` reviews everything changed since the
base branch, including uncommitted and new files. It needs macOS.

- **It sends your code to the reviewer's provider and uses that plan's
  limits.** That covers the diff and any project files the reviewer reads.
- The reviewer works on a temporary copy of the project that leaves out ignored
  files, `.env` files, keys and other likely secrets. This check goes by file
  name and known key formats, so it can miss things. Do not rely on it for
  secrets kept in ordinary files.
- It cannot write: Claude gets only read tools, and Codex a read-only
  permission profile.
- Exit codes: 0 PLAY ON, 10 YELLOW, 20 RED. Anything else means nothing was
  reviewed.
- A review by the same tool that wrote the code is not independent.
- In Codex, approve running it outside the sandbox. It needs network access.

The other workflows block file editing only partly: Claude Code blocks its
editing tools for one turn, and everything else relies on written instructions.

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
