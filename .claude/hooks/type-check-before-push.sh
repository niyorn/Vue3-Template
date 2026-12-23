#!/bin/bash

# Run the TypeScript type check (vue-tsc) before Claude Code pushes
# This hook runs before every Bash tool call and only acts on `git push`
#
# Type errors block the push and are reported back to Claude so it can fix them

# Extract the command from JSON input (passed via stdin)
COMMAND=$(jq -r '.tool_input.command // empty')

# Match `git push`, also inside chained commands and with global options (git -C <dir> push)
GIT_PUSH='(^|[^[:alnum:]_.-])git([[:space:]]+(-[Cc][[:space:]]+[^[:space:]]+|-[^[:space:]]+))*[[:space:]]+push([^[:alnum:]_-]|$)'

if ! grep -qE "$GIT_PUSH" <<< "$COMMAND"; then
  exit 0
fi

cd "$CLAUDE_PROJECT_DIR" || exit 2

if ! TYPE_OUTPUT=$(npm run --silent type-check 2>&1); then
  jq -n --arg output "$TYPE_OUTPUT" '{
    hookSpecificOutput: {
      hookEventName: "PreToolUse",
      permissionDecision: "deny",
      permissionDecisionReason: ("Push blocked: the type check failed. Fix the errors below, commit the fix, then push again. Do not bypass this check.\n\n" + $output)
    }
  }'
fi

exit 0
