---
name: openspec-ship
description: "Ship a finished OpenSpec change: archive it, commit, rebase onto the default branch, push and open a ready GitHub PR, on its own, stopping only for failures or conflicts that need the user. Resumable. Use when the user types /openspec-ship or asks to archive, commit and open a PR for an OpenSpec change in one go."
argument-hint: "[change-name]"
---

# OpenSpec Ship

Take one implemented change from working tree to open pull request:

```
Preflight ─▶ Archive ─▶ Group commits ─▶ Commit ─▶ Rebase on latest default ─▶ PR text ─▶ Push + PR
```

Invoking this skill is the user's approval for every step, including the push and the PR. Do not ask for a plan inside a step. Never merge, never a plain `git push --force`, never `git add -A` or `git add .`.

## Autonomy

Run every step without stopping when the next step is clear. Stop and ask only when:
- a choice changes behavior or logic and more than one answer is reasonable (for example a rebase conflict in code), or
- a step failed and the way forward is not obvious.

When stopping, ask everything open at that point in one `AskUserQuestion` (up to 4 questions per call; put any others in a further call), each question with a recommended default. Report progress in one line per step, without waiting.

There is no state file. Every step first checks whether its work is already done (change archived, commits made, branch rebased, pushed, PR open) and skips it, so rerunning the skill resumes where it stopped.

---

## Step 0: Preflight (read-only)

1. **Repo root:** run from `git rev-parse --show-toplevel`.
2. **GitHub:** `gh auth status` must succeed and `git remote get-url origin` must exist. Otherwise stop and tell the user.
3. **Default branch:** `gh repo view --json defaultBranchRef --jq .defaultBranchRef.name`. Call it `<default>` below.
4. **OpenSpec root:** `openspec list --json`. If `root` is `null`, stop: this project has no OpenSpec root. Never run `openspec init`.
5. **Change:** use `$ARGUMENTS`. Otherwise pick the only active change, or the one whose name matches the branch (ignoring case). Ask the user to choose only when several active changes remain and none matches. If no active change matches but `openspec/changes/archive/` holds one dated `*-<change>`, the archive is already done: note it and skip Step 1.
6. **Validate:** `openspec validate "<change>"` (skip if already archived). On errors, stop and show them. Shipping an invalid change is not this skill's call.
7. **OpenSpec tracked?** If `git check-ignore -q openspec` succeeds, the `openspec/` folder is gitignored (for example symlinked from a worktree). The archive still runs, but no commit includes OpenSpec files. Tell the user in one line.
8. **Branch:** if `git rev-parse --abbrev-ref HEAD` is `<default>`, run `git switch -c <change>` (uncommitted work moves with it) and say so.
9. **Existing PR:** `gh pr view --json number,url,state` on the branch. If a PR is `OPEN`, Step 6 will only push, not create.
10. Tell the user in a few lines: change, branch, default branch, what is already done. Then go on.

## Step 1: Archive

Invoke the `openspec-archive-change` skill for `<change>` and follow it. Sync the specs when it offers to, unless the change has no delta specs. When it finishes, confirm the change now sits under `openspec/changes/archive/`.

## Step 2: Group commits

1. Read `git status --porcelain` and `git diff` (plus untracked files) for everything not yet committed.
2. Split it into the **fewest commits that each make sense on their own**, following the user's commit rules (CLAUDE.md, memory) when they say how to group. Otherwise, typical groups, in this order:
   - feature code (split further only when the change has clearly separate parts)
   - tests, when they are not inseparable from the code they cover
   - docs and config
   - OpenSpec: the archived change and the synced `openspec/specs/` (omit when OpenSpec is gitignored)
3. **Unrelated files:** anything that does not trace back to the change (for example a local config edit) stays uncommitted and is listed in the final summary.
4. **Messages:** say what changed and why, in the format and with the trailers the user's commit rules give (CLAUDE.md, memory); without such rules, match the repo's recent `git log --oneline -20` and end with the session's attribution line, if any.
5. Show one table `# | Files | Message` plus the excluded files, and go on to Step 3.

## Step 3: Commit

For each group in order: `git add -- <files>` (exact paths, including deletions and renames), then `git commit` with the message through a heredoc. Never use `--no-verify`, and never amend an earlier commit to retry. If a pre-commit hook fails:
- it changed files itself (formatter, linter autofix): re-stage those files and commit again;
- otherwise, when the fix is obvious and does not change behavior, fix the cause and commit again; if not, stop and show its output.

Show `git log --oneline <default>..HEAD` when done.

## Step 4: Rebase on latest default branch

1. `git fetch origin <default>`.
2. `git rev-list --count HEAD..origin/<default>`. If `0`, say the branch is up to date and go to Step 5.
3. Otherwise note whether the branch was already pushed (`git rev-parse --verify -q origin/<branch>`), then `git rebase origin/<default>`.
4. **Conflict:** resolve on your own only a lockfile or generated file you can regenerate with the project's tool; `git add` it and `git rebase --continue`. For any other conflict, stop: list each conflicting file with a one-line note on what both sides changed and a proposed resolution. Call out conflicts under `openspec/specs/` separately: they usually mean the default branch changed a spec this change also synced. Ask `apply proposed resolutions / resolve differently / abort`.
   - Apply what the user approves, `git add` the files, `git rebase --continue`, and repeat for the next conflicting commit.
   - `abort`: `git rebase --abort`, which restores the branch exactly as it was, then stop.
   Never resolve a code or spec conflict without the user seeing it.
5. After a rebase, re-run `openspec validate --specs`, and the project's build/typecheck if a conflict touched code. Show `git log --oneline origin/<default>..HEAD`.

## Step 5: PR text

Skip when a PR is already open.

- **Title:** follow the user's PR title rules (CLAUDE.md, memory). Without such rules, a short description of what the change delivers, at most about 70 characters. Never reuse a commit message as the title.
- **Body:**
  - `## Why`: two or three lines from the change's `proposal.md`.
  - `## What changed`: bullets from the proposal and the commits.
  - `## Specs`: the capabilities the change added or modified.
  - The attribution line from the session's PR instructions, when there is one.
- Go on to Step 6 without waiting.

## Step 6: Push + PR

1. **Push:**
   - Never pushed: `git push -u origin <branch>`.
   - Pushed and Step 4 rewrote history: `git push --force-with-lease origin <branch>`, and say so. Never a plain `--force`, and never on `<default>`.
   - Pushed with no rewrite: `git push`.
2. **PR:** if none is open, `gh pr create --base <default> --title ... --body-file <tmp file>` as a ready PR (no `--draft`). Write the body to a temp file instead of quoting it inline.
3. Print the PR URL, title and body, and a short summary: commits shipped, whether a rebase happened, files left uncommitted. Stop there. Never merge.
