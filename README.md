# skills

Personal agent skills, one per folder under `skills/`.

| Skill | What it does |
| --- | --- |
| [project-docs](skills/project-docs/SKILL.md) | Keeps a project's docs (specs, feature flows with code maps, tech and current decisions) in one home each, so agents understand features without reading code deeply |

## Install

Authoring machine — symlink so edits in this repo are live:

```sh
ln -s ~/Projects/Common/skills/skills/project-docs ~/.claude/skills/project-docs
```

Other machines — install a copy with the GitHub CLI:

```sh
gh skill install vienhx/skills project-docs --agent claude-code --scope user
gh skill update --all   # pull later changes
```

## Global CLAUDE.md

`claude/CLAUDE.md` holds my global Claude Code rules (loaded in every project).

Authoring machine — symlink so edits in this repo are live:

```sh
ln -s ~/Projects/Common/skills/claude/CLAUDE.md ~/.claude/CLAUDE.md
```

Other machines — copy it:

```sh
gh api repos/vienhx/skills/contents/claude/CLAUDE.md -H "Accept: application/vnd.github.raw" > ~/.claude/CLAUDE.md
```
