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

Per-worktree scratch folders, such as `.pr-review` from the pr-review-address skill, are only gitignored. Don't list them in either file, so each worktree starts without them and loses them when it closes.

Claude Code asks for confirmation before editing a file through a shared symlink ("outside working directory via a symlink"), because the real path sits in the main checkout. Skills can't turn that prompt off. Listing each shared folder's main-checkout path in `permissions.additionalDirectories` of `.claude/settings.local.json` does, and copying `.claude` gives every new worktree the same setting.

## Orca rules that cause silent skips

Orca only logs a warning when it skips an entry, so check these first when something is missing:

1. **Literal paths only.** In `.worktreeinclude`, lines containing `*` or `?`, or starting with `!`, are skipped. Write `.claude`, not `.claude/**`. Claude Code's own worktrees accept the same literal paths.
2. **Must be gitignored by the bare name.** Orca runs `git check-ignore` on the path as written, such as `openspec`, with no trailing slash. A `.gitignore` rule like `openspec/**` matches the files inside but not the folder itself, so Orca skips it. Add the exact name to `.git/info/exclude`. For a shared folder, write `openspec` with no trailing slash: in worktrees it is a symlink, which a folder-only rule like `openspec/` doesn't match, so `git status` shows it as untracked.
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

`.claude/settings.local.json` in the main checkout: add each shared folder's absolute main-checkout path to `permissions.additionalDirectories`. Merge into the file if it exists and keep other keys. The checker's `--fix` in step 3 does this for you.

```json
{
  "permissions": {
    "additionalDirectories": ["/abs/path/to/repo/openspec"]
  }
}
```

If `.claude` is tracked by git, list `.claude/settings.local.json` in `.worktreeinclude` instead of `.claude`.

### 3. Check and fix ignore rules and permissions

Run the bundled checker against the repo:

```sh
~/.claude/skills/orca-worktree-setup/scripts/check.sh <repo-dir>
```

It reports every entry Orca would skip: patterns, paths that aren't directories, shared folders also listed for copying, and paths not ignored by their bare name. `missing` means the path doesn't exist yet. That's fine for `.env`, which Orca copies once it exists. Lines tagged `perm` cover Claude Code: a shared folder missing from `additionalDirectories`, or a settings file that `.worktreeinclude` doesn't copy.

When `.git/info/exclude` is the right place for the missing ignore rules, add them with `--fix`. It also adds missing shared folders to `.claude/settings.local.json`. If a path is tracked by git, it can't be shared or copied. Tell the user instead of changing anything.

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
jq .permissions.additionalDirectories "$W/.claude/settings.local.json"  # shared folders listed
echo test > "$W/<shared>/zz-orca-setup-test"  # write through the symlink
orca worktree rm --worktree path:"$W" --delete-branch
cat <repo-dir>/<shared>/zz-orca-setup-test     # still there after removal
rm <repo-dir>/<shared>/zz-orca-setup-test
```

Report what was shared, what was copied, and anything skipped with the reason. Worktrees created before the permission was added still have the old `.claude` copy: tell the user to recreate them or add the same `additionalDirectories` entry to each one's `.claude/settings.local.json`. Never commit in the target repo unless the user chose to commit the setup files.
