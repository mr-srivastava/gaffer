# shellcheck shell=bash
# Where Claude Code and Codex keep their files. lib/folders.py says the same
# for Python, and the tests check that they agree. Works with bash 3.2.
claude_folder() { printf '%s\n' "${CLAUDE_CONFIG_DIR:-$HOME/.claude}"; }
codex_folder() { printf '%s\n' "${CODEX_HOME:-$HOME/.codex}"; }
