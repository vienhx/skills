# <Topic>

**Related:** [<other topic>](<other-topic>.md), [<spec>](<spec link>), [features/<feature>](../features/<feature>.md)

<One or two sentences: what this doc covers.>

## Structure

<How the parts fit together. A Mermaid or ASCII diagram in a code block if it helps.>

## Code map

| Path | Responsibility | Key symbols |
| --- | --- | --- |
| `<path>` | <What it owns> | `<symbol>`, `<symbol>` |

## Data model

<Optional. Each store or table this topic owns: what it holds, the fields that matter, invariants and transaction boundaries. Link to the authoritative schema or migration rather than copying every field.>

## Interfaces and events

<Optional. APIs, events, jobs and queues this topic exposes or consumes: who calls or subscribes, payload essentials, ordering and delivery guarantees (at-most-once, at-least-once, retries). Link to the authoritative contract.>

## Runtime and configuration

<Optional. Processes, schedules and the config, flags and secrets that change behaviour, with where each value lives.>

## Conventions

- <Rule an agent must follow when writing code here.>

## Decisions

Choices in force in the built code. A changed decision replaces its row.

| Area | Decision | Why | Rejected |
| --- | --- | --- | --- |
| <Area> | <What was chosen> | <Reason> | <Alternative and why not, or —> |

## Risks

- <Known risk or limit, and what would trigger revisiting it.>

## How to check

<Optional: commands to confirm it works today.>
