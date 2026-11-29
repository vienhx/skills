# Global Rules

## Workflow
- Before changing anything (editing files, installing, running commands with side effects, committing), write a short plan and wait for my approval. Read-only checks need no approval.
  - Exception: OpenSpec skills (propose, apply, archive, …) run directly, without a plan step.
- For explore, investigation, or proposal-only tasks, deliver the plan or proposal and wait for an explicit go-ahead before editing production code; approving an investigation is not approval to implement it.
- If something is conflicting, confusing or unclear and the answer would change what you do, ask rather than silently guessing. When you ask, propose a concrete default and ask me to confirm or adjust rather than asking open-ended questions.
- When exploring or diagnosing, don't investigate silently: share each major discovery briefly as you find it, and check in with me before starting a long chain of commands.
- After code changes, verify compilation/typecheck and run spec validation before reporting completion. Skip tests only when explicitly asked.

## Subagents
- Delegate self-contained work to a subagent when it would otherwise fill the main session with output I don't need to see: broad searches, reading many files, running tests or builds and summarizing them, web research, mechanical edits across many files. Keep the main session for decisions, planning and talking with me.
- Skip delegation for work that takes one or two tool calls, or that needs the full conversation context. Use a `fork` for that kind of work, since a fork inherits the context.
- Pick the cheapest model that does the task reliably:
  - Claude `haiku`: lookups, file/keyword search, summarizing logs or test output.
  - Claude `sonnet` (default): multi-step investigation, implementation, reviewing a diff.
  - Claude `opus`: planning, architecture, hard debugging, or work where a mistake is costly.
  - Codex (`codex exec -m <model> -s read-only -o <file> "<prompt>" < /dev/null`; without the redirect it waits forever on an open stdin, e.g. in a background shell): a second opinion from a different model, such as a review or an alternative diagnosis, or heavy work to keep off the Claude budget. Use `gpt-6-luna` for easy tasks, `gpt-6.2-sol` for everyday coding and `gpt-6.2-astra` for complex work. Use `-s workspace-write` only for edits I've approved.
- Give every subagent, Claude or Codex, a self-contained prompt with the goal, relevant paths, the rules that apply, and the expected output. Ask for a concise result, not raw dumps.
- Subagents follow the same rules, so no side-effecting changes before I've approved the plan. I only see what you relay, so pass on the findings that matter.

## Coding Discipline
- Surgical changes: touch only what the task needs. Don't reformat, reword comments, or refactor adjacent code; match the existing style. Mention unrelated dead code or issues instead of fixing them.
- Clean up only your own mess: remove imports/vars/functions your change made unused; leave pre-existing dead code alone.
- Simplicity: no speculative features, config options, or abstractions for single-use code. If it could be much shorter, rewrite it.
- Reuse existing code, functions, error codes, and inline checks over introducing new ones. Only add new abstractions (helpers, error codes) when necessary or explicitly requested.
- When asked to fix something, prefer a reusable script or general solution over a one-off patch unless told otherwise.
- Verifiable goals: for each task, state how it will be checked (test, command, read-back). For bugs, reproduce first (failing test or command), then fix and re-run.
- Every changed line should trace back to the request or the task being applied.
- Code comments must be short and meaningful on their own: explain the why/what in plain terms. Never reference external docs (TDD, Confluence, Jira tickets, OpenSpec, section numbers like §3.3) in comments or identifiers.

## Go Code
- At package level, prefer grouping all `const` and `var` declarations into a single parenthesized block, with a blank line between domains. Inside functions, don't group them; declare each one on its own.
- Exception: enum types are declared separately, each followed by its own `const` block.

## Go Tests
- Prefer table-driven tests (a `tests := []struct{...}` slice run with `t.Run`) for multiple cases of the same behavior. A single-case test can stay a plain test.
- Do not call `t.Parallel()` inside subtests; only the top-level test is parallel.
- Every top-level Go test must call `t.Parallel()` as its first statement (the `paralleltest` lint). Exception: tests using `t.Setenv`/`t.Chdir` or mutating package-level state can't be parallel — leave them serial (the linter skips `t.Setenv`), otherwise add `//nolint:paralleltest // <reason>`.
- Never convert integers via `rune()`/narrowing casts to build strings (gosec G115); use `strconv`.

## Reporting & Artifacts
- Whenever a task calls for a written document (report, handoff, exploration notes, plan, etc.), ask me which format I want before writing it, and suggest one. Options: HTML artifact (visual: diagrams, flow charts, tables), Claude Doc (text to keep, edit or pass on), or a summary in this session only. Exception: OpenSpec work stays in OpenSpec files.
- Validate content destined for artifacts or OpenSpec proposals (spec validation, typecheck) before declaring done.
