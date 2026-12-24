"""Turns gaffer's rules on or off for sessions that run no workflow.

Usage: always.py on|off|status

Claude Code gets SessionStart hooks. Codex hooks have to be trusted by hand, so
Codex gets a section in its AGENTS.md instead.
"""
import json
import os
import re
import shutil
import sys
import tempfile

# -I leaves the script's own folder off the path.
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.dont_write_bytecode = True
from folders import claude_folder, codex_folder

CLAUDE = claude_folder()
CODEX = codex_folder()
SETTINGS = os.path.join(CLAUDE, "settings.json")
AGENTS = os.path.join(CODEX, "AGENTS.md")

# One hook for each part, because Claude Code limits each one's output.
RULES = "~/.gaffer/bin/rules plain "
COMMANDS = [RULES + part for part in ("style", "habits", "project")]
# Any part, so that hooks from an earlier gaffer are still known as its own.
OURS = re.compile(re.escape(RULES) + r"[a-z]+")

START = "<!-- GAFFER_START -->"
END = "<!-- GAFFER_END -->"
SECTION = f"""{START}
## gaffer

Before changing files or running commands in a project, run
`~/.gaffer/bin/rules plain` once per session and follow what it prints. Skip
this when a `$gaf-*` command is running, since it loads the rules itself.
{END}
"""


class Refused(Exception):
    """A file gaffer will not change, because it cannot tell what it would lose."""


def read(path):
    try:
        with open(path) as f:
            return f.read()
    except FileNotFoundError:
        return ""


def write(path, text):
    """Replaces the file in one step, keeping its permissions and any link."""
    path = os.path.realpath(path)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    handle, temporary = tempfile.mkstemp(dir=os.path.dirname(path), prefix=".gaffer-")
    with os.fdopen(handle, "w") as f:
        f.write(text)
    if os.path.exists(path):
        shutil.copymode(path, temporary)
    else:
        os.chmod(temporary, 0o644)
    os.replace(temporary, path)


def well_formed(groups):
    return isinstance(groups, list) and all(
        isinstance(g, dict)
        and isinstance(g.get("hooks", []), list)
        and all(isinstance(h, dict) for h in g.get("hooks", []))
        for g in groups
    )


def settings():
    text = read(SETTINGS)
    if not text.strip():
        return {}
    try:
        data = json.loads(text)
    except ValueError:
        raise Refused(f"{SETTINGS} is not valid JSON, it was not changed")
    hooks = data.get("hooks", {}) if isinstance(data, dict) else None
    if not isinstance(hooks, dict) or not well_formed(hooks.get("SessionStart", [])):
        raise Refused(f"{SETTINGS} has an unexpected shape, it was not changed")
    return data


def ours(hook):
    command = hook.get("command")
    return isinstance(command, str) and bool(OURS.fullmatch(command))


def without_ours(groups):
    kept = []
    for group in groups:
        hooks = group.get("hooks", [])
        rest = [h for h in hooks if not ours(h)]
        if len(rest) == len(hooks):
            kept.append(group)
        elif rest:
            kept.append({**group, "hooks": rest})
    return kept


def hooks_on(data):
    groups = data.get("hooks", {}).get("SessionStart", [])
    return sorted(h["command"] for g in groups for h in g.get("hooks", []) if ours(h))


def set_claude(on):
    data = settings()
    before = json.dumps(data)
    groups = without_ours(data.get("hooks", {}).get("SessionStart", []))
    if on:
        groups.append({"hooks": [{"type": "command", "command": c} for c in COMMANDS]})
    if groups:
        data.setdefault("hooks", {})["SessionStart"] = groups
    elif "hooks" in data:
        data["hooks"].pop("SessionStart", None)
        if not data["hooks"]:
            del data["hooks"]
    if json.dumps(data) == before:
        return
    write(SETTINGS, json.dumps(data, indent=2) + "\n")
    print(f"{'added' if on else 'removed'} hooks: {SETTINGS}")


def agents():
    text = read(AGENTS)
    starts, ends = text.count(START), text.count(END)
    if starts != ends or starts > 1 or (starts and text.index(END) < text.index(START)):
        raise Refused(f"{AGENTS} has damaged gaffer markers, it was not changed")
    return text


def set_codex(on):
    text = agents()
    rest = text
    if START in text:
        # Take out the section and the blank line added before it, nothing else.
        head, _, tail = text.partition(START)
        if head.endswith("\n\n"):
            head = head[:-1]
        rest = head + tail.partition(END)[2].removeprefix("\n")
    if on:
        gap = "" if not rest else "\n" if rest.endswith("\n") else "\n\n"
        rest += gap + SECTION
    if rest == text:
        return
    write(AGENTS, rest)
    print(f"{'added' if on else 'removed'} section: {AGENTS}")


def status():
    found = hooks_on(settings())
    codex = START in agents()
    if found and found != sorted(COMMANDS):
        print(f"FIX   {SETTINGS} has old or missing gaffer hooks, run always-on.sh")
        return 1
    where = [name for name, on in (("Claude Code", found), ("Codex", codex)) if on]
    print(f"note  rules in plain sessions: {', '.join(where) or 'off'}")
    return 0


def main(argv):
    if argv not in (["on"], ["off"], ["status"]):
        print("usage: always.py on|off|status", file=sys.stderr)
        return 2
    try:
        if argv == ["status"]:
            return status()
        on = argv == ["on"]
        if on:
            # Check both first, so that a bad file does not leave half of it on.
            settings()
            agents()
    except Refused as problem:
        print(f"FIX   {problem}", file=sys.stderr)
        return 1
    failed = 0
    # Turning off looks in both places, even if a tool has since been removed.
    for change, folder, tool in ((set_claude, CLAUDE, "claude"), (set_codex, CODEX, "codex")):
        if on and not os.path.isdir(folder) and not shutil.which(tool):
            continue
        try:
            change(on)
        except Refused as problem:
            print(f"FIX   {problem}", file=sys.stderr)
            failed = 1
    return failed


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
