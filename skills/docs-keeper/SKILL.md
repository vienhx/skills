---
name: docs-keeper
description: Set up and maintain a project's docs (specs, feature docs, tech docs; current state only) so agents understand features without reading code deeply. Use when the user asks to set up docs (init), build or migrate full docs for an existing codebase (bootstrap), record a decision or finished change (record), manage waitlist items (waitlist), or review and clean up the docs (tidy). Also use before planning or finishing any change in a project that has docs/RULES.md.
---

# Project Docs

Every design fact has exactly one authoritative home, and docs hold the current state only (git keeps the history). The home of each kind of fact and the reading rules are in [templates/RULES.md](templates/RULES.md); how to write each kind of doc and keep it current is in [templates/WRITING.md](templates/WRITING.md). In a project that already has its own copies, read those instead (`docs/RULES.md` if it isn't already loaded, `docs/WRITING.md` before changing docs) and skip the templates. Read both templates only for init and bootstrap, or when a copy is missing.

Each project holds its own copies, so any agent can follow them without this skill:
- `docs/RULES.md`: the short core every agent loads each session.
- `docs/WRITING.md`: read before changing docs.

Each project edits its copies for its own spec location, folders and service docs, and those copies win over this skill and its templates. This skill sets them up and reviews them.

## Doc layout

```
openspec/specs/<capability>/spec.md   behaviour, one spec per capability (docs/specs/<capability>.md without OpenSpec)
docs/
  README.md      index: doc -> what it covers -> code
  RULES.md       reading rules, always loaded
  WRITING.md     writing rules, read before changing docs
  overview.md    product, goals, glossary, feature list, open questions
  waitlist.md    ordered backlog table; changed only on request
  waitlist/<id>.md  one file per waitlist item: goal, scope, Context line
  features/*.md  how each feature works end to end, with an implementation map
  tech/*.md      structure, code map, conventions, build, deployment, traps (Before changing)
  ideas/*.md     first record of an idea not built yet; removed once built
```

A project may add folders of its own (for example `economy/` for content numbers). The index in `docs/README.md` and the Features table in `docs/overview.md` are the contract: every feature doc is in the Features table, every other doc and spec in the index, each with what it covers and the directories it owns.

Templates: [spec.md](templates/spec.md), [feature.md](templates/feature.md) (level of detail: [references/feature-example.md](references/feature-example.md)), [tech.md](templates/tech.md), [waitlist-item.md](templates/waitlist-item.md).

## Workflows

Follow the user's global and project rules on plans and approval before writing anything.

### init: set a project up

Use when the user asks to add project docs to a project. Follow [references/init.md](references/init.md).

### bootstrap: build or migrate full docs for an existing project

Use when the user asks to build or rebuild the docs from what the project already has, or to migrate existing docs in another layout into this structure. Follow [references/bootstrap.md](references/bootstrap.md).

### record: write a decision or finished change back

Use whenever a design decision is made or changed (in discussion, during implementation, after testing), and when finishing a change from any tool.

1. Find each fact's home from the index and the Features table. Create a spec or doc from its template only when no home fits.
2. Apply the "Keeping docs current" rules in the project's `docs/WRITING.md`: delta specs or in-place spec edits, traps entering tech docs only with their code, in-place updates, ideas moving into docs when shipped, resolved open questions, finished waitlist items, and moved or deleted paths.
3. Commit doc updates in the same commit as the code they describe.

### waitlist: manage the backlog

Only when the user asks. Never add, reorder or reprioritise items on your own, and never turn a request into a waitlist item unless the user says to.

- **Add:** a row in the Order table of `waitlist.md`, its ID linking to a new `waitlist/<id>.md` written from [templates/waitlist-item.md](templates/waitlist-item.md). Its **Context** line lists the feature docs, specs and docs to start from, with section names when only part of a doc is needed, and spec paths written for the project's spec location. Place it where the user says; if they don't say, ask.
- **Reorder / edit:** as the user asks; the order lives only in the table.
- **Start:** the item's ID names the change (OpenSpec change, branch, plan). Read the table row, the item's file and the docs in its Context line, then follow links and code as `RULES.md` says.
- **Finish:** remove its row and delete its file automatically as part of **record**.

### tidy: review the docs for what agents must read

Use when the user asks to review, clean up or restructure the docs, or to cut their token cost. Follow [references/tidy.md](references/tidy.md).
