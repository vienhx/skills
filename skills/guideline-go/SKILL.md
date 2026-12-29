---
name: guideline-go
description: "Load Go code and test conventions into context: rules only, takes no action. Use before writing, changing or reviewing Go code or Go tests, or when another skill or prompt asks for the Go guideline."
---

# Go Guideline

Reference rules for Go code and tests. Loading this skill takes no action: do not run commands or edit files because of it. Apply these rules to the Go work you are doing, and treat violations as findings when reviewing.

These are guidelines, not unconditional rules: prefer the simplest design that keeps required behaviour. Where the repository's instructions (CLAUDE.md, AGENTS.md) or the existing pattern in the same file or package differ, follow the repository; read nearby tests before choosing test conventions or commands.

---

# Code

## Type and API Design

- Prefer plain values over one-field domain types when the type adds no validation, behaviour, or meaningful type safety.
- Use consumer-owned dependency interfaces in config structs, fields, and helper parameters instead of importing or embedding a provider's interface.
- Do not keep an abstraction merely because it existed before a refactor. Reassess whether each type, method, and package dependency still earns its complexity.
- Required dependencies are checked in the configuration's `validate()` method, and the constructor returns that error. Do not silently disable functionality for nil dependencies, add alternate constructors to bypass the requirement, or add nil guards at operational call sites. Tests construct valid configuration instead of bypassing the invariant.
- Return and propagate errors instead of panicking; no panic-based `Must` wrappers, and do not discard errors to preserve an old signature. Standard `Must` helpers (`regexp.MustCompile`, `template.Must`) are fine for package-level variables built from constant input. Panic only for deliberately reviewed exceptional conditions with a documented reason.
- Put `BaseURL` first in a configuration struct, and collection fields such as `Catalogs` at the bottom, after scalar values.
- When a helper needs multiple fields from an existing parameter struct, pass the struct rather than its fields as positional arguments.

## Package Boundaries

- Keep infrastructure packages transport-focused: an AWS/SQS adapter owns AWS request construction, not feature-specific payload types, and does not import an application/domain package merely to serialize a feature payload.
- Keep domain serialization and decisions in the owning package; pass primitive transport bodies or package-neutral values to adapters where that is sufficient.
- Before adding a dependency, check whether it reverses the natural direction from application/domain code to infrastructure code.

## Data Flow, Payloads, and Privacy

- Trace a changed value through every producer, store, queue, consumer, retry, and failure path. When adding or removing normalization, check every producer of the value, not only the edited caller.
- Minimize queue and event payloads. Send opaque identifiers rather than PII when a short-lived internal store can safely hold the context. DLQ retention, logs, and debugging tools are part of a payload's exposure surface.
- Keep serialization formats explicit in tests, especially at package and transport boundaries.

## Validation and Normalization

- Identify the boundary at which each value is validated and normalized.
- Put configuration checks in an unexported `validate() error` method on the configuration struct; constructors call it instead of validating fields inline.
- Add a `sanitize()` method only when values need normalization (trimming, lowercasing). Call it before `validate()` and use the normalized configuration downstream. No empty sanitizer, and do not change values merely to validate them.
- Pass `time.Time` values through unchanged rather than calling `.UTC()` for consistency. Convert only when a wire-format, storage, or business contract requires UTC, and surface conflicting requirements before proposing removal.
- When an upstream producer enforces an invariant, persist the normalized value and rely on it downstream; do not repeat normalization without a demonstrated alternate producer, compatibility path, or trust-boundary need.
- Make invalid or legacy data handling intentional: do not accidentally turn a stale format into a retry loop or a silent data-loss path.

## Naming and Refactoring

- Initialisms keep a consistent case: all-caps, or all-lowercase only when they start an unexported name (`userID`, `parseURL`, `urlPrefix`, `HTTPClient`; not `userId`, `parseUrl`, `Http`, `Json`). Leave generated code untouched.
- Do not add import aliases to preserve old call-site names. If a package you own needs a different name, rename its package and directory.
- After a structural change, revisit names: remove terminology from the previous design in variables, test helpers, error messages, comments and docs.
- Prefer concrete current-domain names over vague ones such as `state`, `data`, or `context`, and keep a value's name consistent across producer, consumer, serialization, tests, and docs.

## Declarations and Conversions

- At package level, group all `const` and `var` declarations into a single parenthesized block, with a blank line between domains, even with one member. Inside functions, declare each one on its own.
- Exception: enum types are declared separately, each followed by its own `const` block.
- Structs passed between functions or returned are named package-level types. Anonymous structs are fine for test case tables and one-off local decoding.

## Readability

- Separate with a blank line: statements that initialize distinct dependencies or setup steps, adjacent logical blocks (independent normalization loops, normalization then persistence), and groups of related fields in long defaulting or validation sequences. Keep tightly coupled declarations and their immediate error handling together.
- When a call assigns results to existing variables or fields, write the assignment as its own statement followed by `if err != nil`; not `if z.cache, err = newCache(...); err != nil`. An error-only call may use `if err := f(); err != nil`.
- Keep distinct guard conditions separate when only one has diagnostics or other condition-specific handling.
- Wrap long method chains one call per line. Keep a function signature on one line.

---

# Tests

The test rules are in [tests.md](tests.md), next to this file. Read it before writing, changing or reviewing any Go test, and before implementing any Go code change, since tests come first (red/green TDD). Skip it only when no Go code or test is being written or reviewed, such as when drafting a proposal.

---

# Done Criteria

## Change-Surface Consistency

For structural, API, payload, or data-contract changes, the whole PR is consistent, not just the edited files:

1. producer and consumer code;
2. public and internal interfaces;
3. serializers, deserializers, persistence, queues, and retry paths;
4. mocks, unit tests, integration tests, and test helper names;
5. logs, errors, comments, and package documentation;
6. README, runbook, and manual invocation examples;
7. imports, dead types, obsolete methods, and dependency direction.

No old type names, payload fields, or terminology from a previous design remain. When an affected integration-test path exists, it asserts the externally observable contract (serialized payloads, persistence or queue side effects, not metrics or logs); unit tests do not replace it.

## Coverage

- Cover every changed branch controllable through a request input, configuration, or interface/mock; an uncovered interface-backed error path needs a concrete reason.
- Judge a changed exported target by its own test function's coverage (`-run '^TestName$' -coverprofile=...`, line by line), including the unexported helpers it calls, not package percentages.
- Acceptable gaps, to note rather than force: environment-dependent bootstrap, paths unrelated to the change or hard to reach safely, and mostly external-library or external-service behaviour.

## Verification

- Focused tests pass for each changed package; the affected integration path runs when practical, particularly for payload, storage, queue, or cross-package changes.
- Use the repository's documented test, lint and generation commands and build tags (CI workflow, `Makefile`, scripts); otherwise `go test ./...` plus the configured lint and generation.
- `git diff --check` is clean. State any verification not run, with the reason.
