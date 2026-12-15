# Prompt templates

Fill the `<placeholders>` before sending. Every subagent prompt ends with the Report format.

---

## Apply prompt

```
Implement the OpenSpec change "<change>" in <repo root>.

Follow the openspec-apply-change skill (invoke it with the change name) until every task is done.
Before coding, invoke these guideline skills; their rules apply to every change you make: <Guidelines from the state file, or omit this line when none>
The user has approved this change's proposal, so implement directly: do not stop to propose a plan.
Decisions from exploration, for context:
<Decisions section from the state file>

Rules:
- Follow the repo's CLAUDE.md and existing code style. Touch only what the tasks need.
- Do not commit, push, or archive.
- If a task is ambiguous in a way that changes the code you write, stop and report BLOCKED with the question and your proposed default. Do not guess.
- When all tasks are done, run the project's build, typecheck, and tests. Fix failures you caused.

<Report format>
In the summary, include: tasks completed (N/M), files changed, and build/typecheck/test results (pass/fail counts, not raw logs).
```

## Fix prompt

Used for code-review fixes when the original apply agent can no longer be reached.

```
You are fixing review findings on the OpenSpec change "<change>" in <repo root>. The implementation is already in the working tree (see `git status` and `git diff HEAD`). The change artifacts are in <change dir>.

Before fixing, invoke these guideline skills; their rules apply to every fix: <Guidelines from the state file, or omit this line when none>

Fix exactly these findings, nothing else:
<accepted findings: #, location, issue, the fix the user chose>

Rules:
- Follow the repo's CLAUDE.md and existing code style.
- Do not commit, push, or archive.
- After fixing, run the project's build, typecheck, and tests. Fix failures you caused.

<Report format>
In the summary, include: each finding # with fixed / not fixed (and why), and build/typecheck/test results.
```

When `SendMessage`-ing the original apply agent instead, send only the "Fix exactly these findings" list and the last two rules.

---

## Review prompt

The same prompt goes to Codex and to the Claude reviewer.

```
You are reviewing <target description> for the OpenSpec change "<change>" in <repo root>. Read-only: do not edit any file.

Rules the work must follow: read ~/.claude/CLAUDE.md (global) and every CLAUDE.md and AGENTS.md in the repo, if present<, plus these guideline files: ~/.claude/skills/<guideline>/SKILL.md for each of Guidelines; omit when none>. Treat violations of them as findings.

What to read:
<target = proposal>  The change artifacts in <change dir> (proposal, design, specs, tasks), and the code they touch.
<target = code>      The working-tree diff (`git status`, `git diff HEAD`, plus new untracked files) against the change artifacts in <change dir>.

<round 2+ only>
Previous round's findings: <previous findings file>
User decisions on them: <decisions>
Check that accepted findings were fixed correctly. Do not raise skipped findings again.
</round 2+>

Look for:
<target = proposal>  Gaps or contradictions between artifacts, requirements without scenarios, tasks that do not cover the specs, wrong assumptions about the existing code, risky design choices, missing edge cases, missing tests in the task list.
<target = code>      Bugs, behavior that does not match the specs, missing edge cases and error handling, tasks marked done but not implemented, missing or weak tests, security issues.

Report only real problems, most severe first. No praise, no style nits unless the repo rules require them.
For each finding, one block:

### <n>. <short title>
- Severity: blocker | major | minor
- Location: <file:line or artifact section>
- Issue: <what is wrong and the concrete failure it causes>
- Fix: <suggested fix>

If there are no findings, reply exactly: NO FINDINGS
```

For the Claude reviewer, add before the review: "Return the findings as your final report; the orchestrator writes them to a file."

---

## Report format

```
End your work with this report and nothing else:

STATUS: DONE | BLOCKED | FAILED
SUMMARY: <10 lines or fewer>
QUESTIONS: <only when BLOCKED: numbered questions, each with your proposed default>
```
