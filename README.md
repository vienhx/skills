# skills

Personal agent skills, one per folder under `skills/`.

| Skill | What it does |
| --- | --- |
| [project-docs](skills/project-docs/SKILL.md) | Keeps a project's docs (specs, feature flows with code maps, tech and current decisions) in one home each, so agents understand features without reading code deeply |
| [pr-review-address](skills/pr-review-address/SKILL.md) | Works through GitHub PR review threads you haven't answered yet: groups them by theme, assesses validity and recommends fix / won't fix in one table, takes your decisions in one batch, applies and commits each group, then drafts and posts replies |
| [orca-worktree-setup](skills/orca-worktree-setup/SKILL.md) | Sets up a repo for Orca worktrees: symlinks folders like openspec so edits survive closing a worktree, copies local files like .env and .claude, and checks for entries Orca would silently skip |
| [openspec-build](skills/openspec-build/SKILL.md) | Runs a full OpenSpec feature build - explore, propose, review, apply, review - with a gate for you at each step and the right model per step. Reviews run on Codex, or an Opus subagent when Codex is missing. Resumable across `/clear`; never commits |
| [guideline-go](skills/guideline-go/SKILL.md) | Loads Go code and test conventions into context and takes no action; openspec-build loads it for changes that touch Go, so the apply agent and the reviewers work from the same rules |
| [openspec-ship](skills/openspec-ship/SKILL.md) | Ships a finished OpenSpec change: archives it, splits the work into focused commits, rebases onto the latest default branch, then pushes and opens a PR, with a gate for you before committing and before the PR. Never merges |
| [atlassian](skills/atlassian/SKILL.md) | Typed Jira and Confluence REST client and read-only CLI on Deno for bulk reads, exports and scripted page updates; full payloads go to files, only summaries to the agent. Needs Deno and `~/.config/atlassian/.env` (see the skill's setup) |
| [jira-ticket](skills/jira-ticket/SKILL.md) | Rules for writing Jira tickets (Background and Acceptance Criteria, assigned to me); loaded only when a ticket is created. Install on work machines |

## Install

Authoring machine: clone the repo, then symlink every skill so edits in this repo are live:

```sh
git clone https://github.com/vienhx/skills.git
cd skills
./scripts/link.sh
```

The script links each `skills/<name>` to `~/.claude/skills/<name>` (override with `CLAUDE_SKILLS_DIR`). Rerun it after adding a skill. It never overwrites a real folder already at the destination.

Other machines: install a copy with the GitHub CLI:

```sh
gh skill install vienhx/skills <skill-name> --agent claude-code --scope user
gh skill update --all   # pull later changes
```

## Global CLAUDE.md

My global Claude Code rules, kept here and written to `~/.claude/CLAUDE.md` on each machine as a plain file (no imports into this repo):

- `claude/CLAUDE.md`: shared rules.
- `claude/commits-work.md` / `claude/commits-personal.md`: commit rules per machine.
- `claude/personal-repos.txt`: personal repos on the work machine, which get the personal commit rules in a `CLAUDE.local.md` (kept out of git through `.git/info/exclude`).

Clone this repo to `~/Projects/skills` on each machine, then after every pull:

```sh
git pull && claude/sync.sh work       # work machine
git pull && claude/sync.sh personal   # personal machine
```

The first run on a machine needs `--force` to replace a hand-written `~/.claude/CLAUDE.md`; it is backed up to `CLAUDE.md.bak`. Edit the sources here, never the generated files.

On a work machine, also install the `jira-ticket` skill.
