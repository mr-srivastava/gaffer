"""Where Claude Code and Codex keep their files, as bin/folders.sh says it."""
import os


def claude_folder():
    return os.environ.get("CLAUDE_CONFIG_DIR") or os.path.expanduser("~/.claude")


def codex_folder():
    return os.environ.get("CODEX_HOME") or os.path.expanduser("~/.codex")
