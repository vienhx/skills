# <Project> Docs

<One sentence: what the product is.>

Agents follow [RULES.md](RULES.md); it says where each kind of fact lives. Features and their docs are listed in [overview.md](overview.md#features).

## Index

Every doc and spec except feature docs, which the Features table in the overview lists. The Code column names the directories each entry owns, as deep as needed to tell entries apart (`src/billing/`, `services/payments/`), so an agent editing a directory finds its docs. When entries share a directory, name the file or stable symbol that separates them; exact files and symbols live in the implementation and code maps.

| Doc | Covers | Code |
| --- | --- | --- |
| [RULES.md](RULES.md) | Rules for reading the docs | |
| [WRITING.md](WRITING.md) | Rules for writing and updating the docs | |
| [overview.md](overview.md) | Product, goals, glossary, feature list, open questions | |
| [waitlist.md](waitlist.md) | Work not started, in order; one file per item in `waitlist/` | |
| **Specs** (behaviour) | | |
| [<capability>](../openspec/specs/<capability>/spec.md) | <A few words> | `<dir>/` |
| **Tech** (how it is built and why) | | |
| [tech/architecture.md](tech/architecture.md) | Stack, layout, code map, cross-cutting decisions | |
| **Ideas** (not built yet) | | |
| [ideas/<area>.md](ideas/<area>.md) | <A few words> | |
