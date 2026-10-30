# Bootstrap: build full docs for an existing project

Goal: every design fact the project relies on has one home (spec, ADR or doc), the homes describe what the code does today, and the old sources are retired.

Write a plan and get approval before writing; propose a doc map (step 2) as part of it.

## 1. Inventory the sources

List every place design facts live today, and read them in full:

- Existing docs (`docs/`, `README.md`, requirement or design files).
- Tool specs and plans: `openspec/specs/`, the archived changes in `openspec/changes/archive/` (the "why" behind decisions, for ADRs), superpowers plans, existing ADRs.
- Agent instructions (`CLAUDE.md`, `AGENTS.md`): conventions that belong in tech docs.
- The code: schema and migrations, API schema, routes and pages, config, tests (tests show the real edge cases).

Note where sources are stale or disagree. Old requirement docs often list work that was never built.

## 2. Map facts to homes

Draft the map before writing:

```
specs/<capability>   one per behaviour a user or caller can observe
decisions/NNNN-*.md  one per significant decision found (from archived changes,
                     design docs, decision tables in tech docs)
tech/<topic>.md      architecture, data model, API, build, deployment, one per service
features/<area>.md   only flows that span two or more specs
ideas/<area>.md      planned-but-unbuilt design the user wants to keep
overview.md          product, goals, glossary, what exists today, open questions
waitlist.md          only items the user asks for (planned-but-unbuilt work is
                     listed for the user to decide, not added on your own)
```

- Group specs by capability a user would name, not by the old files or the changes that created them. Merge specs that split one capability; split specs that mix several.
- Existing specs that hold build, toolchain, dependency or image facts move into tech docs.
- A rule that spans capabilities gets one home, the capability that owns the concept; others link to it.
- List the ADR candidates (title plus one line each) for the user to cut before writing them.
- Present the map to the user with what goes in each home.

## 3. Write

- State current behaviour, checked against the code. A requirement that the code doesn't implement goes to the user as a question, never into a spec; if the user wants to keep it, it goes into `ideas/`.
- Specs follow [../templates/spec.md](../templates/spec.md): Purpose, then requirements with SHALL and WHEN/THEN scenarios carrying exact values, limits and edge cases (from old specs and tests).
- Backfilled ADRs follow [../templates/decision.md](../templates/decision.md), dated when the decision was made (the archived change's date), with the reasons the sources give. Don't invent reasons; mark unknown context as unknown.
- Move conventions out of `CLAUDE.md` / `AGENTS.md` into tech docs when they are design facts, leaving those files with a pointer if the user agrees.
- Fill the index in `README.md` and "What exists today" in `overview.md`.
- Put conflicts and undecided points in Open questions in `overview.md`.

## 4. Check

- Every source fact is either in exactly one home, deliberately dropped (and said so), or raised as an open question.
- Every spec, doc and ADR is in the index; every link resolves.
- No fact is restated in two homes; no SHALL/MUST outside specs.
- No doc holds history outside ADRs; docs stay within the size budget in `RULES.md` ("Writing for agents").

## 5. Retire the old sources

With the user's approval:

- Delete migrated files (old requirement docs, specs whose facts moved to tech docs); git history keeps them.
- Keep `openspec/changes/archive/` as history; it is not read as the source of truth.

Commit in logical steps (for example: rules and skeleton, specs, tech docs and ADRs, retire old sources), following the project's commit conventions.
