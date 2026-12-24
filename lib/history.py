"""Reads Claude Code history. Run it through bin/history.

Claude Code stores one JSON object per line in
~/.claude/projects/<folder>/<session>.jsonl. The format is not documented, so
anything that is not understood is skipped.
"""

import argparse
import collections
import datetime
import json
import os
import re
import shutil
import subprocess
import sys

# -I leaves the script's own folder off the path.
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.dont_write_bytecode = True
from folders import claude_folder

MESSAGE_LIMIT = 500  # characters kept of one message
PART_LIMIT = 24000  # characters in one part, small enough to print whole
REFUSED = "The user doesn't want to proceed with this tool use"

EXTENSIONS = {
    ".py": "python", ".tsx": "react", ".jsx": "react", ".ts": "typescript",
    ".js": "javascript", ".mjs": "javascript", ".cjs": "javascript",
    ".swift": "swift", ".go": "go", ".rs": "rust", ".sh": "shell",
    ".kt": "kotlin", ".rb": "ruby", ".java": "java", ".svelte": "svelte",
    ".vue": "vue",
}


def claude_projects():
    return os.path.join(os.environ.get("GAFFER_CLAUDE_DIR") or claude_folder(), "projects")


def extract_folder():
    cache = os.environ.get("XDG_CACHE_HOME") or os.path.expanduser("~/.cache")
    return os.path.join(cache, "gaffer", "history")


# --- removing secrets


def secret_patterns():
    with open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "secrets.regex")) as f:
        known = f.read().strip()
    return [
        (re.compile(known), " [secret]"),
        (re.compile(r"\b[a-z][a-z0-9+.-]*://[^/\s:@]+:[^/\s@]+@\S+", re.I), "[connection string]"),
        (re.compile(r"(?i)\b([\w-]*(?:password|passwd|secret|token|api[_-]?key)[\w-]*)(\s*[:=]\s*)\S+"), r"\1\2[secret]"),
        (re.compile(r"\b[\w.+-]+@[\w-]+\.[\w.-]+\b"), "[email]"),
    ]


SECRETS = secret_patterns()


def clean_text(text):
    for pattern, replacement in SECRETS:
        text = pattern.sub(replacement, text)
    text = text.strip()
    if len(text) > MESSAGE_LIMIT:
        half = MESSAGE_LIMIT // 2
        text = text[:half] + " [... cut ...] " + text[-half:]
    return text


# --- what the user typed

NOT_TYPED = re.compile(
    r"<(system-reminder|artifact-view-context|task-notification|local-command-stdout|"
    r"local-command-caveat|bash-stdout|bash-stderr|bash-input|side-sessions-event|"
    r"ci-monitor-event|agent-message|create-pr-command)\b[^>]*>.*?</\1[^>]*>",
    re.S,
)
PASTED = re.compile(r"<pasted_content\b[^>]*>.*?</pasted_content[^>]*>", re.S)
COMMAND = re.compile(r"<command-name>\s*(/?[^<]+?)\s*</command-name>")
ARGUMENTS = re.compile(r"<command-args>(.*?)</command-args>", re.S)


def typed_text(entry):
    """The words the user typed in this entry, or "" if there are none."""
    if entry.get("type") != "user":
        return ""
    if any(entry.get(k) for k in ("isMeta", "isSidechain", "isCompactSummary", "isVisibleInTranscriptOnly")):
        return ""
    if "toolUseResult" in entry:
        return ""
    origin = entry.get("origin")
    if isinstance(origin, dict) and origin.get("kind") not in (None, "human"):
        return ""
    content = (entry.get("message") or {}).get("content")
    if isinstance(content, list):
        content = "\n".join(
            b.get("text", "") for b in content if isinstance(b, dict) and b.get("type") == "text"
        )
    if not isinstance(content, str):
        return ""
    command = COMMAND.search(content)
    if command:
        arguments = ARGUMENTS.search(content)
        name = "/" + command.group(1).lstrip("/")
        return (name + " " + (arguments.group(1) if arguments else "")).strip()
    content = PASTED.sub(" [pasted text] ", content)
    content = NOT_TYPED.sub(" ", content)
    content = re.sub(r"<artifact-content-authored-by-others\s*/>|\[Image[^\]]*\]", " ", content)
    content = content.strip()
    if content.startswith("[Request interrupted") or content.startswith("Caveat:"):
        return ""
    return content


# --- the stacks of a project


def stacks_from_names(names):
    count = collections.Counter(EXTENSIONS.get(os.path.splitext(n)[1].lower()) for n in names)
    count.pop(None, None)
    return count


def stacks_of_folder(folder):
    """The stacks of the project in a folder, from its files."""
    try:
        listed = subprocess.run(
            ["git", "-C", folder, "ls-files", "-co", "--exclude-standard"],
            capture_output=True, text=True, timeout=20,
        )
    except (OSError, subprocess.SubprocessError):
        return []
    if listed.returncode != 0:
        return []
    names = listed.stdout.splitlines()
    found = set(stacks_from_names(names))
    for name in names:
        base = os.path.basename(name)
        if base == "package.json":
            try:
                with open(os.path.join(folder, name), errors="replace") as f:
                    if re.search(r'"(react|next|react-native)"\s*:', f.read()):
                        found.add("react")
            except OSError:
                pass
        elif base in ("pyproject.toml", "setup.py", "requirements.txt"):
            found.add("python")
    return sorted(found)


# --- sessions


class Session:
    def __init__(self, path):
        self.id = os.path.basename(path)[: -len(".jsonl")]
        self.project = ""
        self.cwd = ""
        self.started = ""
        self.ended = ""
        self.messages = []
        self.files = set()
        self.interrupted = 0
        self.refused = 0
        self.failed_commands = 0
        self.asked = 0
        self.took_recommendation = 0
        with open(path, errors="replace") as f:
            for line in f:
                try:
                    entry = json.loads(line)
                    if isinstance(entry, dict):
                        self.read(entry)
                except (ValueError, AttributeError, TypeError):
                    continue

    def read(self, entry):
        kind = entry.get("type")
        if kind not in ("user", "assistant") or entry.get("isSidechain"):
            return
        stamp = entry.get("timestamp") or ""
        if stamp:
            self.started = self.started or stamp
            self.ended = stamp
        if not self.cwd and entry.get("cwd"):
            self.cwd = entry["cwd"].split("/.claude/worktrees/")[0]
            self.project = os.path.basename(self.cwd.rstrip("/"))
            # Throwaway folders that Claude names by date are one project.
            self.project = re.sub(r"^scratch-\d{4}-\d\d-\d\d-[0-9a-f]+$", "scratch", self.project)
        content = (entry.get("message") or {}).get("content")
        blocks = content if isinstance(content, list) else []
        if kind == "assistant":
            for block in blocks:
                if block.get("type") == "tool_use" and block.get("name") in ("Edit", "Write", "NotebookEdit"):
                    self.files.add(str((block.get("input") or {}).get("file_path", "")))
            return
        for block in blocks:
            if block.get("type") == "tool_result" and block.get("is_error"):
                if REFUSED in json.dumps(block.get("content")):
                    self.refused += 1
                else:
                    self.failed_commands += 1
            elif block.get("type") == "text" and block.get("text", "").startswith("[Request interrupted"):
                self.interrupted += 1
        if isinstance(content, str) and content.startswith("[Request interrupted"):
            self.interrupted += 1
        self.read_answers(entry.get("toolUseResult"))
        text = clean_text(typed_text(entry))
        if text:
            self.messages.append(text)

    def read_answers(self, result):
        if not isinstance(result, dict) or not isinstance(result.get("answers"), dict):
            return
        for question, answer in result["answers"].items():
            self.asked += 1
            answer = str(answer)
            if "(Recommended)" in answer:
                self.took_recommendation += 1
            self.messages.append(clean_text("(asked: %s) %s" % (question, answer)))

    @property
    def uses_gaffer(self):
        return any(re.match(r"[/$]gaf-", m) for m in self.messages)

    def stacks(self, cache):
        edited = stacks_from_names(self.files)
        if edited:
            return sorted(name for name, _ in edited.most_common(3))
        if self.cwd not in cache:
            cache[self.cwd] = stacks_of_folder(self.cwd) if os.path.isdir(self.cwd) else []
        return cache[self.cwd]


def since_date(value):
    if not value:
        return ""
    if value.isdigit():
        return (datetime.date.today() - datetime.timedelta(days=int(value))).isoformat()
    try:
        return datetime.date.fromisoformat(value).isoformat()
    except ValueError:
        sys.exit("history: --since takes a number of days or a date like 2026-01-31")


def sessions(args):
    wanted = args.session
    if wanted == "current":
        wanted = os.environ.get("CLAUDE_CODE_SESSION_ID")
        if not wanted:
            sys.exit("history: the current session is not known here, use --last 1")
    since = since_date(args.since)
    found = []
    root = claude_projects()
    for folder in sorted(os.listdir(root)) if os.path.isdir(root) else []:
        path = os.path.join(root, folder)
        if not os.path.isdir(path):
            continue
        # Only the files at this level: subagent sessions are in folders below.
        for name in sorted(os.listdir(path)):
            if not name.endswith(".jsonl") or (wanted and name != wanted + ".jsonl"):
                continue
            session = Session(os.path.join(path, name))
            if not session.messages or (since and session.ended[:10] < since):
                continue
            if args.project and session.project not in args.project:
                continue
            if session.project in args.exclude:
                continue
            found.append(session)
    found.sort(key=lambda s: s.ended)
    if args.last:
        found = found[-args.last:]
    return found


# --- commands


def by_project(found):
    projects = collections.defaultdict(list)
    for session in found:
        projects[session.project or "unknown"].append(session)
    return sorted(projects.items(), key=lambda item: -len(item[1]))


def totals(group, cache):
    stacks = sorted({stack for s in group for stack in s.stacks(cache)})
    return (
        "sessions %d (%d with gaffer), %s to %s, stacks: %s\n"
        "messages %d, interrupted %d, refused %d, failed commands %d, "
        "questions answered %d (%d took the recommendation)"
        % (
            len(group), sum(s.uses_gaffer for s in group),
            min(s.started for s in group)[:10], max(s.ended for s in group)[:10],
            ", ".join(stacks) or "unknown",
            sum(len(s.messages) for s in group), sum(s.interrupted for s in group),
            sum(s.refused for s in group), sum(s.failed_commands for s in group),
            sum(s.asked for s in group), sum(s.took_recommendation for s in group),
        )
    )


def digest(session, cache):
    head = "### session %s, %s, stacks: %s%s\n" % (
        session.id[:8], session.started[:10], ", ".join(session.stacks(cache)) or "unknown",
        ", used gaffer" if session.uses_gaffer else "",
    )
    head += "interrupted %d, refused %d, failed commands %d\n" % (
        session.interrupted, session.refused, session.failed_commands,
    )
    return head + "".join("- %s\n" % m.replace("\n", "\n  ") for m in session.messages)


def parts(found, cache):
    """Splits the digests into parts, one project at a time."""
    for project, group in by_project(found):
        header = "## project %s\n" % project
        part = header
        for session in group:
            text = digest(session, cache)
            while text:
                room = PART_LIMIT - len(part)
                if len(text) <= room:
                    part, text = part + text, ""
                elif part != header:
                    yield part
                    part = header
                else:  # one session longer than a part
                    part, text = part + text[:room], text[room:]
        if part != header:
            yield part


def private_write(path, text):
    with os.fdopen(os.open(path, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600), "w") as f:
        f.write(text)


def stats(args):
    found, cache = sessions(args), {}
    if not found:
        print("no sessions found in %s" % claude_projects())
        return
    for project, group in by_project(found):
        print("%s: %s" % (project, totals(group, cache)))
    print("all: %s" % totals(found, cache))


def extract(args):
    found, cache = sessions(args), {}
    if not found:
        sys.exit("history: no sessions found in %s" % claude_projects())
    folder = extract_folder()
    shutil.rmtree(folder, ignore_errors=True)
    os.makedirs(folder, mode=0o700)
    written, size = 0, 0
    for written, part in enumerate(parts(found, cache), 1):
        private_write(os.path.join(folder, "%03d.md" % written), part)
        size += len(part)
    print(totals(found, cache))
    print("wrote %d parts, about %d thousand tokens, to %s" % (written, size // 4000 + 1, folder))
    print("read them with: history show 1 ... history show %d" % written)


def show(args):
    path = os.path.join(extract_folder(), "%03d.md" % args.number)
    if not os.path.isfile(path):
        sys.exit("history: there is no part %d, run: history extract" % args.number)
    with open(path) as f:
        sys.stdout.write(f.read())


def clean(args):
    shutil.rmtree(extract_folder(), ignore_errors=True)
    print("removed the extract")


def stacks(args):
    print("\n".join(stacks_of_folder(args.folder)))


def main():
    parser = argparse.ArgumentParser(prog="history")
    commands = parser.add_subparsers(dest="command", required=True)
    for name, run in (("stats", stats), ("extract", extract)):
        command = commands.add_parser(name)
        command.add_argument("--since")
        command.add_argument("--project", action="append", default=[])
        command.add_argument("--exclude", action="append", default=[])
        command.add_argument("--last", type=int)
        command.add_argument("--session")
        command.set_defaults(run=run)
    command = commands.add_parser("show")
    command.add_argument("number", type=int)
    command.set_defaults(run=show)
    commands.add_parser("clean").set_defaults(run=clean)
    command = commands.add_parser("stacks")
    command.add_argument("folder")
    command.set_defaults(run=stacks)
    args = parser.parse_args()
    args.run(args)


if __name__ == "__main__":
    main()
