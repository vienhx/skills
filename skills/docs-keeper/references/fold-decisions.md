# Fold Decisions tables into traps

For a project whose tech docs still have Decisions tables or `*-decisions.md` docs. Agents rarely read them on purpose, every change has to update them, and they repeat the change's design. What is worth keeping is the rejected alternatives that would break something if proposed again.

Present the triage and the commit plan and get approval before editing.

## 1. Triage each row

| Row is | Becomes |
| --- | --- |
| **Trap:** a tempting alternative that breaks data, money, locks, freshness, security, clients or prod config | One bullet in the same doc's Before changing: `Don't <alternative>: <what breaks>. <What the code does instead, by stable symbol>.` Merge related rows into one bullet. |
| **Spec overlap:** the rule is already a spec requirement | A short trap bullet linking the spec section, or dropped. No SHALL/MUST. |
| **Mechanism not recorded elsewhere** | A fact in Data model, Interfaces and events, Runtime and configuration or Code map of the same doc. |
| **Version pin** | A row in the Library pins table (`Library \| Pin \| Why`) in `tech/versions.md`. |
| **Obvious or historical** | Dropped. The change's archived design and git keep it. |

Then remove the Decisions section, and put the doc's sections in the order in `WRITING.md`.

## 2. Update links in the same commit

- `X.md#decisions` -> `X.md#before-changing`, and the link text with it.
- A link to `X-decisions.md`: drop it when the line already links `X.md`; otherwise point it at `X.md#before-changing`. Delete the `*-decisions.md` docs.
- Context lines with `(Decisions: ...)` -> `(Before changing)`.
- Remove the `*-decisions.md` rows from the index in `README.md`, and "decisions" from the Covers text of the main docs' rows.

## 3. Parallelise by file ownership

With many tech docs, give one subagent each group of docs. Each edits only its own files, reports the links in other files that need changing, and lists every fact it dropped. The lead fixes the cross-file links.

## 4. Verify

- Check every version-pin claim against the build files. Subagents get details like which services use a library wrong.
- For each dropped fact, grep the feature docs and specs to confirm it is covered or truly obsolete.
- Every relative link and `#anchor` resolves; spec validation passes (`openspec validate --all` with OpenSpec).
- `grep` finds no SHALL or MUST outside specs, and no `Decisions` heading or `decisions` link left in `docs/`.
- Each tech doc's sections follow the order in `WRITING.md`.
- Report sizes before and after.
