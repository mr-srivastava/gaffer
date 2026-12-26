# The referee

```bash
~/.gaffer/bin/referee <claude|codex> [base-branch]
```

The first argument is the reviewer. It reviews everything changed since the
base branch, including uncommitted and new files. Without a base branch it uses
the remote's default branch, then `main` or `master`. The reviewer must be
installed and signed in. A change whose diff is over 400,000 bytes is too large
for one run and is not reviewed.

It works on macOS and Linux. On Linux, the Codex sandbox needs `bubblewrap`, and
some systems, Ubuntu among them, must be set to allow unprivileged user
namespaces. Linux support is untested.

## Calling Claude from Codex

Codex may refuse to run the referee until you agree that your code can be sent
to Claude. Approve it when asked, or say so in your request. Until then the
branch is not reviewed.

## What is sent

The reviewer's provider gets the diff and any project files the reviewer reads.
This uses that plan's limits.

The reviewer works on a temporary copy of the project. The copy leaves out
ignored files, links and what is behind a linked folder, files over 500,000
bytes, `.env` files, keys and other likely secrets. `.env.example`,
`.env.sample` and `.env.template` are sent if their contents pass the checks. Changed files that were
left out are listed as not reviewed. A changed file that cannot be read stops
the review.

The built-in secret check goes by file name and known key formats. If
[Betterleaks](https://github.com/betterleaks/betterleaks) or
[Gitleaks](https://github.com/gitleaks/gitleaks) is installed, the referee runs
it too and leaves out what it flags. If the scanner fails, nothing is sent.

```bash
brew install betterleaks
```

A scanner can flag a made-up password in a test, which leaves the whole file
out. To send it anyway, add the file's full path to
`~/.config/gaffer/safe-to-review`, one on each line. For a worktree, give the
path in the main folder:

```
/Users/you/code/shop/test/login.test.ts
```

This passes over the scanner only. File names and known key formats are still
checked. The file stays listed until you remove the line, so a real secret added
to it later would be sent unless it is a known key format.

Both checks can miss things. Do not rely on them to protect a secret kept in an
ordinary file.

## Read-only

The reviewer cannot write. Claude gets only read tools, confined to the copy.
Codex gets a permission profile that reads the copy and its own program, with
no network access for its commands.

## Results

| Exit code | Result | Meaning |
| --- | --- | --- |
| 0 | PLAY ON | No problems found in what was reviewed |
| 10 | YELLOW | Worth fixing, not blocking |
| 20 | RED | Must be fixed |
| anything else | none | Nothing was reviewed |

If a test was left out, a PLAY ON is followed by `PLAY ON, but not reviewed:`
and the file names.

A missing or signed-out reviewer, a failed run and an unclear reply all count
as not reviewed. It reports correctness problems only, not style.

## Time limit

A reviewer that has not finished in 600 seconds is stopped, and the run counts
as not reviewed. Set `REFEREE_TIMEOUT` to change the number of seconds. This
needs a `timeout` or `gtimeout` command. Without one there is no limit, and the
referee says so.

## Good to know

- A review by the tool that wrote the code is not independent. The `/gaf-referee`
  workflow says so when that happens, including when it falls back because the
  other tool is missing.
- In Codex, approve running it outside the sandbox. It needs network access.
