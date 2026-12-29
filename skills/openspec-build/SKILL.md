---
name: openspec-build
description: Run a full OpenSpec feature build (explore, propose, review, apply, review) on its own, stopping only for decisions that change the logic and have more than one reasonable answer. Resumable across /clear. Use when the user types /openspec-build or asks to build a feature through the whole OpenSpec flow in one go. Never commits or pushes.
argument-hint: "[idea text | change-name | change-name restart]"
---

# OpenSpec Build

Drive one change from idea to reviewed code:

```
Explore ─▶ Propose ⇄ review loop ─▶ Apply ⇄ review loop ─▶ Finish
 (main)     (main)                   (subagent)
```

Explore and propose run in the main session, because explore has already loaded the context propose needs. Apply runs in a subagent so its edits and build output stay out of the main session. Reviews run on Codex, which costs no Claude tokens, or on a separate Opus subagent.

Invoking this skill is the user's approval for every phase. Do not ask for a plan inside a phase. Never commit, push, or archive. The user does that after Finish.

The state file `.openspec-build/<change>.md` at the repo root is the source of truth for resume. Review prompts and findings live next to it in `.openspec-build/<change>/`. Prompt templates are in [prompts.md](prompts.md), the Codex runner is [codex-review.sh](codex-review.sh), and the reading rules every reviewer gets are in [review-rules.md](review-rules.md), all next to this file.

**Guidelines:** language conventions live in skills named `guideline-<lang>` (for example `guideline-go`), installed at `~/.claude/skills/guideline-<lang>/SKILL.md`. They only load rules into context. The change's guidelines are the installed `guideline-<lang>` skills for the languages it touches, recorded in the state file. Whoever writes the change works with them loaded: the main session for propose and proposal fixes (invoke them again after a `/clear`), and the apply agent through its prompt. Reviews do not check conventions.

## Autonomy

Run every phase without stopping when the next step is clear: the specs, the recorded decisions or the code settle it, or the choice does not change behavior and has a recommended default. Record each choice made this way in the state file's Decisions (with its reason) and keep going. A behavior or logic choice with more than one reasonable answer is always asked, even when you have a recommendation.

Stop and ask only when:
- a choice changes behavior or logic and more than one answer is reasonable, or
- a step failed and the way forward is not obvious.

When stopping, ask everything open at that point in one `AskUserQuestion` (up to 4 questions per call; put any others in a further call), each question with a recommended default. Between phases, report progress in one line, without waiting.

---

## Phase 0: Preflight & Resume

1. **Log folder:** run from the repo root (`git rev-parse --show-toplevel`). If `git check-ignore -q .openspec-build` fails, append `.openspec-build` to `$(git rev-parse --git-path info/exclude)`.
2. **OpenSpec root:** run `openspec list --json`. If `root` is `null`, stop and tell the user this project has no OpenSpec root. Never run `openspec init` yourself.
3. **Reviewer:** if `command -v codex` succeeds, the reviewer is `codex`, otherwise it is `claude` (an Opus subagent). Tell the user which one in one line.
4. **Resume:** if `$ARGUMENTS` names a change with a state file, or exactly one state file exists and no argument was given, resume at its recorded `Phase` and say so in one line. If `$ARGUMENTS` ends with `restart`, instead delete the state file and the change's `.openspec-build/<change>/` folder (not the OpenSpec change itself) and start at Phase 1.
5. **Existing change, no state file:** if `$ARGUMENTS` names an OpenSpec change with no state file, pick the start: no task checked in `tasks.md` → the proposal review (Phase 2, step 3); some checked → apply (Phase 4). Ask only if neither fits (for example every task is checked). Create the state file with an empty Decisions section, the change's guidelines and its review levels. A resumed state file with no `Review levels` gets them picked the same way.

## State file

Create it as soon as the change name is known (end of Phase 1). Update it after every step, before telling the user, so a `/clear` at any point loses nothing.

```markdown
# openspec-build: <change>
Phase: EXPLORE | PROPOSE | PROPOSAL_REVIEW | APPLY | CODE_REVIEW | DONE
Reviewer: codex | claude
Review levels: proposal <level>, code <level>
Apply model: sonnet | opus
Apply agent: <agent id, or none>
Proposal reviewer: <agent id, or none>
Code reviewer: <agent id, or none>
Guidelines: <guideline-go, ... | none>

## Decisions
<scope, out of scope, each decision with its reason and who made it (user | auto)>

## Rounds
| Target | Round | Reviewer | Findings file | Decisions | Status |
```

---

## Phase 1: Explore (main session)

1. Invoke the `openspec-explore` skill with the idea from `$ARGUMENTS` and follow it, answering from the code and the repo what you can. Ask the user only the questions the Autonomy rule allows, all in one `AskUserQuestion`. These rules replace openspec-explore's one-question-at-a-time and capture-confirmation rules: do not offer to capture or wait for a yes. Phase 2 creates the change.
2. When nothing is left to ask, settle the scope, out of scope, and each decision with its reason, and pick a kebab-case change name.
3. Write the state file with `Phase: PROPOSE`, the decisions, and the change's guidelines. Show the change name, scope and decisions in a few lines and go straight to Phase 2.

## Phase 2: Propose (main session)

1. Invoke each skill in `Guidelines`, then the `openspec-propose` skill for the change name, giving it the decisions from the state file as the description. On a resume after `/clear`, read the state file first.
2. Run `openspec validate "<change>"` and fix any errors it reports.
3. Pick the proposal's **Review level** from the decisions and design, record it with a one-line reason, set `Phase: PROPOSAL_REVIEW` and run the **Review loop** with target `proposal`. The fixer is the main session, which edits the artifacts directly (with the `openspec-update-change` skill when a fix changes more than one artifact).

## Phase 3: Models

1. Pick the apply model from the tasks and design:
   - `sonnet`: routine work the tasks fully specify.
   - `opus`: concurrency, data migrations, security-sensitive code, wide refactors, or anything the design leaves open.
   Also pick the code's **Review level** from the tasks and design.
2. Record the apply model and the code review level, each with a one-line reason, set `Phase: APPLY`, tell the user in one line, and go on.

## Phase 4: Apply (subagent)

1. Spawn an `Agent` (`subagent_type: general-purpose`, `model`: the apply model) with the **Apply prompt** from prompts.md. Record its id as `Apply agent`.
   Then print this reminder with the real change name, and do not wait for a reply. The main session is idle while apply runs, and the state file and artifacts hold what the later phases need:
   ```
   Optional, saves tokens: compact now while apply runs.
   /compact openspec-build <change>: keep the current phase, the state file path, agent ids, user decisions, open questions and the next step (wait for the apply report, then code review). Drop exploration output, file contents, proposal drafts and resolved review findings. After compacting, re-read the state file before going on.
   ```
2. Wait for its notification, then handle its report:
   - `DONE`: show the summary, set `Phase: CODE_REVIEW`, go to Phase 5.
   - `BLOCKED`: answer each question the specs, design or Decisions settle, and record those answers. Ask the user only the rest, in one `AskUserQuestion`. Then `SendMessage` all answers to the same agent and wait again.
   - `FAILED`: `SendMessage` the agent once to retry with the failure as context. If it fails again, show why and ask `retry / stop`.

## Phase 5: Code Review

Run the **Review loop** with target `code`. The fixer is the apply agent: `SendMessage` it the accepted fixes. If the agent can no longer be reached (for example after a `/clear`), spawn a new one with the same model and the **Fix prompt** from prompts.md.

## Phase 6: Finish

1. Run `openspec validate "<change>"` and the project's build/typecheck if the apply agent did not just run them after the last fix.
2. Set `Phase: DONE`. Print a summary: what changed (files, task progress), review rounds and their outcome, findings that were skipped, decisions made on the user's behalf, and anything still open. Suggest `/openspec-ship <change>` to archive, commit and open a PR. Stop there.

---

## Review level

Each target gets one level, kept for all its rounds. It sets the Codex model and effort, or the Opus reviewer's effort:

| Level | When | Codex | Opus |
|---|---|---|---|
| `standard` | default: routine work the specs or tasks fully settle | `gpt-6.2-sol` · `medium` | `medium` |
| `risky` | concurrency, security-sensitive code, data migrations, contracts across services, or a design that leaves things open | `gpt-6.2-sol` · `high` | `high` |
| `large` | only a very complex and big change: many components, or a wide refactor | `gpt-6.2-astra` · `medium` | `high` |

## Review loop

Used by Phase 2 (`proposal`) and Phase 5 (`code`). At most 3 rounds per target.

1. **Prompt:** write the round's prompt to `.openspec-build/<change>/<target>-review-<n>.prompt.md`, using the templates in prompts.md. Round 1, and any round with no reviewer to resume, uses the **Review prompt**. From round 2 it includes the previous round's findings file and decisions. A round 2+ that resumes the target's reviewer (Codex session or Claude agent) uses the shorter **Re-review prompt** with the changed paths.
2. **Run the reviewer:**
   - **Codex:** one background Bash call per review, never several behind `&` in one command:
     `<skill dir>/codex-review.sh <codex model> <effort> <prompt file> .openspec-build/<change>/<target>-review-<n>.md .openspec-build/<change>/<target>-review.session`
     Use the Codex model and effort of the target's recorded review level. Each target keeps one Codex session: round 1 starts it and saves its id in the session file, and later rounds resume it, so Codex does not read the project again. Exit 3 means the resume failed: delete the session file, rerun this round with the full Review prompt, and say so in one line. Any other non-zero exit (124 is a timeout): run this round with the Claude reviewer instead and say so in one line.
   - **Claude:** each target keeps one reviewer agent. When the state file records none for the target, spawn an `Agent` (`subagent_type: general-purpose`, `model: opus`, `effort`: the Opus effort of the target's review level) with the Review prompt and record its id as the target's reviewer. Later rounds `SendMessage` the Re-review prompt to that agent, so it does not read the project again. If it can no longer be reached (for example after a `/clear`), spawn a new one with the full Review prompt and record its id. Never reuse the agent that wrote the work. The reviewer returns findings in its report, and you write them to the findings file.
3. **Decide:** for each finding, choose fix or skip with a one-line reason. Ask the user only about findings the Autonomy rule says to ask about, all in one `AskUserQuestion`. Show the findings as one table: `# | Severity | Location | Issue | Decision and why`, and record the decisions in the Rounds table.
4. **Fix:** send the findings to fix to the fixer. When it reports `DONE`, record the round as fixed.
5. **Next:** if the round had a `blocker` or `major` finding and fewer than 3 rounds are done, run another round. Otherwise end the loop.

## Subagent reports

Every apply and fix prompt ends with the **Report format** from prompts.md: `STATUS: DONE | BLOCKED | FAILED`, a short summary of results with no raw logs, and questions when blocked. Relay to the user only what matters.
