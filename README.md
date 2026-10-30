# skills

Personal agent skills, one per folder under `skills/`.

| Skill | What it does |
| --- | --- |
| [project-docs](skills/project-docs/SKILL.md) | Keeps a project's design facts (specs, ADRs, tech, flows) in one home each |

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
