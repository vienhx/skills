# Waitlist

Work not started yet, in the order it will be done. Each item has a file in `waitlist/`, named by its ID.

## How it works

- **Adding:** only when the user asks: a row in the table and a file `waitlist/<id>.md`.
- **Ordering:** the table order is the build order, set by the user.
- **Starting:** the item's ID names its change (OpenSpec change, branch or plan). The **Context** line in its file lists the docs to start from; follow relevant links as needed.
- **Finishing:** when the item's change is done, remove its row and its file; the home docs keep the record.

**Types:** `feature` (new capability), `change` (changes how something works), `bug`, `tech` (tooling, performance, architecture).
**Status:** `planned` (scope listed), `specced` (scope agreed, ready to start), `in progress`.

## Order

| # | ID | Type | Goal | Depends on | Status |
| --- | --- | --- | --- | --- | --- |
<!-- | 1 | [`<item-id>`](waitlist/<item-id>.md) | feature | <short goal> | — | planned | -->
