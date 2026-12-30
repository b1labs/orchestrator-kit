#!/usr/bin/env bash
# post-edit.sh: Claude Code PostToolUse hook. Warns the model when rules.md, state.md or inbox.md
# of the Orchestrator folder was edited and `orch check` has findings. Never blocks (always exit 0).
#
# Usage: hook JSON on stdin (tool_input.file_path); no arguments.
set -uo pipefail

HERE="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)"
ORCH="$HERE/../bin/orch"

input="$(cat)"

# Extract tool_input.file_path with jq, else python3. Empty when unavailable.
if command -v jq >/dev/null 2>&1; then
  path="$(jq -r '.tool_input.file_path // empty' <<<"$input" 2>/dev/null)"
elif command -v python3 >/dev/null 2>&1; then
  path="$(python3 -c 'import json,sys
try:
    print(json.load(sys.stdin).get("tool_input", {}).get("file_path", ""))
except Exception:
    pass' <<<"$input" 2>/dev/null)"
else
  path=""
fi

case "$path" in
  */.orchestrator/rules.md | */.orchestrator/state.md | */.orchestrator/inbox.md | \
    .orchestrator/rules.md | .orchestrator/state.md | .orchestrator/inbox.md) ;;
  *) exit 0 ;;
esac

findings="$("$ORCH" --dir "$(dirname "$path")" check --brief --no-git 2>/dev/null)" || true
[[ -n "$findings" ]] || exit 0

msg="orch check after editing $(basename "$path") (warning only, fix before handover):
$findings"

# Documented way to add context after a tool ran: hookSpecificOutput.additionalContext.
if command -v jq >/dev/null 2>&1; then
  jq -n --arg c "$msg" '{hookSpecificOutput: {hookEventName: "PostToolUse", additionalContext: $c}}'
else
  python3 -c 'import json,sys
print(json.dumps({"hookSpecificOutput": {"hookEventName": "PostToolUse", "additionalContext": sys.argv[1]}}))' "$msg"
fi
exit 0
