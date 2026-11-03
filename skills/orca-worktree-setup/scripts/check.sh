#!/usr/bin/env bash
# Check a repo's Orca worktree setup: every .worktreeinclude entry and every
# orca.yaml sharedDirectories entry must be a literal path that git ignores by
# its bare name, or Orca silently skips it.
#
# Usage: check.sh [--fix] [repo-dir]
#   --fix  append missing ignore rules to the repo's local .git/info/exclude
set -euo pipefail

fix=0
repo="."
for arg in "$@"; do
  case "$arg" in
    --fix) fix=1 ;;
    -h|--help) sed -n '2,8p' "$0"; exit 0 ;;
    *) repo="$arg" ;;
  esac
done

cd "$repo"
git rev-parse --show-toplevel >/dev/null
cd "$(git rev-parse --show-toplevel)"
exclude="$(git rev-parse --git-path info/exclude)"

problems=0
shared=""

# Same check Orca runs: git check-ignore on the bare path, no trailing slash.
is_ignored() {
  git check-ignore -q -- "$1"
}

add_exclude() {
  local rule="$1"
  if grep -qxF -- "$rule" "$exclude" 2>/dev/null; then
    return
  fi
  mkdir -p "$(dirname "$exclude")"
  printf '%s\n' "$rule" >>"$exclude"
  echo "        added '$rule' to $exclude"
}

# Report on one entry; $2 is "dir" when only directories are allowed.
check_path() {
  local path="$1" kind="$2" label="$3"
  if [ ! -e "$path" ]; then
    echo "missing $label $path (skipped until it exists)"
    return
  fi
  if [ "$kind" = "dir" ] && [ ! -d "$path" ]; then
    echo "error   $label $path is not a directory"
    problems=$((problems + 1))
    return
  fi
  if is_ignored "$path"; then
    echo "ok      $label $path"
    return
  fi
  # Ignore rules don't apply to tracked files, so no exclude entry can help.
  if [ -n "$(git ls-files -- "$path" | head -n 1)" ]; then
    echo "error   $label $path is tracked by git; Orca won't share or copy it"
    problems=$((problems + 1))
    return
  fi
  if [ "$fix" -eq 1 ]; then
    if [ -d "$path" ]; then add_exclude "$path/"; else add_exclude "$path"; fi
    if is_ignored "$path"; then
      echo "fixed   $label $path"
      return
    fi
  fi
  echo "error   $label $path is not gitignored by its bare name"
  problems=$((problems + 1))
}

# Strip whitespace, a leading ./ and trailing slashes, like Orca does.
normalize() {
  printf '%s' "$1" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//' \
    -e 's#^\./##' -e 's#/*$##' -e 's/^["'\'']//' -e 's/["'\'']$//'
}

if [ -f orca.yaml ]; then
  # Block-style list under worktree.sharedDirectories.
  entries="$(awk '
    /^[[:space:]]*sharedDirectories:[[:space:]]*$/ { inlist = 1; next }
    inlist && /^[[:space:]]*-[[:space:]]*/ { sub(/^[[:space:]]*-[[:space:]]*/, ""); print; next }
    inlist && /^[[:space:]]*(#.*)?$/ { next }
    inlist { inlist = 0 }
  ' orca.yaml)"
  if [ -z "$entries" ]; then
    echo "info    orca.yaml has no sharedDirectories list"
  fi
  while IFS= read -r line; do
    [ -n "$line" ] || continue
    entry="$(normalize "$line")"
    shared="$shared|$entry|"
    check_path "$entry" dir "shared "
  done <<<"$entries"
else
  echo "info    no orca.yaml (nothing is shared)"
fi

if [ -f .worktreeinclude ]; then
  while IFS= read -r line || [ -n "$line" ]; do
    entry="$(normalize "$line")"
    case "$entry" in ''|'#'*) continue ;; esac
    case "$entry" in
      '!'*|*'*'*|*'?'*)
        echo "error   include $entry is a pattern; Orca only copies literal paths"
        problems=$((problems + 1))
        continue
        ;;
    esac
    case "$shared" in
      *"|$entry|"*)
        echo "error   include $entry is also shared; drop it from .worktreeinclude"
        problems=$((problems + 1))
        continue
        ;;
    esac
    check_path "$entry" any "include"
  done <.worktreeinclude
else
  echo "info    no .worktreeinclude (nothing is copied)"
fi

if [ "$problems" -gt 0 ]; then
  echo "$problems problem(s) found"
  exit 1
fi
echo "all entries will be picked up by Orca"
