---
name: openspec-ship
description: Ship a finished OpenSpec change - archive it, split the work into several focused commits, rebase onto the latest default branch, then push and open a GitHub pull request - with a gate for the user before committing and before the PR. Picks up where a previous run stopped. Use when the user types /openspec-ship or asks to archive, commit and open a PR for an OpenSpec change in one go. Never merges or force-pushes without asking.
argument-hint: "[change-name]"
---

# OpenSpec Ship

Take one implemented change from working tree to open pull request:

```
Preflight ─▶ Archive ─▶ Group commits ─gate─▶ Commit ─▶ Rebase on latest default ─▶ PR draft ─gate─▶ Push + PR
```

Each gate is the user's approval for the step after it. Do not ask again for a plan inside a step. Never merge, never `git push --force`, never `git add -A` or `git add .`.

There is no state file. Every step first checks whether its work is already done (change archived, commits made, branch rebased, pushed, PR open) and skips it, so rerunning the skill resumes where it stopped.

---

## Step 0: Preflight (read-only)

1. **Repo root:** run from `git rev-parse --show-toplevel`.
2. **GitHub:** `gh auth status` must succeed and `git remote get-url origin` must exist. Otherwise stop and tell the user.
3. **Default branch:** `gh repo view --json defaultBranchRef --jq .defaultBranchRef.name`. Call it `<default>` below.
4. **OpenSpec root:** `openspec list --json`. If `root` is `null`, stop: this project has no OpenSpec root. Never run `openspec init`.
5. **Change:** use `$ARGUMENTS`. Otherwise pick the only active change, or the one whose name matches the branch (ignoring case), or ask the user to choose from the active ones. If no active change matches but `openspec/changes/archive/` holds one dated `*-<change>`, the archive is already done: note it and skip Step 1.
6. **Validate:** `openspec validate "<change>"` (skip if already archived). On errors, stop and show them. Shipping an invalid change is not this skill's call.
7. **OpenSpec tracked?** If `git check-ignore -q openspec` succeeds, the `openspec/` folder is gitignored (for example symlinked from a worktree). The archive still runs, but no commit includes OpenSpec files. Tell the user in one line.
8. **Branch:** if `git rev-parse --abbrev-ref HEAD` is `<default>`, propose `git switch -c <change>` and ask `create branch <change> / other name / stop`. Uncommitted work moves to the new branch with it.
9. **Existing PR:** `gh pr view --json number,url,state` on the branch. If a PR is `OPEN`, say so: Step 6 will only push, not create.
10. Tell the user the plan in a few lines: change, branch, default branch, what is already done.

## Step 1: Archive

Invoke the `openspec-archive-change` skill for `<change>` and follow it, including its spec-sync choice. When it finishes, confirm the change now sits under `openspec/changes/archive/`.

## Step 2: Group commits

1. Read `git status --porcelain` and `git diff` (plus untracked files) for everything not yet committed.
2. Split it into the **fewest commits that each make sense on their own**. Typical groups, in this order:
   - feature code (split further only when the change has clearly separate parts)
   - tests, when they are not inseparable from the code they cover
   - docs and config
   - OpenSpec: the archived change and the synced `openspec/specs/` (omit when OpenSpec is gitignored)
3. **Unrelated files:** anything that does not trace back to the change (for example a local config edit) goes in an `excluded` row and stays uncommitted unless the user moves it into a group.
4. **Messages:** match the style of the repo's recent `git log --oneline -20` (conventional prefixes, scopes, case). Each message says what changed and why. Every commit body ends with the attribution line from the session's git instructions, when there is one.
5. **Gate:** show one table `# | Files | Message` plus the `excluded` row, and ask `accept / edit / stop`. On `edit`, apply the user's changes and show the table again.

## Step 3: Commit

For each group in order: `git add -- <files>` (exact paths, including deletions and renames), then `git commit` with the message through a heredoc. If a pre-commit hook fails, stop and show its output. Do not use `--no-verify`, and do not amend an earlier commit to retry. Fix the cause (with the user's approval if it needs code changes), then commit again.

Show `git log --oneline <default>..HEAD` when done.

## Step 4: Rebase on latest default branch

1. `git fetch origin <default>`.
2. `git rev-list --count HEAD..origin/<default>`. If `0`, say the branch is up to date and go to Step 5.
3. Otherwise note whether the branch was already pushed (`git rev-parse --verify -q origin/<branch>`), then `git rebase origin/<default>`.
4. **Conflict:** stop. List each conflicting file with a one-line note on what both sides changed. Call out conflicts under `openspec/specs/` separately: they usually mean the default branch changed a spec this change also synced. Ask `resolve together / abort`.
   - `resolve together`: propose a resolution per file, apply what the user approves, `git add` the files, `git rebase --continue`, and repeat for the next conflicting commit.
   - `abort`: `git rebase --abort`, which restores the branch exactly as it was, then stop.
   Never resolve a conflict without the user seeing it.
5. After a rebase, re-run `openspec validate --specs`, and the project's build/typecheck if a conflict touched code. Show `git log --oneline origin/<default>..HEAD`.

## Step 5: PR draft

Skip when a PR is already open.

- **Title:** from the change: what it delivers, in the repo's commit style, at most about 70 characters.
- **Body:**
  - `## Why`: two or three lines from the change's `proposal.md`.
  - `## What changed`: bullets from the proposal and the commits.
  - `## Specs`: the capabilities the change added or modified.
  - The attribution line from the session's PR instructions, when there is one.
- **Gate:** show the title and body, and ask `draft PR / ready PR / edit / stop`. The default is a draft PR.

## Step 6: Push + PR

1. **Push:**
   - Never pushed: `git push -u origin <branch>`.
   - Pushed and Step 4 rewrote history: ask `force-with-lease push / stop`, then `git push --force-with-lease origin <branch>`. Never a plain `--force`.
   - Pushed with no rewrite: `git push`.
2. **PR:** if none is open, `gh pr create --base <default> --title ... --body-file <tmp file>` (add `--draft` for a draft). Write the body to a temp file instead of quoting it inline.
3. Print the PR URL and a short summary: commits shipped, whether a rebase happened, files left uncommitted. Stop there. Never merge.
