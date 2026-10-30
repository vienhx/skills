---
name: project-docs
description: Set up and review a project's docs so agents understand how each feature works without reading code deeply - specs for behaviour, feature docs for end-to-end flow and code locations, tech docs for structure and current decisions, all current-state only. Use when the user asks to set up docs for a project (init), build full docs for an existing codebase or migrate its existing docs into this structure (bootstrap), record a decision or finished change (record), add, reorder or remove waitlist items (waitlist), or review and clean up the docs (tidy). Also use before planning or finishing any change in a project that has docs/RULES.md, whatever tool drives the change (OpenSpec, superpowers, plain chat).
---

# Project Docs

Every design fact has exactly one authoritative home:

| Fact | Home |
| --- | --- |
| Behaviour (what the system must do, testable) | Specs: `openspec/specs/<capability>/spec.md`, or `docs/specs/<capability>.md` without OpenSpec |
| How it is built and why: structure, code map, conventions, decisions in force | `docs/tech/<topic>.md` |
| How a feature works end to end: entry points, flow, failures, code locations | `docs/features/<feature>.md` |
| Design not built yet | `docs/ideas/<area>.md` (the first record of an idea), or an open change (once work starts, with its decisions) |
| Product, glossary, feature list, open questions | `docs/overview.md` |

Docs hold the current state only; git keeps the history. Tech docs hold only the decisions in force in the built code: a decision on unbuilt work stays in its change's artifacts (design, plan) until its code lands. A changed decision replaces its row in a tech doc's Decisions table.

Each project holds its own rules, so any agent can follow them without this skill:
- `docs/RULES.md`, from [templates/RULES.md](templates/RULES.md): the short core every agent loads each session (how to read, where facts live).
- `docs/WRITING.md`, from [templates/WRITING.md](templates/WRITING.md): how to write and keep docs current, read before changing docs.

Each project edits its copies for its own spec location, folders and service docs, and those copies win over this skill. This skill sets them up and reviews them.

## Doc layout

```
openspec/specs/<capability>/spec.md   behaviour, one spec per capability
docs/
  README.md      index: doc -> what it covers -> code
  RULES.md       reading rules, always loaded
  WRITING.md     writing rules, read before changing docs
  overview.md    product, goals, glossary, feature list, open questions
  waitlist.md    ordered backlog table; changed only on request
  waitlist/<id>.md  one file per waitlist item: goal, scope, Context line
  features/*.md  how each feature works end to end, with an implementation map
  tech/*.md      structure, code map, conventions, decisions, build, deployment
  ideas/*.md     first record of an idea not built yet; removed once built
```

A project may add folders of its own (for example `economy/` for content numbers). The index in `docs/README.md` and the Features table in `docs/overview.md` are the contract: every feature doc is listed in the Features table, every other doc and spec in the index, each with what it covers and the directories it owns (as deep as needed to tell entries apart; a file path or stable symbol only when entries share a directory).

**What goes where**
- An observable behaviour or domain rule -> a spec requirement with WHEN/THEN scenarios ([templates/spec.md](templates/spec.md)). One spec per capability, named after it, with a Tests line.
- How a feature works (user-facing, background job or integration) -> `features/<feature>.md` from [templates/feature.md](templates/feature.md): entry points, flows with outcomes, state and dependencies, constraints (summarised and linked), failures, what to know before changing it, implementation map. [references/feature-example.md](references/feature-example.md) shows the level of detail. Skip the feature doc only when the spec's Purpose and a tech doc Code map row still let an agent explain the feature in full; anything with several steps, state changes, async work or recovery needs one.
- Structure, code map, data model, interfaces and events, runtime and configuration, conventions, build and deployment, and the choices behind them -> `tech/<topic>.md` from [templates/tech.md](templates/tech.md). A choice that spans services goes in `tech/architecture.md`.
- Anything not built yet -> `ideas/<area>.md` as its first record, or an open change once work starts; decisions on it live in the change's artifacts. When it ships it moves into specs, feature and tech docs; a dropped idea is deleted.
- Other docs may summarise a fact in a line and link to its home; exact rules, values and contracts stay in the home.

**Writing for agents.** Follow the "Writing for agents" rules in [templates/WRITING.md](templates/WRITING.md). The aim: from a feature doc and its direct links, an agent can explain the trigger, inputs, main flow, state changes, outcomes, dependencies, constraints, failures and code locations without searching the code.

## Workflows

Follow the user's global and project rules on plans and approval before writing anything.

### init: set a project up

Use when the user asks to add project docs to a project.

1. Read what exists: `CLAUDE.md`, `AGENTS.md`, `README.md`, `docs/`, `openspec/`. Don't overwrite an existing doc. If the project already has docs in another layout, offer **bootstrap** to migrate them into this structure.
2. Copy the templates into `docs/`: [RULES.md](templates/RULES.md), [WRITING.md](templates/WRITING.md), [README.md](templates/README.md), [overview.md](templates/overview.md) and [waitlist.md](templates/waitlist.md). Create an empty `docs/waitlist/`. Fill in the project's name and one-line description.
3. Customise `docs/RULES.md` and `docs/WRITING.md` with the user: spec location (OpenSpec or `docs/specs/`), extra folders, one tech doc per service or not, and how docs are populated (bootstrap now, or lazily the first time work touches an area). Ask; don't assume. Then clean the generated docs:
   - Delete every example row in the `README.md` index (keep the group headings) and in the `overview.md` Glossary and Features tables. The index lists only files that exist.
   - Write every spec path in the generated docs for the chosen spec location: without OpenSpec, `specs/<capability>.md` (from `docs/waitlist/`: `../specs/<capability>.md`). Adapt the project's copies only; never edit this skill's templates.
4. Wire the rules so every agent loads them:
   - `CLAUDE.md`: add a `## Docs` section containing the line `@docs/RULES.md`.
   - `AGENTS.md` (create it if the project uses Codex or other agents, or if it already exists): add `Follow the rules in docs/RULES.md. Start at docs/README.md.`
   - `openspec/config.yaml`, if the project uses OpenSpec: merge in these keys. `context` is a string; each `rules.<artifact>` and `operations.archive.guidance` must be a list of strings, or OpenSpec ignores it.
     ```yaml
     context: |
       Specs in openspec/specs are the source of truth for behaviour; docs/ holds feature flows, architecture and decisions. Start at docs/README.md and follow docs/RULES.md; read docs/WRITING.md before changing docs.
     rules:
       proposal:
         - "Besides Capabilities, list Docs to update: the feature docs and tech docs this change creates or updates, each marked new or updated."
       design:
         - "Write each significant decision here, naming the tech doc whose Decisions table will hold it once built (tech/architecture.md if it spans services), and list that doc under Docs to update."
       tasks:
         - "Update each doc under Docs to update in the task group whose code it describes, including its Decisions rows, code maps and implementation maps; a decision enters a tech doc only with the code that implements it."
     operations:
       archive:
         guidance:
           - "Archive with openspec archive <change> so delta specs merge into openspec/specs."
           - "Before archiving, check the Docs to update match the final code, code paths in docs exist, docs/README.md indexes every new spec and other doc, and the Features table in docs/overview.md lists every new feature doc."
     ```
5. For an existing codebase, continue with **bootstrap** if the user chose it. Otherwise stop; the docs grow with the work.

### bootstrap: build or migrate full docs for an existing project

Use when the user asks to build or rebuild the docs from what the project already has, or to migrate existing docs in another layout into this structure. Follow [references/bootstrap.md](references/bootstrap.md).

### record: write a decision or finished change back

Use whenever a design decision is made or changed (in discussion, during implementation, after testing), and when finishing a change from any tool.

1. Find each fact's home from the index and the Features table. Create a spec or doc from its template only when no home fits, and add it to the index (a feature doc: to the Features table).
2. Behaviour: with OpenSpec, write it as a delta spec in the change; archiving merges it. Without OpenSpec, edit the spec in place.
3. Decision: while its code is unbuilt, write it in the change's artifacts (design, plan), not in a tech doc. When the code lands, add or replace its row in the affected tech doc's Decisions table in the same commit (why, and what was rejected). Never keep the old choice alongside.
4. Everything else: update the home doc in place; replace the old rule, don't append history. Update the one-line summaries that link to it, and the code map and implementation map when code moved.
5. A shipped change moves what it built from `ideas/` into specs, feature and tech docs, and removes it from the idea doc (deleting it once empty). Update the Features table in `overview.md` when the change is user-visible or structural.
6. Resolved open question: remove it from `overview.md` and write the answer into its home.
7. Finished waitlist item: remove its row from `waitlist.md` and delete `waitlist/<id>.md`.
8. Deleted or moved file or code path: search `docs/`, `openspec/specs/`, `CLAUDE.md` and `AGENTS.md` for its path, then update the index, the Features table, every link, code path and Context line that names it. Point them at the new home, or remove them when nothing replaces it.
9. Commit doc updates in the same commit as the code they describe. OpenSpec: archive with `openspec archive <change>` so delta specs merge.

### waitlist: manage the backlog

Only when the user asks. Never add, reorder or reprioritise items on your own, and never turn a request into a waitlist item unless the user says to.

- **Add:** a row in the Order table of `waitlist.md`, its ID linking to a new `waitlist/<id>.md` written from [templates/waitlist-item.md](templates/waitlist-item.md). Its **Context** line lists the feature docs, specs and docs to start from, with section names when only part of a doc is needed, and spec paths written for the project's spec location. Place it where the user says; if they don't say, ask.
- **Reorder / edit:** as the user asks; the order lives only in the table.
- **Start:** the item's ID names the change (OpenSpec change, branch, plan). Read the table row, the item's file and the docs in its Context line, then follow links and code as `RULES.md` says.
- **Finish:** remove its row and delete its file automatically as part of **record**.

### tidy: review the docs for what agents must read

Use when the user asks to review, clean up or restructure the docs, or to cut their token cost.

1. Measure: list every doc's and spec's size (`wc -c`) and how often it is read (always loaded through `CLAUDE.md`, named in many Context lines, or rarely). Note that non-English text costs more tokens per byte.
2. Read every doc in full, then list findings by kind:
   - **Stale or wrong:** facts the code or later changes contradict, links to removed items, code paths or symbols that no longer exist, summaries that no longer match their home.
   - **History:** "replaced", "was", "moved from", removed items, done checkboxes, dated logs or rewrite notes. Git keeps them.
   - **Repeated:** a fact restated in full outside its home (a one-line linked summary is fine), a requirement restated in a feature or tech doc, a README that restates RULES, one-line sections that only point elsewhere.
   - **Misplaced:** build or toolchain facts in specs, normative SHALL/MUST outside specs, built decisions that live only in chat or change artifacts, decisions on unbuilt work in tech docs, domain terms defined outside the glossary.
   - **Gaps:** a feature where an agent cannot explain the trigger, inputs, main flow, state changes, outcomes, dependencies, constraints, failures and code locations from its feature doc and direct links (explain it from the docs alone, then compare with the code); a feature doc missing a template section or leaving it empty instead of "None"; every "Unknown" left in the docs (verify it against the code and replace it, or raise it as an open question); async flows whose Outcome claims more than the system guarantees; specs without a Tests line; tech docs without a code map; a capability with no feature doc and no Code map row, or one with only a Code map row that has several steps, state changes or async work; exact code paths outside implementation and code maps; Code columns too coarse to tell entries apart.
   - **Over budget:** docs over about 8 KB, or docs that tasks mostly read for one part. Propose splits along what a task needs together, and say which Context lines would change.
3. Present the findings and a commit plan; change nothing before the user approves. Raise reversals of recorded decisions as questions, not fixes.
4. Apply: fix stale, repeated and misplaced facts first (one commit), then gaps and splits (one commit). A split updates every link and its label, every Context line, the index in `docs/README.md`, the Features table in `docs/overview.md` and `RULES.md` where it names files.
5. Check every relative link and `#anchor` resolves and every code path named in docs exists, then report sizes before and after.
