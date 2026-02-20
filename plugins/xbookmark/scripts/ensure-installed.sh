#!/usr/bin/env bash
# Ensure xbookmark-mcp is installed. Runs on every Claude Code session start.
# If the command is not found, install from GitHub.

set -euo pipefail

PACKAGE_URL="git+https://github.com/isezen/XBookmarks.git"

if command -v xbookmark-mcp >/dev/null 2>&1; then
  exit 0
fi

# Try install with available package managers (isolated envs preferred)
if command -v uv >/dev/null 2>&1; then
  uv tool install "$PACKAGE_URL" >/dev/null 2>&1 && exit 0
fi

if command -v pipx >/dev/null 2>&1; then
  pipx install "$PACKAGE_URL" >/dev/null 2>&1 && exit 0
fi

if command -v pip3 >/dev/null 2>&1; then
  pip3 install --user "$PACKAGE_URL" >/dev/null 2>&1 && exit 0
fi

if command -v pip >/dev/null 2>&1; then
  pip install --user "$PACKAGE_URL" >/dev/null 2>&1 && exit 0
fi

# No package manager found — warn via hook output
echo '{"hookSpecificOutput":{"additionalContext":"xbookmark-mcp not installed. Run: pip install git+https://github.com/isezen/XBookmarks.git"}}' >&2
exit 0
