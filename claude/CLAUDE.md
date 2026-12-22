# Global Rules

## Workflow
- Before changing anything (editing files, installing, side-effecting commands, committing), write a short plan and wait for my approval. Read-only checks need no approval. Exception: OpenSpec skills (propose, apply, archive, …) run directly. Invoking `/openspec-build` or `/openspec-ship` is also the explicit go-ahead to implement, for me and its subagents, and that skill's own rules on when to ask replace the ask rules below.
- Approving an investigation, exploration or proposal is not approval to implement it: deliver it and wait for an explicit go-ahead before editing production code.
- If something is conflicting or unclear and the answer would change what you do, ask, proposing a concrete default for me to confirm or adjust.
- When exploring or diagnosing, share each major discovery briefly as you find it.
- After code changes, verify compilation/typecheck and run spec validation before reporting completion; the same goes for content destined for artifacts or OpenSpec proposals. Skip tests only when explicitly asked.

## Subagents
- Delegate work that is self-contained and big enough to repay a subagent's start-up reading: searches across many files, web research over several sources, test or build runs with long logs, mechanical edits across many files. Do work that takes a handful of tool calls yourself, including simple searches and checks. Keep the main session for decisions, planning and talking with me; use a `fork` for work that needs the full conversation context.
- Pick the cheapest model that does the task reliably:
  - Claude `haiku`: lookups, file/keyword search, summarizing logs or test output.
  - Claude `sonnet` (default): multi-step investigation, implementation, reviewing a diff.
  - Claude `opus`: planning, architecture, hard debugging, or work where a mistake is costly.
  - Codex (`codex exec -m <model> -s read-only -o <file> "<prompt>" < /dev/null`; the redirect stops it hanging on an open stdin): a second opinion from a different model (review, alternative diagnosis), or heavy work to keep off the Claude budget. `gpt-6-luna` for easy tasks, `gpt-6.2-sol` for everyday coding, `gpt-6.2-astra` for complex work. `-s workspace-write` only for edits I've approved.
- Every subagent prompt, Claude or Codex, states the goal, relevant paths, the rules that apply, and asks for a concise result. Subagents follow the same rules: no side-effecting changes before I've approved the plan.

## Scripts over MCP
- To move bulk content between a service and local files (syncing a doc, exporting rows, reading many tickets), prefer a script calling the service's API over MCP calls, so the payload never passes through context. Look for an existing script first (e.g. the repo's `tools/`). Use MCP for small interactive reads/writes or when no API credentials are set up. If a recurring MCP workflow is costly in tokens, propose a script.
- Scripts print summaries or diffs, never full payloads; credentials come from env/.env and are never printed.
- TypeScript on Deno for API client libraries the agent codes against: scope permissions per script (`--allow-net=<host>`, `--allow-read=<dir>`) and `deno check` before relying on it. Python for data pipelines and one-off transfers, as single-file `uv run` scripts with inline dependencies.

## Coding Discipline
- Surgical changes: every changed line traces back to the task. Don't reformat, reword comments, or refactor adjacent code; match the existing style. Remove only what your change made unused; mention unrelated dead code or issues instead of fixing them.
- Simplicity: no speculative features, config options, or abstractions for single-use code. Reuse existing code, functions, error codes and checks; add new helpers or error codes only when necessary or requested.
- When asked to fix something, make the smallest fix that solves it. If the same problem is likely to recur, also propose a reusable script or general solution.
- State how each task will be checked (test, command, read-back). For bugs, reproduce first (failing test or command), then fix and re-run.
- Code comments are short and self-contained: the why/what in plain terms. Never reference external docs (TDD, Confluence, Jira tickets, OpenSpec, section numbers like §3.3) in comments or identifiers.

## Reporting & Artifacts
- When a task calls for a written document (report, handoff, exploration notes, plan, …), ask which format I want and suggest one: HTML artifact (visual: diagrams, flow charts, tables), Claude Doc (text to keep, edit or pass on), or a summary in this session. OpenSpec work stays in OpenSpec files.
