## Commits and PRs
- A project's CLAUDE.md or CLAUDE.local.md commit rules replace these.
- Format: `<branch-name>: <Message>`, one line, no body, first letter of the message upper case, e.g. `PROJ-123: Add order export endpoint`.
- No `Co-Authored-By` or any other trailer: some repos' CI rejects them.
- One commit per complete, working feature or logical change. Fold its tests, task-checkbox updates, doc tweaks and follow-up fixes into it; no per-file, per-task or "fix typo" commits.
- PR title: `<ticket>: <Short description>`, the ticket taken from the branch name, e.g. `PROJ-123: Add order export endpoint`. A short summary of the whole change, never a copy of a commit message.
