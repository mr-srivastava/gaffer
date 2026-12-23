# The referee

```bash
~/.gaffer/bin/referee <claude|codex> [base-branch]
```

The first argument is the reviewer. It reviews everything changed since the
base branch, including uncommitted and new files. Without a base branch it uses
the remote's default branch, then `main` or `master`. It needs macOS.

## What is sent

The reviewer's provider gets the diff and any project files the reviewer reads.
This uses that plan's limits.

The reviewer works on a temporary copy of the project. The copy leaves out
ignored files, links, large files, `.env` files, keys and other likely secrets.
Changed files that were left out are listed as not reviewed.

The secret check goes by file name and known key formats, so it can miss
things. Do not rely on it for a password kept in an ordinary file.

## Read-only

The reviewer cannot write. Claude gets only read tools, confined to the copy.
Codex gets a permission profile that reads the copy and its own program, with
no network access for its commands.

## Results

| Exit code | Result | Meaning |
| --- | --- | --- |
| 0 | PLAY ON | No problems found |
| 10 | YELLOW | Worth fixing, not blocking |
| 20 | RED | Must be fixed |
| anything else | none | Nothing was reviewed |

A missing or signed-out reviewer, a failed run and an unclear reply all count
as not reviewed. It reports correctness problems only, not style.

## Good to know

- A review by the tool that wrote the code is not independent. The `/referee`
  workflow says so when that happens, including when it falls back because the
  other tool is missing.
- In Codex, approve running it outside the sandbox. It needs network access.
