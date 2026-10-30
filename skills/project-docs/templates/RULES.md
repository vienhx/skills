# Docs Rules

Rules for every agent working in this repository. Copied from the `project-docs` skill template; edit here for project-specific rules (spec location, extra folders, service docs, how docs are populated).

## Reading

- Start at [README.md](README.md). Read only the docs the work needs; a waitlist item's file (`waitlist/<id>.md`) has a **Context** line listing them.
- Read the relevant specs and docs before planning or writing any change, plan or code.

## Source of truth

Each kind of fact has one home:

| Fact | Home |
| --- | --- |
| Behaviour: what the system must do, testable | Specs: `openspec/specs/<capability>/spec.md` (without OpenSpec: `specs/<capability>.md`) |
| Why a significant choice was made | ADRs: `decisions/NNNN-<slug>.md` |
| How it is built: architecture, data model, API shape, conventions, build, deployment | `tech/<topic>.md` |
| A flow that spans several specs | `features/<area>.md` |
| Design not built yet | `ideas/<area>.md`, or an open change |
| Product, goals, glossary, what exists today, open questions | [overview.md](overview.md) |

- Each fact has one home. Other docs link to it and never restate it. A value held in a build or config file lives in that file; docs point to it.
- Specs, features and tech docs describe only what is built. ADRs record what was decided and why.
- If code and docs disagree, raise the conflict; don't silently follow either. Fix whichever is wrong in the same commit.
- Plans and in-flight change artifacts (proposal, design, tasks, delta specs, superpowers plans, ...) are working material for one change until it is finished.

## Specs

- One spec per capability, named after it in kebab-case. A capability is behaviour a user or caller can observe. Build, toolchain, dependency and image facts are not capabilities; they go in tech docs.
- A spec opens with `## Purpose` (one or two sentences), then `## Requirements`. Each `### Requirement:` states one rule with SHALL or MUST and has at least one `#### Scenario:` written as WHEN/THEN.
- Normative words (SHALL, MUST) appear only in specs.
- With OpenSpec, a change states spec changes as delta specs (ADDED / MODIFIED / REMOVED / RENAMED) and archiving merges them into `openspec/specs/`. Never edit `openspec/specs/` outside a change. Without OpenSpec, edit the spec in the same commit as the code.

## Decisions (ADRs)

- Write an ADR for a choice that is hard to reverse, spans more than one module or service, or rejects an obvious alternative. A small local choice stays a line in its tech doc.
- Copy the shape of [decisions/0000-template.md](decisions/0000-template.md); number ADRs in order.
- An accepted ADR is never edited except its Status. To change a decision, write a new ADR that supersedes it and set the old one's Status to `superseded by NNNN`.
- Specs and tech docs link to the ADR from the sentence that relies on it.

## Feature docs

- Written only when a flow spans two or more specs: Purpose, Flow, Domain terms, and links to the specs and ADRs.
- No requirements or scenarios; those live in specs.

## Keeping docs current

- A change is finished when its specs, docs and ADRs match the code. Doc updates go in the same commit as the code they describe; delta specs merge when the change is archived. A decision that lives only in chat, a commit message, a plan or a change artifact is not recorded.
- Update specs and docs in place: replace the old rule rather than appending history. ADRs are the only history kept in `docs/`.
- When a change ships, move what it built from `ideas/` into specs and tech docs, written as current behaviour, and remove it from the idea doc; delete an idea doc once it is empty. Update "What exists today" in [overview.md](overview.md).
- When an idea is dropped, delete it from `ideas/`; git keeps the history.
- When an open question is resolved, remove it from [overview.md](overview.md) and record the answer in its home.
- When adding a doc, spec or ADR, add it to the index in [README.md](README.md) and to the **Context** line of every waitlist item file that needs it.
- When deleting or moving a doc, spec, idea or waitlist file, search for its path and update the index, every link and every **Context** line that names it, in the same commit. Point them at the fact's new home, or remove them when nothing replaces it.

## Where other docs go

- **Analyses:** `analyses/`, dated snapshots of plans and investigations. Never updated; check current behaviour against code and the home docs.
- **Ops runbooks:** next to the code they operate, listed in the index.
- Docs are Markdown.

## Writing for agents

Agents read whole files, so every byte is read many times.

- Keep a doc under about 8 KB. Split a larger one by what a task needs together, and point Context lines at the part a task needs.
- Prefer tables and bullets to prose.
- State current facts only. No history: no "replaced", "was", "moved from", removed items or done checkboxes; ADRs, the changelog and git keep those.
- Open each doc with `**Related:**` links to its neighbours (specs, ADRs, tech docs).
- Put verification logs ("Verified …") and check commands ("How to check") at the end of their section, after the decisions.
- No section that only points to another doc; link from the sentence that needs it.
- "What exists today" in [overview.md](overview.md) is one line per area, linking its home.
- Name sections in a Context line when only part of a doc is needed.

## Waitlist

- [waitlist.md](waitlist.md) and `waitlist/` change only when the user asks: never add, reorder or reprioritise items on your own.
- When a waitlist item is finished, remove its row and its file in the same commit.
