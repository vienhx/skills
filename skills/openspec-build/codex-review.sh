#!/usr/bin/env bash
# Run one read-only Codex review. The prompt is fed on stdin from a file, so stdin
# always reaches EOF: an inherited open stdin (e.g. a background shell) makes
# `codex exec` wait forever on "Reading additional input from stdin...".
# Usage: codex-review.sh <model> <prompt-file> <out-file> [timeout, default 30m]
# Exit 124 means Codex hit the timeout.
set -euo pipefail

if [ "$#" -lt 3 ]; then
  echo "usage: $(basename "$0") <model> <prompt-file> <out-file> [timeout]" >&2
  exit 2
fi

model="$1"
prompt_file="$2"
out_file="$3"
limit="${4:-30m}"

if [ ! -f "$prompt_file" ]; then
  echo "prompt file not found: $prompt_file" >&2
  exit 2
fi

timeout "$limit" codex exec -m "$model" -s read-only -o "$out_file" - < "$prompt_file"
