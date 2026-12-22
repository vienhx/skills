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

## Approach

- Red/green TDD: tests for the intended outcome come first, fail before the change, and pass after it.
- Test the contract of our code, not a wrapped third-party library: no assertions on library internals such as a cache's size enforcement, eviction or maintenance timing, and no calling library maintenance hooks to make such assertions pass.
- No dedicated tests for unexported functions or methods: cover them through the exported entry points' existing test tables.
- Never mutate environment variables in tests (`t.Setenv`, `os.Setenv`, `os.Unsetenv`, `os.Clearenv`, including through helpers or `TestMain`). Use explicit configuration or injected dependencies; if a flow can only be tested by changing the environment, omit that test rather than adding production abstractions for it.
- Do not test logs (output, levels, counts, fields) or metrics (values, names, labels): no log capture or logger hooks, no reading metric registries. Leave metric-only paths uncovered.

## Table Structure

- Every test function is table-driven, even with one case: `tests := []struct { ... }` iterated with `for _, tt := range tests { t.Run(tt.desc, ...) }`. One table and one `t.Run` call site per function: no standalone `t.Run` groups, nested subtests, or second case loop; express differing execution through per-case setup and expected-result functions.
- When a file already has a table-driven test for an exported method, add new scenarios, including new behaviour, to that table. Never create a second test function for the same method.
- Put parameter-validation rows first, matching validation-before-business-logic control flow.
- Prefer `expected` as the table field name. Keep the table shape minimal: no optional per-row hooks such as a nil-guarded `assert func(...)`.

## Parallelism

- Call `t.Parallel()` as the first statement of every top-level test function. When a test cannot run in parallel, add `//nolint:paralleltest // <reason>` naming the shared state or fixture constraint.
- Do not call `t.Parallel()` inside `t.Run(...)` subtests (the `paralleltest` linter needs `ignore-missing-subtests: true`).

## Setup and Fixtures

- For table-driven tests with mocks or case-specific setup, use a per-case factory field such as `service func(t *testing.T) *Service`. The subtest body only gets the target, executes, and asserts; no conditional setup in it.
- Keep fixtures, mocks and their expectations, test servers, builders, payloads and expected-value functions inline in each case or directly inside `t.Run`, not in named helpers or shared closures. Register cleanup where the resource is created.
- Initialize mocks and fixtures immediately before first use, not grouped at the start of a setup function, and separate independent setup sections with blank lines.
- Write case literals, nested struct literals, literals containing functions, and hard-to-scan multi-field literals in expectations one field per line with each closing brace on its own line, even for a single field; never `return &Service{cfg: Config{NewClient: func() ...}}`.

## Mocks

- Place mock types and their helpers at the top of the test file.
- Create mocks through a named constructor such as `newMockOrderService()`, never `new(mockType)` or `&mockType{}` at call sites. Constructors may initialize the mock; case-specific expectations stay in the cases. Use the default constructor when a dependency must be present but is not the subject of the case, not a separate no-op type.
- Implement kept mock methods with `args := m.Called(...)`, not `panic(...)`; remove methods the tested path doesn't use from the narrowed interface. When a method returns a result and an error, return a non-nil error before type-asserting the result.
- Follow nearby `.On(...)` formatting; with no local convention, keep the receiver and `.On(...)` on one line unless it is too long.
- Do not return mocks from case factories only to call `AssertExpectations`: use `mock.AssertExpectationsForObjects` on the dependencies stored on the service. No conditional expectation assertions inside subtests.

## Assertions

- Assign results to a local `actual` before asserting, with `actual, err := ...` and its assertions adjacent. Never call an error-returning function inside `assert.NoError`.
- `isErr` is the only error-assertion field: set in every row, including `assert.NoError` cases, and called directly without nil checks. Limit it to `assert.Error`, `assert.NoError`, or the repository's own helpers that wrap `errors.Is` / `errors.As` (for example `testutils.ErrorIs`), preferring those helpers, where they exist, over conditional `assert.EqualError`.
- Use `assert.AnError` for generic errors whose content doesn't matter.
- Never assert in `t.Cleanup` callbacks or deferred functions; cleanup only releases resources.
- Use fail-fast assertions such as `require.NotNil` when that expresses the case more clearly.

## Handler Test Pairing

Applies when the repository supports multiple response protocols and nearby handler tests pair them (`[json]` / `[thrift]`, `[json]` / `[proto]`).

- The table alternates strictly: every `[json]` case is directly followed by its matching protocol case, unless the file's pattern does otherwise.
- Each paired case asserts its serialized response body with an `expectedResult`; status codes alone are not enough.
- For generated-protocol responses, it is fine to leave the expectation empty, run the test, and copy the actual value in.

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
