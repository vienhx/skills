# Prompt templates

Fill the `<placeholders>` before sending. Every apply and fix prompt ends with the Report format; review prompts carry their own output format.

---

## Apply prompt

```
Implement the OpenSpec change "<change>" in <repo root>.

Follow the openspec-apply-change skill (invoke it with the change name) until every task is done.
Before coding, invoke these guideline skills; their rules apply to every change you make: <Guidelines from the state file, or omit this line when none>
This change's proposal is approved, so implement directly: do not stop to propose a plan.
Decisions from exploration, for context:
<Decisions section from the state file>

Rules:
- Do not commit, push, or archive.
- If a task is ambiguous in a way that changes the code you write, stop and report BLOCKED with the question and your proposed default. Do not guess.
- When all tasks are done, run the project's build, typecheck, and tests. Fix failures you caused.

<Reading rules>

<Report format>
In the summary, include: tasks completed (N/M), files changed, and build/typecheck/test results (pass/fail counts, not raw logs).
```

## Fix prompt

Used for code-review fixes when the original apply agent can no longer be reached.

```
You are fixing review findings on the OpenSpec change "<change>" in <repo root>. The implementation is already in the working tree (see `git status` and `git diff HEAD`). The change artifacts are in <change dir>.

Before fixing, invoke these guideline skills; their rules apply to every fix: <Guidelines from the state file, or omit this line when none>

Fix exactly these findings, nothing else:
<findings to fix: #, location, issue, the chosen fix>

Rules:
- Do not commit, push, or archive.
- After fixing, run the project's build, typecheck, and tests. Fix failures you caused.

<Reading rules>

<Report format>
In the summary, include: each finding # with fixed / not fixed (and why), and build/typecheck/test results.
```

When `SendMessage`-ing the original apply agent instead, send only the "Fix exactly these findings" list and the rules.

---

## Review prompt

The same prompt goes to Codex and to the Claude reviewer. Expand <Review reading rules> with the block below.

```
You are reviewing <target description> for the OpenSpec change "<change>" in <repo root>. Read-only: do not edit any file.

What to read:
<target = proposal>  The change artifacts in <change dir> (proposal, design, specs, tasks), and the code they touch.
<target = code>      The working-tree changes against the change artifacts in <change dir>.

<Review reading rules>

<round 2+ only>
Previous round's findings: <previous findings file>
Decisions on them: <decisions>
Check that accepted findings were fixed correctly. Do not raise skipped findings again.
</round 2+>

Look for:
<target = proposal>  Gaps or contradictions between artifacts, requirements without scenarios, tasks that do not cover the specs, wrong assumptions about the existing code, risky design choices, missing edge cases, missing tests in the task list.
<target = code>      Bugs, behavior that does not match the specs, missing edge cases and error handling, tasks marked done but not implemented, missing or weak tests, security issues.

Report only real problems, most severe first. No praise, no style or convention findings.
For each finding, one block:

### <n>. <short title>
- Severity: blocker | major | minor
- Location: <file:line or artifact section>
- Issue: <what is wrong and the concrete failure it causes>
- Fix: <suggested fix>

If there are no findings, reply exactly: NO FINDINGS
```

For the Claude reviewer, add before the review: "Return the findings as your final report; the orchestrator writes them to a file."

## Re-review prompt

For rounds 2 and 3, sent to the target's resumed reviewer (Codex session or Claude agent), which already holds the earlier rounds' context. Expand <Review reading rules> with the block below. For the Claude reviewer, add the same final-report line as for the Review prompt.

```
The findings from your last review were handled as follows:
Previous round's findings: <previous findings file>
<decisions: finding #, fix | skip, one-line reason>

Files changed by the fixes: <files or artifacts from the fixer's report>

Start with the previous findings, decisions, and changed paths. For code, inspect `git diff HEAD -- <files>` and treat it as cumulative, including changes that may predate the fixes. Check the status and changed paths for new, untracked, deleted, and renamed files. Include affected callers and contracts as needed to verify the fixes and catch regressions. Do not raise skipped findings again. Read-only: do not edit any file.

<Review reading rules>

Report new or remaining problems in the same format as before, numbered from 1. If there are none, reply exactly: NO FINDINGS
```

---

## Review reading rules

```
- Read AGENTS.md and CLAUDE.md from the repository root, applicable ancestor directories, and relevant descendant directories for project context, and follow their mandatory references; do not report convention issues. Resolve symlinks and read each applicable file once unless it changes. Discover instructions along reviewed paths as scope expands.
- For code, inventory changes with git status --short, git diff HEAD --stat, and git diff HEAD --name-only. Read scoped hunks, using staged and unstaged diffs separately when needed to see changes that the combined diff hides. Inspect new untracked files separately and include both paths of renames and the previous contents of deletions where relevant.
- Inventory proposal artifacts and scan their headings before selecting body sections. Cover every requirement, scenario, and task, and read enough associated proposal and design text to check their consistency.
- Use available LSP tools to find symbols, definitions, and references, or use rg -n and rg -l when LSP is unavailable. Reuse unchanged source already in context. Read bounded source ranges and expand to relevant invariants and callers when needed to verify behavior. If output is truncated, use smaller batches and retrieve omitted ranges directly.
- When delegating, assign distinct paths or questions with only the context and applicable rules needed. Keep the coordinator responsible for cross-component contracts and verifying findings; request concise findings with evidence rather than another full review.
```

---

## Reading rules

Every tool turn resends the whole context, so fewer turns and smaller reads cost fewer tokens.

```
Reading and editing:
- Batch: read several files or ranges in one tool call, and make all edits to one file in one call.
- Do not re-read a file you have already read or edited, unless it changed outside your own edits.
- Navigate before reading: if an LSP tool is available for the language (load it with ToolSearch if it is deferred), use documentSymbol for a file's outline, findReferences or incomingCalls for usages, and goToDefinition or hover for signatures. Without one, use `grep -n`. Then read only the ranges you need; never read a whole file over about 300 lines.
```

---

## Report format

```
End your work with this report and nothing else:

STATUS: DONE | BLOCKED | FAILED
SUMMARY: <what the orchestrator needs to relay: results and counts, no raw logs>
QUESTIONS: <only when BLOCKED: numbered questions, each with your proposed default>
```
