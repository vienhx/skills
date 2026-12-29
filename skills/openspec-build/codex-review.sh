#!/usr/bin/env bash
# Run one read-only Codex review. The prompt is fed on stdin from a file, so stdin
# always reaches EOF: an inherited open stdin (e.g. a background shell) makes
# `codex exec` wait forever on "Reading additional input from stdin...".
# With a session file, the first run saves the Codex session id there and later runs
# resume that session, so Codex keeps what it already read instead of reading it again.
# A new session also gets review-rules.md (next to this script) appended to the prompt; a resumed one already has it.
# The effort (low | medium | high) is passed explicitly so the global Codex config does not decide it.
# Usage: codex-review.sh <model> <effort> <prompt-file> <out-file> [session-file] [timeout, default 30m]
# Exit 124 means Codex hit the timeout; exit 3 means resuming the saved session failed.
set -euo pipefail

if [ "$#" -lt 4 ]; then
  echo "usage: $(basename "$0") <model> <effort> <prompt-file> <out-file> [session-file] [timeout]" >&2
  exit 2
fi

model="$1"
effort="$2"
prompt_file="$3"
out_file="$4"
session_file="${5:-}"
limit="${6:-30m}"
rules_file="$(cd "$(dirname "$0")" && pwd)/review-rules.md"
effort_opt="model_reasoning_effort=\"$effort\""

if [ ! -f "$prompt_file" ]; then
  echo "prompt file not found: $prompt_file" >&2
  exit 2
fi

if [ ! -f "$rules_file" ]; then
  echo "review rules not found: $rules_file" >&2
  exit 2
fi

# The prompt for a new session: the prompt file, then the reading rules.
full_prompt() { cat "$prompt_file"; echo; cat "$rules_file"; }

if [ -z "$session_file" ]; then
  timeout "$limit" codex exec -m "$model" -c "$effort_opt" -s read-only -o "$out_file" - < <(full_prompt)
  exit 0
fi

session_id=""
[ -s "$session_file" ] && session_id="$(tr -d '[:space:]' < "$session_file")"

if [ -n "$session_id" ]; then
  # resume has no -s flag, so force read-only through the config override.
  status=0
  timeout "$limit" codex exec resume -m "$model" -c "$effort_opt" -c 'sandbox_mode="read-only"' \
    -o "$out_file" "$session_id" - < "$prompt_file" > /dev/null || status=$?
  if [ "$status" -ne 0 ]; then
    [ "$status" -eq 124 ] && exit 124
    echo "resume of session $session_id failed (exit $status)" >&2
    exit 3
  fi
  echo "resumed session $session_id"
  exit 0
fi

# New session: --json prints events on stdout; keep only the session id.
events="$(mktemp)"
trap 'rm -f "$events"' EXIT
timeout "$limit" codex exec --json -m "$model" -c "$effort_opt" -s read-only -o "$out_file" - < <(full_prompt) > "$events"
session_id="$(grep -m1 '"thread.started"' "$events" | sed -n 's/.*"thread_id":"\([^"]*\)".*/\1/p')"
if [ -n "$session_id" ]; then
  printf '%s\n' "$session_id" > "$session_file"
  echo "new session $session_id"
else
  echo "warning: no session id found; the next round starts a new session" >&2
fi
