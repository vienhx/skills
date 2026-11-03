---
name: orca-worktree-setup
description: Set up a repo so Orca worktrees get the local files they need. Gitignored folders such as openspec are symlinked so edits survive closing the worktree, and secrets and agent config such as .env, .claude and CLAUDE.md are copied. Use when the user wants to configure Orca worktrees, .worktreeinclude, orca.yaml sharedDirectories, or asks why a file is missing from a new worktree or why openspec changes were lost after closing one.
argument-hint: "[repo-dir]"
---

# Orca Worktree Setup

Configure a repo so every new Orca worktree starts with the right local files:

- **Shared** (symlinked to the main checkout): folders whose edits must outlive the worktree, such as `openspec/`. Listed in `orca.yaml`.
- **Copied**: files each worktree may change on its own, such as `.env`, `.claude/` and `CLAUDE.md`. Listed in `.worktreeinclude`.

Copied files are deleted with the worktree. Anything you want to keep after closing a worktree must be shared.

## Orca rules that cause silent skips

Orca only logs a warning when it skips an entry, so check these first when something is missing:

1. **Literal paths only.** In `.worktreeinclude`, lines containing `*` or `?`, or starting with `!`, are skipped. Write `.claude`, not `.claude/**`. Claude Code's own worktrees accept the same literal paths.
2. **Must be gitignored by the bare name.** Orca runs `git check-ignore` on the path as written, such as `openspec`, with no trailing slash. A `.gitignore` rule like `openspec/**` matches the files inside but not the folder itself, so Orca skips it. Add `openspec/` (folder) or the exact file name to `.git/info/exclude`.
3. **`sharedDirectories` entries must be existing directories.** Files can't be shared, and a missing folder is skipped.
4. **Don't list a shared folder in `.worktreeinclude` too.** Keep each path in one list only.

When Orca removes a worktree, it unlinks the symlinks before deleting the folder, so the main checkout's shared folders are safe.

## Steps

### 1. Inspect and propose

From the repo root (argument, or the current repo), read `.gitignore`, `.git/info/exclude`, any existing `orca.yaml` and `.worktreeinclude`, and list the gitignored files at the top level (`git status --ignored --short`).

Propose a default and ask the user to confirm or adjust:

- **Share:** `openspec` if it exists, plus other gitignored folders the user edits across branches.
- **Copy:** `.env`, `.claude`, `CLAUDE.md`, and other gitignored agent or tooling paths that exist (`.github/agents`, `.github/prompts`, `.specs-fire`, `.specsmd`, ...). Skip build output, dependencies and binaries (`node_modules`, `vendor`, `bin`, zip files).
- **Keep local:** add `orca.yaml` and `.worktreeinclude` to `.git/info/exclude` so they never show as untracked. If the user wants teammates to get the setup, commit them instead.

### 2. Write the files

`orca.yaml` at the repo root. If it already exists, merge into it and keep other keys:

```yaml
worktree:
  sharedDirectories:
    - openspec
```

`.worktreeinclude` at the repo root, literal paths only:

```
# Copied into new worktrees (Orca and Claude Code).
# Use literal paths only: Orca skips lines containing *, ? or a leading !.
# Shared folders are in orca.yaml, not here.

.env
.claude
CLAUDE.md
```

### 3. Check and fix ignore rules

Run the bundled checker against the repo:

```sh
~/.claude/skills/orca-worktree-setup/scripts/check.sh <repo-dir>
```

It reports every entry Orca would skip: patterns, paths that aren't directories, shared folders also listed for copying, and paths not ignored by their bare name. `missing` means the path doesn't exist yet. That's fine for `.env`, which Orca copies once it exists.

When `.git/info/exclude` is the right place for the missing ignore rules, add them with `--fix`. If a path is tracked by git, it can't be shared or copied. Tell the user instead of changing anything.

```sh
~/.claude/skills/orca-worktree-setup/scripts/check.sh --fix <repo-dir>
```

Rerun until it prints `all entries will be picked up by Orca`.

### 4. Test with a throwaway worktree

The Orca app must be running. Use `orca repo list` to confirm the repo is registered, and register it with `orca repo add` if needed.

```sh
orca worktree create --repo path:<repo-dir> --name orca-setup-test --setup skip --json
W=<worktree path from the output>
ls -la "$W"                                   # shared folders show as symlinks; copied paths present
echo test > "$W/<shared>/zz-orca-setup-test"  # write through the symlink
orca worktree rm --worktree path:"$W" --delete-branch
cat <repo-dir>/<shared>/zz-orca-setup-test     # still there after removal
rm <repo-dir>/<shared>/zz-orca-setup-test
```

Report what was shared, what was copied, and anything skipped with the reason. Never commit in the target repo unless the user chose to commit the setup files.
