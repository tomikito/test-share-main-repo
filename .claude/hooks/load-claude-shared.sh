#!/usr/bin/env bash
# SessionStart hook: make sure the shared rules in .claude-shared reach the session.
#
# CLAUDE.md imports @.claude-shared/CLAUDE.md, but a new git worktree starts with
# that submodule empty, so the import finds nothing. This hook fetches the
# submodule in the session's checkout and prints the rules into the session.
#
# Desktop worktree sessions run hooks from the main checkout, and
# CLAUDE_PROJECT_DIR points there, so the session's own folder is taken from
# the "cwd" field of the hook input instead.
#
# Always exits 0, so it never stops a session from starting.

rules=.claude-shared/CLAUDE.md

input=$(cat)
dir=$(printf '%s' "$input" | tr -d '\r\n' \
  | sed -n 's/.*"cwd"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' \
  | sed 's/\\\\/\//g')
[ -n "$dir" ] || dir=$CLAUDE_PROJECT_DIR

cd "$dir" 2>/dev/null || exit 0
root=$(git rev-parse --show-toplevel 2>/dev/null) || exit 0
cd "$root" || exit 0

# Already there: the CLAUDE.md import has loaded the rules.
[ -f "$rules" ] && exit 0

git submodule update --init --quiet -- .claude-shared >/dev/null 2>&1
if [ -f "$rules" ]; then
  cat "$rules"
  exit 0
fi

# The fetch failed: fall back to the main checkout's copy, if it has one.
if [ -n "$CLAUDE_PROJECT_DIR" ] && [ -f "$CLAUDE_PROJECT_DIR/$rules" ]; then
  echo "Note: the .claude-shared submodule could not be fetched in this checkout, so these shared rules come from $CLAUDE_PROJECT_DIR."
  echo
  cat "$CLAUDE_PROJECT_DIR/$rules"
  exit 0
fi

echo "Warning: the .claude-shared submodule could not be fetched, so the shared rules in $rules are not loaded. Tell the user, and suggest running: git submodule update --init -- .claude-shared"
exit 0
