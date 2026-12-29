# Init: set a project up

1. Read what exists: `CLAUDE.md`, `AGENTS.md`, `README.md`, `docs/`, `openspec/`. Don't overwrite an existing doc. If the project already has docs in another layout, offer [bootstrap](bootstrap.md) to migrate them into this structure.
2. Copy the templates into `docs/`: [RULES.md](../templates/RULES.md), [WRITING.md](../templates/WRITING.md), [README.md](../templates/README.md), [overview.md](../templates/overview.md) and [waitlist.md](../templates/waitlist.md). Create an empty `docs/waitlist/`. Fill in the project's name and one-line description.
3. Customise `docs/RULES.md` and `docs/WRITING.md` with the user: spec location (OpenSpec or `docs/specs/`), extra folders, one tech doc per service or not, and how docs are populated (bootstrap now, or lazily the first time work touches an area). Ask; don't assume. Then clean the generated docs:
   - Delete every example row in the `README.md` index (keep the group headings) and in the `overview.md` Glossary and Features tables. The index lists only files that exist.
   - Write every spec path in the generated docs for the chosen spec location: without OpenSpec, `specs/<capability>.md` (from `docs/waitlist/`: `../specs/<capability>.md`). Adapt the project's copies only; never edit this skill's templates.
4. Wire the rules so every agent loads them:
   - `CLAUDE.md`: add a `## Docs` section containing the line `@docs/RULES.md`.
   - `AGENTS.md` (create it if the project uses Codex or other agents, or if it already exists): add `Follow the rules in docs/RULES.md. Start at docs/README.md.`
   - `openspec/config.yaml`, if the project uses OpenSpec: merge in these keys. `context` is a string; each `rules.<artifact>` and `operations.archive.guidance` must be a list of strings, or OpenSpec ignores it.
     ```yaml
     context: |
       Specs in openspec/specs are the source of truth for behaviour; docs/ holds feature flows and architecture. A built decision that rules out a likely alternative is a one-line trap in the tech doc's Before changing section; the full reasoning stays in the change's design.md. Start at docs/README.md and follow docs/RULES.md; read docs/WRITING.md before changing docs.
     rules:
       proposal:
         - "Besides Capabilities, list Docs to update: the feature docs and tech docs this change creates or updates, each marked new or updated."
       design:
         - "Write each significant decision here with the alternatives it rejects. When a rejected alternative is one a later change would plausibly propose and it would break something, name the tech doc whose Before changing section will carry it as a one-line trap (tech/architecture.md if it spans services), and list that doc under Docs to update."
       tasks:
         - "Update each doc under Docs to update in the task group whose code it describes, including its Before changing traps, code maps and implementation maps; a trap enters a tech doc only with the code that implements it."
     operations:
       archive:
         guidance:
           - "Archive with openspec archive <change> so delta specs merge into openspec/specs."
           - "Before archiving, check the Docs to update match the final code, run the docs-keeper skill's scripts/docs_check.py from the repo root with no broken links or code paths, docs/README.md indexes every new spec and other doc, and the Features table in docs/overview.md lists every new feature doc."
     ```
5. For an existing codebase, continue with [bootstrap](bootstrap.md) if the user chose it. Otherwise stop; the docs grow with the work.
