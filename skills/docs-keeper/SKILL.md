---
name: docs-keeper
description: Set up and maintain a project's docs (specs, feature docs, tech docs; current state only) so agents understand features without reading code deeply. Use when the user asks to set up docs (init), build or migrate full docs for an existing codebase (bootstrap), record a decision or finished change (record), manage waitlist items (waitlist), or review and clean up the docs (tidy). Also use before planning or finishing any change in a project that has docs/RULES.md.
---

# Project Docs

Every design fact has exactly one authoritative home, and docs hold the current state only (git keeps the history). The home of each kind of fact and the reading rules are in [templates/RULES.md](templates/RULES.md); how to write each kind of doc and keep it current is in [templates/WRITING.md](templates/WRITING.md). Read both before any workflow.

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
5. For an existing codebase, continue with **bootstrap** if the user chose it. Otherwise stop; the docs grow with the work.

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

Use when the user asks to review, clean up or restructure the docs, or to cut their token cost.

1. Measure: list every doc's and spec's size (`wc -c`) and how often agents actually read it. From the project root, run [scripts/doc_reads.py](scripts/doc_reads.py) with the project's transcript folders (`uv run <skill>/scripts/doc_reads.py ~/.claude/projects/*<repo-name>*` covers its worktrees too); it tallies reads and tokens per doc across sessions and subagents. Without transcripts, estimate: always loaded through `CLAUDE.md`, named in many Context lines, or rarely. Note that non-English text costs more tokens per byte.
2. Read every doc in full, then list findings by kind:
   - **Stale or wrong:** run [scripts/docs_check.py](scripts/docs_check.py) from the project root (`uv run <skill>/scripts/docs_check.py`) for broken links and anchors, missing code paths, sizes and crowded Code cells. Then by reading: facts the code or later changes contradict, links to removed items, code paths or symbols that no longer exist, summaries that no longer match their home.
   - **History:** "replaced", "was", "moved from", removed items, done checkboxes, dated logs or rewrite notes. Git keeps them.
   - **Repeated:** a fact restated in full outside its home (a one-line linked summary is fine), a requirement restated in a feature or tech doc, a README that restates RULES, one-line sections that only point elsewhere.
   - **Misplaced:** build or toolchain facts in specs, normative SHALL/MUST outside specs, built traps that live only in chat or change artifacts, traps on unbuilt work in tech docs, version pins outside the Library pins table, domain terms defined outside the glossary.
   - **Gaps:** a feature that fails the feature test in `RULES.md` (explain it from the docs alone, then compare with the code); a feature doc missing a template section or leaving it empty instead of "None"; every "Unknown" left in the docs (verify it against the code and replace it, or raise it as an open question); async flows whose Outcome claims more than the system guarantees; specs without a Tests line; tech docs without a code map; a capability with no feature doc and no Code map row, or one with only a Code map row that has several steps, state changes or async work; exact code paths outside implementation and code maps; Code columns too coarse to tell entries apart, or too fine: index Code cells listing symbols where a directory already tells rows apart (exact symbols belong in the maps, and each extra one is another place to keep in sync).
   - **Decisions to fold:** a Decisions table or `*-decisions.md` doc. Fold it into traps with [references/fold-decisions.md](references/fold-decisions.md).
   - **Over budget:** docs over about 8 KB that agents read whole, or docs that tasks mostly read for one part. A large doc that `doc_reads.py` shows is read by section (tokens per read well under its size) costs little; leave it. Propose splits along what a task needs together, and say which Context lines would change.
3. Present the findings and a commit plan; change nothing before the user approves. Raise reversals of recorded traps as questions, not fixes.
4. Apply: fix stale, repeated and misplaced facts first (one commit), then gaps and splits (one commit). A split updates every link and its label, every Context line, the index in `docs/README.md`, the Features table in `docs/overview.md` and `RULES.md` where it names files.
5. Run `scripts/docs_check.py` until it reports no broken links, anchors or code paths, then report sizes before and after.
