# Writing Docs

How to write and keep the docs current. Read before changing any doc, spec or waitlist item; [RULES.md](RULES.md) says where each fact lives.

## One home

- Each fact has one authoritative home. Other docs may summarise it in a line and link to it; exact rules, values and contracts stay in the home.
- When a home changes, update the summaries that point at it in the same commit.
- A value held in a build or config file lives in that file; docs point to it.
- Specs, feature docs and tech docs describe only what is built. An idea not yet started is first recorded in `ideas/`; once work starts, its design and decisions live in the change's artifacts until its code lands.
- Ops runbooks live next to the code they operate and are listed in the index. Docs are Markdown.

## Specs

- One spec per capability, named after it in kebab-case. A capability is behaviour a user or caller can observe. Build, toolchain, dependency and image facts are not capabilities; they go in tech docs.
- A spec opens with `**Related:**` and `**Tests:**` lines, then `## Purpose` (one or two sentences), then `## Requirements`. Each `### Requirement:` states one rule with SHALL or MUST and has at least one `#### Scenario:` written as WHEN/THEN.
- Normative words (SHALL, MUST) appear only in specs.
- With OpenSpec, a change states spec changes as delta specs (ADDED / MODIFIED / REMOVED / RENAMED) and archiving merges them into `openspec/specs/`. Never edit `openspec/specs/` outside a change. Without OpenSpec, edit the spec in the same commit as the code.

## Feature docs

- One per feature, user-facing or not (background jobs and integrations count): its entry points, flow, state changes, failures and code locations. Skip it only when the spec's Purpose and a row in a tech doc's Code map still pass the feature test in [RULES.md](RULES.md); anything with several steps, state changes, async work or recovery needs a feature doc.
- Fill every section of the template. Write "None" only when a section is confirmed not to apply. When a fact is unverified, write "Unknown" and name what needs checking. Never infer a guarantee from a symbol name or an existing description alone.
- Entry points give each trigger, who can use it (role, permission, flag or config) and its input.
- Each flow is a `### <flow>` of numbered steps ending in an **Outcome** line. A step names the component that acts, by stable symbol, what it hands on and the state it changes. For async work the Outcome states the immediate result (accepted, queued), the eventual result, retry behaviour and what happens when retries are exhausted; never claim a delivery the system does not guarantee.
- State and dependencies say what the feature owns, what it uses that others own, and the events, jobs and calls it emits or consumes. Schemas and contracts stay in tech docs; link to them.
- Before changing holds what the code doesn't make obvious: invariants, required ordering, idempotency, traps.
- Summarise constraints in a line and link to their spec section; no requirements or scenarios.
- Domain terms live in the glossary in [overview.md](overview.md); link to it.

## Tech docs

- One per service or topic. The Code map lists the modules a reader needs, with paths and stable symbols, not every file.
- Data model, Interfaces and events, and Runtime and configuration are the homes for the schemas, contracts and config that feature docs link to. Describe ownership, the fields that matter, transaction boundaries and delivery guarantees; link to the authoritative schema or config file rather than copying every field. Omit a section the topic doesn't have.
- Sections, in this order, omitting optional ones: Structure, Code map, Data model, Interfaces and events, Runtime and configuration, Build and deployment, Conventions, Before changing, Risks, How to check.
- Tech docs have no Decisions table. A built decision that rules out a plausible, harmful alternative becomes one bullet in Before changing: `Don't <alternative>: <what breaks>. <What the code does instead, by stable symbol>.` The full reasoning stays in the change's design (the archived `design.md` with OpenSpec); git keeps the history. A trap enters the doc in the same commit as the code that implements it, and a changed trap replaces its bullet. A trap that spans services goes in `tech/architecture.md`.
- A trap that is already a spec requirement links the spec instead of restating it.
- Library version pins that need a reason go in the Library pins table (`Library | Pin | Why`) in `tech/versions.md`; the pinned value itself stays in the build file.
- Diagrams show structure, as Mermaid or ASCII in a code block. Write flows as numbered steps, not diagrams.

## Code paths

- Exact file paths live only in feature implementation maps and tech code maps; other text may name stable symbols. Specs name their test files; the index in [README.md](README.md) and the Features table in [overview.md](overview.md) name directories, or a file path or stable symbol only when no directory tells two entries apart. Detailed ownership stays in the maps.

## Keeping docs current

- A change is finished when its specs and docs match the code. Doc updates go in the same commit as the code they describe; delta specs merge when the change is archived. A built trap that lives only in chat, a commit message, a plan or a change artifact is not recorded.
- Plans and in-flight change artifacts (proposal, design, tasks, delta specs, superpowers plans, ...) are working material for one change.
- Update docs in place: replace the old rule rather than appending history.
- When a change ships, move what it built from `ideas/` into specs, feature and tech docs, written as current behaviour, and remove it from the idea doc; delete an idea doc once it is empty. Update the feature list in [overview.md](overview.md).
- When an idea is dropped, delete it from `ideas/`.
- When an open question is resolved, remove it from [overview.md](overview.md) and record the answer in its home.
- When adding a doc or spec, add it to the index in [README.md](README.md) (a feature doc: to the Features table in [overview.md](overview.md)) and to the **Context** line of every waitlist item file that needs it.
- When deleting or moving a doc, spec, idea or waitlist file, or a code path that docs name, search `docs/`, the specs, `CLAUDE.md` and `AGENTS.md` for it and update the index, the Features table, every link, code path and **Context** line, in the same commit. Point them at the new home, or remove them when nothing replaces it.

## Writing for agents

Agents read whole files, so every byte is read many times. Aim for the least total reading per task, not just small files.

- Keep a doc under about 8 KB. Split a larger one by what a task needs together, and point Context lines at the part a task needs.
- Prefer tables and bullets to prose.
- State current facts only: no "replaced", "was", "moved from", removed items, done checkboxes or dated logs.
- Open each doc with `**Related:**` links to its neighbours.
- Name code by path and stable symbol (`src/billing/invoice.ts` `createInvoice`), never by line number.
- Put check commands ("How to check") at the end of a doc.
- No section that only points to another doc; link from the sentence that needs it.
- Name sections in a Context line when only part of a doc is needed.
- Check the feature test in [RULES.md](RULES.md) by explaining a feature from the docs alone, then comparing that explanation with the code.

## Waitlist

- [waitlist.md](waitlist.md) and `waitlist/` change only when the user asks: never add, reorder or reprioritise items on your own.
- When a waitlist item is finished, remove its row and its file in the same commit.
