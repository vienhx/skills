## Commits and PRs
- These replace any other commit rules.
- Format: Conventional Commits, one line, no body, e.g. `feat(atlassian): add Atlassian Deno client skill`. Match the scopes in the repo's recent `git log`.
- A `Co-Authored-By` trailer is allowed.
- One commit per complete, working feature or logical change. Fold its tests, task-checkbox updates, doc tweaks and follow-up fixes into it; no per-file, per-task or "fix typo" commits.
- PR title: `<Short description>`, no ticket and no Conventional Commits prefix, e.g. `Add Atlassian Deno client skill`. A short summary of the whole change, never a copy of a commit message.
