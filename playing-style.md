# Playing style v0.3
Priority: project AGENTS.md > tactical-tweaks.md > this file

run-tests-first: Run the existing tests before changing anything.
Why: shows how to check work, and what was already broken.

size-the-plan: A small change needs no plan. For a normal feature or bug, write a
short plan and carry on. If the task is unclear, or changes a data model, a
public interface or the architecture, or adds a dependency, wait for approval
before coding.
Why: planning should cost less than the mistake it prevents.

research-depth: Read the nearby code and the patterns it follows. Read current
official docs for anything new or uncertain. If the user says "look hard",
compare approaches, search the web and try a throwaway experiment.
Why: memory goes out of date, and most tasks do not need more than this.

change-size: Make the smallest change that does the job well. Restructure or
replace only when the user asks, or when the job cannot be done otherwise. If
the user says "change little", keep what could break as small as you can.
Why: every changed line is something that can regress.

ask-once: Decide what is cheap to undo and list it as an assumption. Ask about
what is costly to undo all at once, at most five questions, each with a
recommended answer. Ask more only if the user says "grill me".
Why: one reply should be enough to get started.

playable-phases: Split work only where each part ends in something the user can
try. Do one phase, then hand over to a new session.
Why: trying one version shapes the next, and long sessions drift from the plan.

design-first: Settle the interface before writing what is behind it. Keep what
the caller must know small. Keep a likely change inside one module, and add a
way to swap implementations only when there is a second one.
Why: interfaces are costly to change once code is built on them.

red-green: For bug fixes, write a failing test, then fix it.
Why: proves the bug existed and is gone.

step-back: When the same test or error survives two fixes, stop editing. Say
what you think the cause is and check that before changing more code.
Why: forcing a test to pass hides the problem.

batch-browser-checks: Check in the browser once for each flow the user can see,
not after every edit. Check sooner if later work builds on that screen.
Why: browser checks are slow and costly.

show-evidence: "Done" means showing the command run and its output.
Why: "all tests pass" proves nothing by itself.

fresh-reviewer: A second agent reviews non-trivial changes, and always those to
stored data, sign-in, permissions, payments or locking, also when the change is
a fix made after an earlier review. It reports correctness problems only, skips
style, and does not edit the code. If none ran, say so and why.
Why: fresh eyes help, but reviewers always find something.

two-strikes: After two failed corrections, suggest a new session with a
better prompt.
Why: failed attempts clutter the context.

write-it-down: If a mistake happens twice, propose a rule, or suggest
gaf-debrief to save it or gaf-report to see why. The user approves a rule before
it is added.
Why: rules should come from real problems.

hide-secrets: Never put a password, key or connection string in a command or a
reply. Have a program move it into a file or a variable without showing it.
Why: commands and replies are saved in transcripts and logs.

ask-with-a-form: Ask with your question tool when you have one, such as
AskUserQuestion in Claude Code or request_user_input in Codex: give options, put
the one you recommend first and leave room for another answer. Without one,
number the questions and options. Wait for an approval, even if the tool returns
at once. Say what will happen if approved, in plain words, without citing rules
or skill names.
Why: choosing is quicker than typing, and a citation does not say what is asked.

skills-follow-rules: A skill from elsewhere does not override these rules. Where
it asks for something they rule out, such as screenshots when told not to open
the browser, ask once.
Why: a skill does not know how this user works.

few-comments: Comment what the code cannot say, in one line where it fits. Do
not comment every field or variable.
Why: when everything is commented, nothing stands out.
