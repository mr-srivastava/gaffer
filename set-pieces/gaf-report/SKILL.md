---
name: gaf-report
description: Report on a session or a few, on how you worked and where gaffer got in your way.
disable-model-invocation: true
argument-hint: "[this session | project | filters]"
allowed-tools: Bash(~/.gaffer/bin/rules:*) Bash(~/.gaffer/bin/history:*)
---

# Match report

1. Run `~/.gaffer/bin/rules history` as a command on its own, and follow what
   it prints. Do not read those files yourself.
2. Pick the sessions from the request, adding `--from codex` or `--from both`
   for Codex sessions:
   - "this session": `--session current`
   - otherwise, the recent sessions of this project: `--project NAME --last 5`,
     where NAME is the project folder's name
3. Extract those sessions and read all of them.
   Leave the messages that only asked for this report out of your judgement.
   For this session, also use what you saw happen.
4. Report, briefly and with evidence:
   - **The match:** what was asked for and what came of it.
   - **What cost you:** what the user corrected, repeated, refused or stopped.
   - **Your game:** at most 3 things the user could do differently.
   - **Gaffer's game:** where a gaffer rule or workflow got in the way or was
     missing. If gaffer was not used, say what it should have done.
   - **To share:** the gaffer points again, ready to paste into a session in the
     gaffer repo. Counts and behavior only: no code, project names, file paths
     or quotes.
5. Ask whether to save the report. If yes, write it to
   `reports/YYYY-MM-DD-name.md` in the profile folder. If an opinion or habit
   looks wrong, suggest running `gaf-profile`; do not edit the profile here.
6. Run `~/.gaffer/bin/history clean`.
