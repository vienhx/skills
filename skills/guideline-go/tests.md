# Go Test Rules

Part of the guideline-go skill; its opening rules on precedence and simplicity apply here too.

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
