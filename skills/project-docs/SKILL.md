---
name: project-docs
description: Keep a project's design facts in one home each - specs for behaviour, ADRs for decisions, docs/ for architecture, flows and the product - written for agents and readable by people. Use when the user asks to set up docs for a project (init), build full docs for an existing codebase (bootstrap), record a decision or finished change (record), add, reorder or remove waitlist items (waitlist), or review and clean up the docs to cut what agents must read (tidy). Also use before planning or finishing any change in a project that has docs/RULES.md, whatever tool drives the change (OpenSpec, superpowers, plain chat).
---

# Project Docs

Every design fact has exactly one home:

| Fact | Home |
| --- | --- |
| Behaviour (what the system must do, testable) | Specs: `openspec/specs/<capability>/spec.md`, or `docs/specs/<capability>.md` without OpenSpec |
| Why a significant choice was made | ADRs: `docs/decisions/NNNN-<slug>.md` |
| How it is built | `docs/tech/<topic>.md` |
| A flow across several specs | `docs/features/<area>.md` |
| Design not built yet | `docs/ideas/<area>.md`, or an open change |
| Product, glossary, what exists today, open questions | `docs/overview.md` |

Plans and in-flight change artifacts (proposal, design, tasks, delta specs) are working material for one change. The rules agents follow every session live in `docs/RULES.md`, copied from [templates/RULES.md](templates/RULES.md) into each project that opts in. The template is generic; each project edits its copy for its own spec location, folders, service docs and how docs are populated, and that copy wins over this skill.

## Doc layout

```
openspec/specs/<capability>/spec.md   behaviour, one spec per capability
docs/
  README.md      how to use these docs + index (doc -> what it covers)
  RULES.md       the rules for agents (copied from the template, then customised)
  overview.md    product, goals, glossary, what exists today, open questions
  waitlist.md    ordered backlog table; changed only on request
  waitlist/<id>.md  one file per waitlist item: goal, scope, Context line
  decisions/     ADRs: 0000-template.md, then 0001-<slug>.md, ...
  features/*.md  flows that span two or more specs (optional)
  tech/*.md      architecture, conventions, data model, API, build, deployment
  ideas/*.md     design not built yet, same shape as specs and tech docs
```

A project may add folders of its own (for example `economy/` for content numbers). The index in `docs/README.md` is the contract: every doc, spec and ADR is listed there with what it covers.

**What goes where**
- An observable behaviour or domain rule -> a spec requirement with WHEN/THEN scenarios ([templates/spec.md](templates/spec.md) shows the shape). One spec per capability, named after it.
- Build, toolchain, dependency, image or deployment facts -> the service's tech doc, never a spec.
- A choice that is hard to reverse, spans modules or services, or rejects an obvious alternative -> an ADR from [templates/decision.md](templates/decision.md). A small local choice -> a row in its tech doc's Decisions table.
- A flow that spans two or more specs -> `features/<area>.md` from [templates/feature.md](templates/feature.md): purpose, flow, terms, links. Never requirements.
- How a service or topic is built -> `tech/<topic>.md` from [templates/tech.md](templates/tech.md).
- Anything not built yet -> `ideas/<area>.md` or an open change. When it ships it moves into specs and tech docs; a dropped idea is deleted.
- Each fact has exactly one home. Other docs link to it and never restate it.

**Writing for agents.** Agents read whole files, so size is cost. Follow the "Writing for agents" rules in [templates/RULES.md](templates/RULES.md): small docs split by what a task needs together, tables over prose, current facts only, checks and logs at the end of a section.

## Workflows

Follow the user's global and project rules on plans and approval before writing anything.

### init: set a project up

Use when the user asks to add project docs to a project.

1. Read what exists: `CLAUDE.md`, `AGENTS.md`, `README.md`, `docs/`, `openspec/`. Don't overwrite an existing doc; propose merging instead.
2. Copy the templates into `docs/`: [RULES.md](templates/RULES.md), [README.md](templates/README.md), [overview.md](templates/overview.md), [waitlist.md](templates/waitlist.md), and [decision.md](templates/decision.md) as `decisions/0000-template.md`. Create an empty `docs/waitlist/`. Fill in the project's name and one-line description.
3. Customise `docs/RULES.md` with the user: spec location (OpenSpec or `docs/specs/`), extra folders, one tech doc per service or not, and how docs are populated (bootstrap now, or lazily the first time work touches an area). Ask; don't assume. Then clean the index in `docs/README.md`: delete every example row (keep the group headings), and set the spec link path to the chosen location (`specs/<capability>.md` without OpenSpec). The index lists only files that exist.
4. Wire the rules so every agent loads them:
   - `CLAUDE.md`: add a `## Docs` section containing the line `@docs/RULES.md`.
   - `AGENTS.md` (create it if the project uses Codex or other agents, or if it already exists): add `Follow the rules in docs/RULES.md. Start at docs/README.md.`
   - `openspec/config.yaml`, if the project uses OpenSpec: merge in these keys. `context` is a string; each `rules.<artifact>` and `operations.archive.guidance` must be a list of strings, or OpenSpec ignores it.
     ```yaml
     context: |
       Specs in openspec/specs are the source of truth for behaviour; docs/ holds architecture, ADRs and flows. Start at docs/README.md and follow docs/RULES.md.
     rules:
       proposal:
         - "Besides Capabilities, list Docs to update: the tech docs, feature docs and ADRs this change creates or updates, each marked new or updated."
       design:
         - "Write each significant decision as a new ADR in docs/decisions/ and list it under Docs to update; design.md is working material."
       tasks:
         - "Update each doc under Docs to update in the task group whose code it describes."
     operations:
       archive:
         guidance:
           - "Archive with openspec archive <change> so delta specs merge into openspec/specs."
           - "Before archiving, check the Docs to update match the final code and docs/README.md indexes every new spec, doc and ADR."
     ```
5. For an existing codebase, continue with **bootstrap** if the user chose it. Otherwise stop; the docs grow with the work.

### bootstrap: build full docs for an existing project

Use when the user asks to build or rebuild the docs from what the project already has. Follow [references/bootstrap.md](references/bootstrap.md).

### record: write a decision or finished change back

Use whenever a design decision is made or changed (in discussion, during implementation, after testing), and when finishing a change from any tool.

1. Find each fact's home from the index. Create a spec, doc or ADR from its template only when no home fits, and add it to the index.
2. Behaviour: with OpenSpec, write it as a delta spec in the change; archiving merges it. Without OpenSpec, edit the spec in place.
3. Significant decision: write a new ADR. If it changes an earlier one, the new ADR supersedes it and the old one's Status becomes `superseded by NNNN`; never rewrite an accepted ADR.
4. Everything else: update the home doc in place; replace the old rule, don't append history. Keep links from other docs pointing at it.
5. A shipped change moves what it built from `ideas/` into specs and tech docs, and removes it from the idea doc (deleting it once empty). Update "What exists today" in `overview.md` when the change is user-visible or structural.
6. Resolved open question: remove it from `overview.md` and write the answer into its home.
7. Finished waitlist item: remove its row from `waitlist.md` and delete `waitlist/<id>.md`.
8. Deleted or moved file: search `docs/`, `openspec/specs/`, `CLAUDE.md` and `AGENTS.md` for its path, then update the index, every link and every Context line that names it. Point them at the fact's new home (for a shipped idea, its spec or tech doc), or remove them when nothing replaces it.
9. Commit doc updates in the same commit as the code they describe. OpenSpec: archive with `openspec archive <change>` so delta specs merge.

### waitlist: manage the backlog

Only when the user asks. Never add, reorder or reprioritise items on your own, and never turn a request into a waitlist item unless the user says to.

- **Add:** a row in the Order table of `waitlist.md`, its ID linking to a new `waitlist/<id>.md` written from [templates/waitlist-item.md](templates/waitlist-item.md). Its **Context** line lists the only specs and docs needed to work on it, with section names when only part of a doc is needed. Place it where the user says; if they don't say, ask.
- **Reorder / edit:** as the user asks; the order lives only in the table.
- **Start:** the item's ID names the change (OpenSpec change, branch, plan). Read the table row, the item's file, and only the docs in its Context line.
- **Finish:** remove its row and delete its file automatically as part of **record**.
- **Migrating** an older `waitlist.md` that holds item sections: move each section into `waitlist/<id>.md` (heading without the number, relative links prefixed with `../`), link the IDs in the table, and update `RULES.md` from the template. Only when the user asks.

### tidy: review the docs for what agents must read

Use when the user asks to review, clean up or restructure the docs, or to cut their token cost.

1. Measure: list every doc's and spec's size (`wc -c`) and how often it is read (always loaded through `CLAUDE.md`, named in many Context lines, or rarely). Note that non-English text costs more tokens per byte.
2. Read every doc in full, then list findings by kind:
   - **Stale or wrong:** facts the code or later changes contradict, links to removed items, dangling references, ADRs whose Status no longer matches.
   - **History:** "replaced", "was", "moved from", removed instances or items, done checkboxes, dated rewrite notes outside ADRs. They belong in ADRs, the changelog or git.
   - **Repeated:** a fact restated outside its home, a requirement restated in a feature or tech doc, a README that restates RULES, one-line sections that only point elsewhere.
   - **Misplaced:** build or toolchain facts in specs, normative SHALL/MUST outside specs, significant decisions with no ADR, feature docs covering a single spec.
   - **Over budget:** docs over about 8 KB, or docs that tasks mostly read for one part. Propose splits along what a task needs together, and say which Context lines would change.
3. Present the findings and a commit plan; change nothing before the user approves. Raise reversals of recorded decisions as questions, not fixes.
4. Apply: fix stale, repeated and misplaced facts first (one commit), then splits (one commit). A split updates every link and its label, every Context line, the index in `docs/README.md` and `RULES.md` where it names files.
5. Check every relative link and `#anchor` resolves, then report sizes before and after.
