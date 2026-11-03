#!/usr/bin/env bash
# Symlink every skill in this repo into the Claude skills dir so edits here are live.
set -euo pipefail

repo_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
target_dir="${CLAUDE_SKILLS_DIR:-$HOME/.claude/skills}"

mkdir -p "$target_dir"

for skill in "$repo_dir"/skills/*/; do
  skill="${skill%/}"
  name="$(basename "$skill")"
  link="$target_dir/$name"

  if [ -L "$link" ]; then
    if [ "$(readlink "$link")" = "$skill" ]; then
      echo "ok      $name"
      continue
    fi
    ln -sfn "$skill" "$link"
    echo "relink  $name"
  elif [ -e "$link" ]; then
    echo "skip    $name ($link exists and is not a symlink)" >&2
  else
    ln -s "$skill" "$link"
    echo "link    $name"
  fi
done
