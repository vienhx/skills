# <Feature>

**Related:** [<capability>](<spec link>), [tech/<topic>](../tech/<topic>.md)

<What it does, who uses it, and its current scope. One or two sentences.>

## Entry points

| Trigger | Who / gate | Input |
| --- | --- | --- |
| <User action, route, event, command or schedule> | <Role or permission; flag or config that gates it> | <What goes in> |

## How it works

### <Flow>

1. <Step: the component that acts, by stable symbol, what it hands on, and the state it changes.>
2. <...>

**Outcome:** <What the caller or user observes; what is stored or emitted. For async work: the immediate result, the eventual result, retries, and what happens when retries are exhausted.>

## State and dependencies

- **Owns:** <State this feature writes, linking its schema in a tech doc.>
- **Uses:** <State or services owned elsewhere, linking their owner.>
- **Emits / consumes:** <Events, jobs and calls to or from other features.>

## Important constraints

- <One-line summary, linking its spec section.>

## Failures and limitations

- <Failure path or unsupported case: what the user sees and how it recovers.>

## Before changing

- <Invariant or trap the code doesn't make obvious, and what breaks if it is ignored.>

## Implementation map

| Responsibility | Location |
| --- | --- |
| Entry point | `<path>` `<symbol>` |
| Core processing | `<path>` `<symbol>` |
| State / storage | `<schema or model>`, or [tech/<topic>](../tech/<topic>.md#<section>) |
| Verification | `<test file or check command>` |
