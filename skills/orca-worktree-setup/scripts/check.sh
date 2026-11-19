#!/usr/bin/env bash
# Check a repo's Orca worktree setup: every .worktreeinclude entry and every
# orca.yaml sharedDirectories entry must be a literal path that git ignores by
# its bare name, or Orca silently skips it.
#
# Shared folders must also be listed in permissions.additionalDirectories of
# .claude/settings.local.json, or Claude Code asks before every edit through
# the symlink because the real path is outside the worktree.
#
# Usage: check.sh [--fix] [repo-dir]
#   --fix  append missing ignore rules to the repo's local .git/info/exclude
#          and add missing shared folders to .claude/settings.local.json
set -euo pipefail

fix=0
repo="."
for arg in "$@"; do
  case "$arg" in
    --fix) fix=1 ;;
    -h|--help) sed -n '2,13p' "$0"; exit 0 ;;
    *) repo="$arg" ;;
  esac
done

cd "$repo"
git rev-parse --show-toplevel >/dev/null
cd "$(git rev-parse --show-toplevel)"
exclude="$(git rev-parse --git-path info/exclude)"
# Main checkout, even when run from a worktree; symlinks resolve to its folders.
main_root="$(cd "$(dirname "$(git rev-parse --path-format=absolute --git-common-dir)")" && pwd -P)"
settings=".claude/settings.local.json"

problems=0
shared=""
shared_list=""

# Same check Orca runs: git check-ignore on the bare path, no trailing slash.
is_ignored() {
  git check-ignore -q -- "$1"
}

# In worktrees a shared folder is a symlink, which a trailing-slash rule such
# as "openspec/" doesn't match. Check it as a symlink in a scratch work tree.
is_ignored_as_link() {
  local tmp git_dir rc=0
  tmp="$(mktemp -d)"
  git_dir="$(git rev-parse --path-format=absolute --git-common-dir)"
  [ -f .gitignore ] && cp .gitignore "$tmp/"
  mkdir -p "$tmp/$(dirname "$1")"
  ln -s "$main_root/$1" "$tmp/$1"
  (cd "$tmp" && git --git-dir="$git_dir" --work-tree="$tmp" check-ignore -q -- "$1") || rc=1
  rm -rf "$tmp"
  return "$rc"
}

ignored_for() {
  is_ignored "$1" && { [ "$2" != dir ] || is_ignored_as_link "$1"; }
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
  if ignored_for "$path" "$kind"; then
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
    # Shared folders get no trailing slash so the worktree symlink matches too.
    if [ -d "$path" ] && [ "$kind" != dir ]; then add_exclude "$path/"; else add_exclude "$path"; fi
    if ignored_for "$path" "$kind"; then
      echo "fixed   $label $path"
      return
    fi
  fi
  if [ "$kind" = dir ] && is_ignored "$path"; then
    echo "error   $label $path is ignored as a folder but not as the worktree symlink; drop the trailing slash"
  else
    echo "error   $label $path is not gitignored by its bare name"
  fi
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
    shared_list="$shared_list$entry
"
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

# Each shared folder needs a Claude Code permission, and the settings file must
# be copied into new worktrees so they inherit it.
if [ -n "$shared_list" ]; then
  if ! command -v jq >/dev/null; then
    echo "error   jq is required to check $settings"
    problems=$((problems + 1))
  else
    if [ -f "$settings" ] && ! jq -e . "$settings" >/dev/null 2>&1; then
      echo "error   perm    $settings is not valid JSON"
      problems=$((problems + 1))
    else
      while IFS= read -r entry; do
        [ -n "$entry" ] || continue
        dir="$main_root/$entry"
        if [ -f "$settings" ] && jq -e --arg d "$dir" \
          '(.permissions.additionalDirectories // []) | index($d)' "$settings" >/dev/null; then
          echo "ok      perm    $dir"
          continue
        fi
        if [ "$fix" -eq 1 ]; then
          mkdir -p .claude
          [ -f "$settings" ] || echo '{}' >"$settings"
          tmp="$(mktemp)"
          jq --arg d "$dir" \
            '.permissions.additionalDirectories = ((.permissions.additionalDirectories // []) + [$d])' \
            "$settings" >"$tmp" && mv "$tmp" "$settings"
          echo "fixed   perm    $dir added to $settings"
          continue
        fi
        echo "error   perm    $dir missing from additionalDirectories in $settings"
        problems=$((problems + 1))
      done <<<"$shared_list"
    fi
  fi
  # Copying .claude or the settings file itself both carry the permission.
  if [ -f "$settings" ] && ! grep -qxE '[[:space:]]*(\./)?\.claude(/|/settings\.local\.json)?[[:space:]]*' .worktreeinclude 2>/dev/null; then
    echo "error   perm    $settings is not copied; add .claude (or $settings if .claude is tracked) to .worktreeinclude"
    problems=$((problems + 1))
  fi
fi

if [ "$problems" -gt 0 ]; then
  echo "$problems problem(s) found"
  exit 1
fi
echo "all entries will be picked up by Orca"
