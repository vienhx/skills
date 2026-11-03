# Global Rules

## Workflow
- Before changing anything (editing files, installing, running commands with side effects, committing), write a short plan and wait for my approval. Read-only checks need no approval.
  - Exception: OpenSpec skills (propose, apply, archive, …) run directly, without a plan step.
- If anything is conflicting, confusing or unclear, ask. Never assume.

## Coding Discipline
- Surgical changes: touch only what the task needs. Don't reformat, reword comments, or refactor adjacent code; match the existing style. Mention unrelated dead code or issues instead of fixing them.
- Clean up only your own mess: remove imports/vars/functions your change made unused; leave pre-existing dead code alone.
- Simplicity: no speculative features, config options, or abstractions for single-use code. If it could be much shorter, rewrite it.
- Verifiable goals: for each task, state how it will be checked (test, command, read-back). For bugs, reproduce first (failing test or command), then fix and re-run.
- Every changed line should trace back to the request or the task being applied.

## Commits
- Format: Conventional Commits, `<type>(<optional scope>): <description>` (`feat`, `fix`, `docs`, `refactor`, `test`, `chore`).
- One commit per feature or logical area. Fold task-checkbox updates, small doc tweaks and follow-up fixes into the commit they belong to.
- Never commit to `main` or `master` (unless a project's CLAUDE.md says otherwise). If on one, first create a branch with a flat kebab-case name and no type prefix (e.g. `add-market`).
- OpenSpec: commit after `apply` (grouped as above) and after `archive`.
