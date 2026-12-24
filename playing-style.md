# Playing style v0.1
Priority: project AGENTS.md > tactical-tweaks.md > this file

run-tests-first: Run the existing tests before changing anything.
Why: shows how to check work, and what was already broken.

plan-if-unclear: For complex or vague tasks, plan and ask before coding.
Why: a wrong plan is cheaper to fix than wrong code.

red-green: For bug fixes, write a failing test, then fix it.
Why: proves the bug existed and is gone.

show-evidence: "Done" means showing the command run and its output.
Why: "all tests pass" proves nothing by itself.

fresh-reviewer: A second agent reviews non-trivial changes. It reports
correctness problems only, skips style, and does not edit the code.
Why: fresh eyes help, but reviewers always find something.

two-strikes: After two failed corrections, suggest a new session with a
better prompt.
Why: failed attempts clutter the context.

write-it-down: If a mistake happens twice, propose a rule. The user
approves it before it is added.
Why: rules should come from real problems.

hide-secrets: Never put a password, key or connection string in a command or a
reply. Have a program move it into a file or a variable without showing it.
Why: commands and replies are saved in transcripts and logs.
