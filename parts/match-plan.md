# Match plan

The opinions decide how much to plan, when to ask and how to split work. This
says where the plan lives and what it holds.

## The plan

The plan is the task note, `tasks/YYYY-MM-DD-name.md`. If the project's
`AGENTS.md` says where plans go, such as in issues, put the plan there, and ask
before creating anything outside the repository. A squad agent still writes the
note. When a task needs a plan, write it before the code, and commit it if it is
a file. Keep it near one page,
under these headings:

- **Goal:** what should work, how to tell, and what is out of scope.
- **Branch:** the branch and its base branch.
- **Phases:** each with what the user can try at its end. Detail the current
  one and give each later one a line.
- **Interface:** what other code will call, as signatures and types with no
  bodies. Say what the caller must know, what the caller decides, which
  existing code does part of this and what is likely to change.
- **Assumptions:** what you decided without asking.
- **Decisions, Evidence, Open questions:** filled in as you go.

Leave out a heading that does not apply.

The user's request can turn research depth or change size up or down for one
task. If you choose a different level yourself, say which and why in the plan,
or in your answer when there is no plan.

## Keeping to it

Read the plan again before each phase. If it turns out to be wrong, say what
you found and change the plan first. If that changes the goal or an interface
the user approved, stop and ask.

Whatever the opinions say, stop and ask before deleting data or going beyond
the request. If you cannot ask questions, the task you were given is already
approved: do not wait for approval of a plan, and where you would have to ask,
stop and write the question.

## Handing over

When a phase ends and more remain, write in the note what you did, where you
left the plan and why, and what comes next. Commit it, and tell the user to
start a new session with `gaf-attack continue <note>`.

To continue, read the note before anything else, stay on its branch and do the
next phase.
