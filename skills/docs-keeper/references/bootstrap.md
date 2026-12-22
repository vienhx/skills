# Bootstrap: build or migrate full docs for an existing project

Goal: every design fact the project relies on has one home (spec, feature doc or tech doc), the homes describe what the code does today, every feature passes the feature test in `RULES.md`, and the old sources are retired.

The same steps migrate a project whose docs use another layout (for example ADRs, a long single rules file, or analysis notes): its existing docs are sources like any other.

Write a plan and get approval before writing; propose a doc map (step 2) as part of it.

## 1. Inventory the sources

List every place design facts live today, and read them in full:

- Existing docs in any layout (`docs/`, `README.md`, requirement or design files, ADRs, analysis notes, rules files).
- Tool specs and plans: `openspec/specs/`, the archived changes in `openspec/changes/archive/` (the "why" behind decisions), superpowers plans.
- Agent instructions (`CLAUDE.md`, `AGENTS.md`, an existing `docs/RULES.md`): conventions that belong in tech docs, and project-specific doc rules to carry into the new `RULES.md` or `WRITING.md`.
- The code: entry points (routes, pages, commands, jobs, event handlers), modules, schema and migrations, API schema, config, tests (tests show the real edge cases and failure paths).

Note where sources are stale or disagree. Old requirement docs often list work that was never built.

## 2. Map facts to homes

Draft the map before writing:

```
specs/<capability>    one per behaviour a user or caller can observe
features/<feature>.md one per feature, user-facing or not: entry points, flow,
                      failures, implementation map
tech/<topic>.md       structure, code map, conventions, build, deployment,
                      traps (Before changing); one per service or topic
ideas/<area>.md       planned-but-unbuilt design the user wants to keep
overview.md           product, goals, glossary, feature list, open questions
waitlist.md           only items the user asks for (planned-but-unbuilt work is
                      listed for the user to decide, not added on your own)
```

- Group specs by capability a user would name, not by the old files or the changes that created them. Merge specs that split one capability; split specs that mix several.
- List features as a user would name them, each with its entry points and the specs it relies on. Include background jobs and integrations. Skip a feature doc only when the spec's Purpose and a tech doc Code map row still explain the feature in full; anything with several steps, state changes, async work or recovery needs one. Write "Unknown" for facts the code doesn't settle, naming what needs checking.
- Existing specs that hold build, toolchain, dependency or image facts move into tech docs.
- A rule that spans capabilities gets one home, the capability that owns the concept; others summarise and link to it.
- List the traps found: decisions in force that rule out a plausible alternative that would break something (one line each, with the tech doc that will hold it) for the user to cut. Other decisions stay in their sources' history, not in docs.
- Map the facts in sources that will be retired, not only the obvious ones: current limitations and operating conditions -> Failures and limitations or Risks; unresolved findings -> Open questions; reasons and consequences behind decisions in force -> Before changing traps, Risks or Conventions; version pins with a reason -> the Library pins table in `tech/versions.md`.
- Carry project-specific rules from an existing rules file into `RULES.md` or `WRITING.md`; raise any that conflict with the templates as questions.
- Present the map to the user with what goes in each home.

## 3. Write

- State current behaviour, checked against the code, and sort what you find:
  - Behaviour the code implements and the sources intend (or don't contradict) -> a spec requirement.
  - Code behaviour that looks like a defect, or that a source contradicts -> never a SHALL. Describe it under Failures and limitations in the feature doc and raise it in Open questions.
  - A source requirement the code doesn't implement -> a question for the user: unbuilt work (`ideas/`), a known defect (Failures and limitations), or dropped. Don't decide it yourself.
- Specs follow [../templates/spec.md](../templates/spec.md): Related and Tests lines, Purpose, then requirements with SHALL and WHEN/THEN scenarios carrying exact values, limits and edge cases (from old specs and tests).
- Feature docs follow [../templates/feature.md](../templates/feature.md). Trace each flow through the code: trigger and input, components, state changes, outcome, failure paths; then what the feature owns, uses and emits, and the invariants a change must keep. Name code by stable symbol in steps and by path in the implementation map. [feature-example.md](feature-example.md) shows the level of detail.
- Tech docs follow [../templates/tech.md](../templates/tech.md), with a code map of the modules a reader needs, not every file. Traps go in Before changing as `Don't <alternative>: <what breaks>.` with what breaks taken from the sources. Don't invent consequences; when the sources don't say what breaks, it is not a trap.
- Move conventions out of `CLAUDE.md` / `AGENTS.md` into tech docs when they are design facts, leaving those files with a pointer if the user agrees.
- Fill the index in `README.md` (every spec and non-feature doc) and the Features table in `overview.md` (every feature and its docs). Their Code columns name the directories each entry owns, as deep as needed to tell entries apart; a file path or stable symbol only when entries share a directory.
- Put conflicts and undecided points in Open questions in `overview.md`.

## 4. Check

- Every source fact is either in exactly one home, deliberately dropped (and said so), or raised as an open question.
- Every spec and non-feature doc is in the index, and every feature doc in the Features table; every link, `#anchor` and code path resolves.
- No fact is restated in full outside its home; no SHALL/MUST outside specs; no suspected defect written as a SHALL.
- Each feature passes the feature test in `RULES.md`: explain it from the docs alone, compare that with the code, and fix the doc where they differ.
- No doc holds history; docs stay within the size budget in `WRITING.md` ("Writing for agents").

## 5. Retire the old sources

With the user's approval:

- Delete a source only once its current facts are in their homes (step 4). Delete migrated files (old requirement docs, ADRs, analysis notes, specs whose facts moved to tech docs); git history keeps them.
- Keep `openspec/changes/archive/` as OpenSpec's own record; it is not read as the source of truth.

Commit in logical steps (for example: rules and skeleton, specs, feature and tech docs, retire old sources), following the project's commit conventions.
