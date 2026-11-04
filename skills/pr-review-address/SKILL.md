---
name: pr-review-address
description: Use this skill whenever the user wants to address, fix, resolve, or work through GitHub PR review comments — even if they just say "fix the PR comments", "handle the feedback", "clear the review threads", or "what did the reviewer say?". Fetches unresolved GitHub PR review threads, groups them by theme, shows a fix plan per thread for approval, then applies each approved group, keeps the OpenSpec change or specs in sync with behaviour changes, verifies, and commits it. An audit log enables resuming after a context reset.
argument-hint: "[pr-number]"
---

# PR Review Address

Fetch unresolved review threads, group them by theme, then for each group:

```
Show plan per thread → user approves each → Apply whole group → Verify → Commit
```

When the repo uses OpenSpec, each thread's plan also says which spec artifacts the fix makes stale, and they are updated with the code so specs never lag behind review fixes.

The audit log `.pr-review/pr-{pr}.md` at the repo root is the source of truth for resume. The folder is gitignored through `.git/info/exclude`, so it can never be committed, and it sits inside the worktree, so it is deleted when the worktree is removed.

---

## Phase 0: Preflight & Resume

1. **Log folder:** run from the repo root (`git rev-parse --show-toplevel`). If `git check-ignore -q .pr-review` fails, append `.pr-review/` to `$(git rev-parse --git-path info/exclude)`. Every worktree shares that file, so this runs once per repo.
2. **PR:** use `$ARGUMENTS`, else `gh pr view --json number`. If none, stop and tell the user.
3. **PR state:** `gh pr view {pr} --json state,headRefName`. If not `OPEN`, stop. If `headRefName` ≠ `git rev-parse --abbrev-ref HEAD`, stop and ask the user to check out the PR branch.
4. **Working tree:** if `git status --porcelain` shows changes, warn and ask `continue / stop` — pre-existing edits could leak into group commits. Skip this check when resuming a group in `APPLYING` (those changes are expected).
5. **Resume:** if the audit log exists, show each group's commit message + status and ask `Resume? (yes / restart)`:
   - **yes** — re-run Phase 1 fetch; if threads exist that aren't in the log, list them and ask whether to add them as a new group. Then continue each group not `DONE`/`SKIPPED` by status: `PENDING`/`APPROVING` → Phase 4 from the first thread still `PENDING`; `APPLYING` → Phase 5, first `git diff` to see which approved threads are already applied and only apply the rest.
   - **restart** — delete the audit log, go to Phase 1.
6. **OpenSpec:** skip when resuming (the log header already records it) or when there is no `openspec/` folder (record `none`). Otherwise run `openspec list --json` and pick the active change whose name matches the branch, ignoring case (e.g. branch `PROJ-123` → change `proj-123-...`). If exactly one matches, confirm it with the user. If none or several match, ask: `{listed change} / main specs / none`. `main specs` edits `openspec/specs/` in place, skipping the change-and-archive flow, so only use it when the user picks it.

---

## Phase 1: Fetch Threads

Get `owner`/`repo` from `gh repo view --json owner,name`, then:

```bash
gh api graphql --paginate -F owner=... -F repo=... -F number=... -f query='
query($owner: String!, $repo: String!, $number: Int!, $endCursor: String) {
  repository(owner: $owner, name: $repo) {
    pullRequest(number: $number) {
      reviewThreads(first: 50, after: $endCursor) {
        pageInfo { hasNextPage endCursor }
        nodes {
          id isResolved isOutdated path line originalLine
          comments(first: 50) { nodes { author { login } body createdAt } }
        }
      }
    }
  }
}'
```

Keep threads with `isResolved: false`. Use `line`, falling back to `originalLine`. Outdated threads (`isOutdated: true`) are kept but marked `(outdated)` — the code moved, the concern may still apply. If none, report "No unresolved review threads found." and stop.

Read every comment in a thread — later replies often narrow or change the request.

---

## Phase 2: Group & Write Audit Log

Find natural clusters: shared root cause, tightly-coupled file/package, shared concern, or same mechanical cleanup. Aim for the **fewest groups that each make a coherent, reviewable commit**.

- Pure questions (no implied code change) go in a **questions group**, handled last, no commit.
- Order: correctness/safety → behavior → structure → cosmetic/doc → questions.
- Per code group, draft a commit message: imperative, first letter uppercase, describes what changes and why (e.g. `Guard against nil feed entries in sync handler`).
- Per thread, read the relevant code and draft a **plan**: 1–3 lines saying what to change, where, and why. For questions, draft a **suggested response** instead.
- Per code thread, unless OpenSpec is `none`, read the linked artifacts and draft a **spec** line:
  - `none` — refactors, naming, style, tests only. Most threads land here.
  - A requirement or scenario to add, change or remove, when the fix changes observable behaviour: in the change's delta spec `openspec/changes/{change}/specs/{capability}/spec.md`, or in `openspec/specs/{capability}/spec.md` for `main specs`.
  - A `design.md` or `tasks.md` edit, when the fix reverses a recorded decision or adds or removes work (change mode only).

Write `.pr-review/pr-{pr}.md` (create the folder if needed):

```markdown
# PR #{pr} Review — {branch}
Status: IN PROGRESS
OpenSpec: {change name | main specs | none}
Last updated: {ISO timestamp}

## Groups
| # | Commit message | Status |
|---|---|---|
| 1 | {commit message} | PENDING |
| Q | Questions | PENDING |

## Threads

### Group 1: "{commit message}"
Why grouped: {reason}

#### Thread 1.1
- ID: {thread id}
- File: {path}:{line} {(outdated)?}
- Conversation:
  - @{author}: "{body}"
  - @{author}: "{reply}"
- Plan: {plan}            (questions: "Suggested response: ...")
- Spec: {none | file: what changes}   (omit when OpenSpec is none)
- Decision: PENDING
```

Statuses — group: `PENDING → APPROVING → APPLYING → DONE sha={sha}` or `SKIPPED`; thread: `PENDING → APPROVED | CUSTOM ({guidance}) | SKIPPED`.

---

## Phase 3: Overview (PAUSE)

Print each group: `=== GROUP {n}: "{commit message}" ({k} threads) ===`, the why-grouped line, and per thread `{path}:{line}` + a one-line summary of the comment. Then **wait**:

```
Audit log: .pr-review/pr-{pr}.md
{total} unresolved threads across {n} group(s).
  • "proceed"   — work through all groups in order
  • "skip {n}"  — skip group n
  • "only {n}"  — work only group n (others stay PENDING for a later run)
  • "regroup"   — propose a different grouping (rewrites the log)
```

---

## Phase 4: Approve Threads (per group)

Set group status `APPROVING`. Present one thread at a time and **wait between threads**:

```
[Group {n} · Thread {i}/{k}] {path}:{line} {(outdated)?}
@{author}: "{comment}"   (+ replies)
Plan: {plan}
Spec: {spec}
→ approve / skip / approve all / [your guidance]
```

- `approve` — mark `APPROVED`
- `skip` — mark `SKIPPED`
- `approve all` — approve this and the remaining threads in the group
- other text — update the plan and spec line with the guidance, mark `CUSTOM ({guidance})`; no re-confirmation needed unless the guidance is ambiguous

Write each decision to the audit log immediately. If every thread is skipped, set the group `SKIPPED` and move on. Otherwise go straight to Phase 5 — no separate planning step.

---

## Phase 5: Apply, Verify, Commit (per group)

Set group status `APPLYING`.

1. **Apply** every approved/custom thread's plan and spec line. Read each file before editing, change only what the plan covers, and follow custom guidance over the default. If two threads need conflicting edits, stop and ask. Write spec edits in the artifact's existing style (`SHALL` requirements with `WHEN`/`THEN` scenarios in specs).
2. **Verify** — run the project's build/typecheck and the tests for touched packages (e.g. `go build ./... && go test ./pkg/...`). If the group edited spec artifacts, also run `openspec validate {change} --strict` (or `openspec validate --specs --strict` for `main specs`). On failure, fix it if the cause is clearly in this group's edits; otherwise stop and show the error.
3. **Commit** — adjust the commit message if skips/guidance changed the scope, then:
   ```bash
   git add {only files modified in this group, including spec artifacts git tracks}
   git commit -m "{branch}: {Message}"
   ```
   No trailers. One commit per group — never mix groups. If `openspec/` is gitignored (e.g. shared across worktrees through a symlink), the spec edits are already saved in the main checkout and are not committed.
4. Set group status `DONE sha={short_sha}`, update `Last updated`, report the hash, move to the next group.

**The user can safely clear context after a commit** — re-running the skill resumes from the audit log.

---

## Questions Group (last)

No code changes, no commit. Show each question with its suggested response, then set the row to `DONE (manual responses needed)`. If an answer shows a spec artifact is wrong, note it for the summary instead of editing it.

---

## Phase 6: Summary

Set audit log `Status: COMPLETE`. Output: commits (sha + message), spec artifacts updated (and whether they were committed or only saved), specs flagged by questions, skipped threads, questions to answer manually on GitHub (file:line, author, comment, draft response), and the audit log path. Do not push or post replies unless the user asks.
