---
name: openspec-build
description: Run a full OpenSpec feature build end to end - explore, propose, review the proposal, apply, review the code - with a gate for the user at each step and the cheapest reliable model per step. Reviews run on Codex, or an Opus subagent when Codex is missing. Resumable across /clear from a state file. Use when the user types /openspec-build or asks to build a feature through the whole OpenSpec flow in one go. Never commits or pushes.
argument-hint: "[idea text | change-name]"
---

# OpenSpec Build

Drive one change from idea to reviewed code:

```
Explore ─gate─▶ [checkpoint A] ─▶ Propose ⇄ review loop ─gate─▶ [checkpoint B] ─▶ Apply ⇄ review loop ─▶ Finish
 (main)                           (main)                                          (subagent)
```

Explore and propose run in the main session, because explore has already loaded the context propose needs. Apply runs in a subagent so its edits and build output stay out of the main session. Reviews run on Codex, which costs no Claude tokens, or on a fresh Opus subagent.

Each gate in this skill is the user's approval for the phase after it. Do not ask again for a plan inside a phase. Never commit, push, or archive. The user does that after Finish.

The state file `.openspec-build/<change>.md` at the repo root is the source of truth for resume. Review prompts and findings live next to it in `.openspec-build/<change>/`. Prompt templates are in [prompts.md](prompts.md), and the Codex runner is [codex-review.sh](codex-review.sh), both next to this file.

**Guidelines:** language conventions live in skills named `guideline-<lang>` (for example `guideline-go`), installed at `~/.claude/skills/guideline-<lang>/SKILL.md`. They only load rules into context. The change's guidelines are the installed `guideline-<lang>` skills for the languages it touches, recorded in the state file. Whoever writes or reviews the change works with them loaded: the main session for propose and proposal fixes (invoke them again after a `/clear`), the apply agent through its prompt, and the reviewer by reading the files.

---

## Phase 0: Preflight & Resume

1. **Log folder:** run from the repo root (`git rev-parse --show-toplevel`). If `git check-ignore -q .openspec-build` fails, append `.openspec-build` to `$(git rev-parse --git-path info/exclude)`.
2. **OpenSpec root:** run `openspec list --json`. If `root` is `null`, stop and tell the user this project has no OpenSpec root. Never run `openspec init` yourself.
3. **Reviewer:** if `command -v codex` succeeds, the reviewer is `codex`, otherwise it is `claude` (an Opus subagent). Tell the user which one in one line.
4. **Resume:** if `$ARGUMENTS` names a change with a state file, or exactly one state file exists and no argument was given, show its `Phase` and ask `Resume? (yes / restart)`. `yes` jumps to the recorded phase. `restart` deletes the state file and the change's `.openspec-build/<change>/` folder (not the OpenSpec change itself) and starts at Phase 1. If `$ARGUMENTS` names an existing OpenSpec change with no state file, ask whether to start at the proposal review (Phase 2, step 3) or at apply (Phase 4), then create the state file with an empty Decisions section and the change's guidelines.

## State file

Create it as soon as the change name is known (end of Phase 1). Update it after every step, before telling the user, so a `/clear` at any point loses nothing.

```markdown
# openspec-build: <change>
Phase: EXPLORE | PROPOSE | PROPOSAL_REVIEW | APPLY | CODE_REVIEW | DONE
Reviewer: codex | claude
Codex model: gpt-6.2-sol
Apply model: sonnet | opus
Apply agent: <agent id, or none>
Guidelines: <guideline-go, ... | none>

## Decisions
<scope, out of scope, each decision from explore with its reason>

## Rounds
| Target | Round | Reviewer | Findings file | Decisions | Status |
```

---

## Phase 1: Explore (main session)

1. Invoke the `openspec-explore` skill with the idea from `$ARGUMENTS` and follow it. The user answers questions here directly.
2. When the user says the scope is clear, or nothing is left to ask, summarize: scope, out of scope, and each decision with its reason. Propose a kebab-case change name.
3. **Gate:** ask `Scope confirmed? (yes / adjust)` with the change name. On `yes`, write the state file with `Phase: PROPOSE`, the decisions, and the change's guidelines (list them in the summary).
4. **Checkpoint A:** if explore read many files or ran long, suggest `/clear` then `/openspec-build <change>`, since propose can start from the decisions. Otherwise ask `continue / clear`, defaulting to continue.

## Phase 2: Propose (main session)

1. Invoke each skill in `Guidelines`, then the `openspec-propose` skill for the confirmed change name, giving it the decisions from the state file as the description. On a resume after `/clear`, read the state file first.
2. Run `openspec validate "<change>"` and fix any errors it reports.
3. Set `Phase: PROPOSAL_REVIEW` and run the **Review loop** with target `proposal`. The fixer is the main session, which edits the artifacts directly (with the `openspec-update-change` skill when a fix changes more than one artifact).

## Phase 3: Proposal Gate

1. Recommend an apply model from the tasks and design:
   - `sonnet`: routine work the tasks fully specify.
   - `opus`: concurrency, data migrations, security-sensitive code, wide refactors, or anything the design leaves open.
   When the reviewer is Codex, also recommend `gpt-6.2-sol` (default) or `gpt-6.2-astra` (complex or risky changes) for the code review.
2. **Gate:** one `AskUserQuestion` with three questions: approve the proposal (`approve / revise / stop`), apply model, and Codex model (omit when the reviewer is Claude). On `revise`, take the user's changes, update the artifacts, and re-run the Review loop. On `approve`, record both models and set `Phase: APPLY`.
3. **Checkpoint B:** recommend `/clear` then `/openspec-build <change>`. The artifacts and the state file are all apply needs. Ask `clear / continue`.

## Phase 4: Apply (subagent)

1. Spawn an `Agent` (`subagent_type: general-purpose`, `model`: the apply model, `run_in_background: true`) with the **Apply prompt** from prompts.md. Record its id as `Apply agent`.
2. Wait for its notification, then handle its report:
   - `DONE`: show the summary, set `Phase: CODE_REVIEW`, go to Phase 5.
   - `BLOCKED`: ask the user its questions in one `AskUserQuestion`, then `SendMessage` the answers to the same agent and wait again.
   - `FAILED`: show why and ask `retry / stop`.

## Phase 5: Code Review

Run the **Review loop** with target `code`. The fixer is the apply agent: `SendMessage` it the fixes the user accepted. If the agent can no longer be reached (for example after a `/clear`), spawn a new one with the same model and the **Fix prompt** from prompts.md.

## Phase 6: Finish

1. Run `openspec validate "<change>"` and the project's build/typecheck if the apply agent did not just run them after the last fix.
2. Set `Phase: DONE`. Print a summary: what changed (files, task progress), review rounds and their outcome, findings that were skipped, and anything still open. Suggest `/openspec-ship <change>` to archive, commit and open a PR. Stop there.

---

## Review loop

Used by Phase 2 (`proposal`) and Phase 5 (`code`). At most 3 rounds per target.

1. **Prompt:** fill the **Review prompt** from prompts.md for the target and round, and write it to `.openspec-build/<change>/<target>-review-<n>.prompt.md`. From round 2, include the previous round's findings file and the user's decisions, so the reviewer checks the fixes and does not repeat findings that were skipped.
2. **Run the reviewer:**
   - **Codex:** one background Bash call per review, never several behind `&` in one command:
     `<skill dir>/codex-review.sh <codex model> <prompt file> .openspec-build/<change>/<target>-review-<n>.md`
     Use `gpt-6.2-sol` for the proposal review, and the recorded Codex model for the code review. If it exits non-zero (124 is a timeout), ask `retry / use Claude for this round / stop`.
   - **Claude:** a new `Agent` each round (`subagent_type: general-purpose`, `model: opus`) with the same prompt. Never reuse the agent that wrote the work. It returns findings in its report, and you write them to the findings file.
3. **Decide:** show the findings as one table: `# | Severity | Location | Issue | Recommendation (fix / skip) and why`. Ask in one `AskUserQuestion`: `accept recommendations / let me choose / stop`. Record decisions in the Rounds table.
4. **Fix:** send the accepted findings to the fixer. When it reports `DONE`, record the round as fixed.
5. **Next:** if the round had no `blocker` or `major` findings, or 3 rounds are done, end the loop. Otherwise ask `another round / stop reviewing`, defaulting to another round.

## Subagent reports

Every apply and fix prompt ends with the **Report format** from prompts.md: `STATUS: DONE | BLOCKED | FAILED`, a summary of 10 lines or fewer, and questions when blocked. If a report ignores the format or dumps raw logs, ask the agent once for the short form. Relay to the user only what matters for their next decision.
