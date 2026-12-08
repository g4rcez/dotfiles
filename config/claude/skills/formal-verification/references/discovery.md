# Discovery: find rules worth checking

Use this when the user gives no rule. The goal is at most 3 good candidates, not a list.

## The filter (both must be true)

1. The rule must hold **always**, for any input or any order of events.
2. Covering it with unit tests would need **hundreds of cases** (a format with many combinations, or many orders of events).

If a rule fails the filter, do not propose it. Say: "End-to-end tests of the main flows are enough here."

Check types first. If a static type can state the rule (for example "the balance is always an integer"), use the type. Property tests are for what types cannot say.

## Shapes to look for

| Shape | Rule to check | Tool | Search hints |
|---|---|---|---|
| Round trip | `decode(encode(x)) == x` or `encode(decode(doc)) == doc` | property test | `encode`, `decode`, `parse`, `serialize`, `stringify`, `toJSON`, `fromJSON`, `toMarkdown`, `fromMarkdown` |
| Idempotence | `f(f(x)) == f(x)` | property test | `normalize`, `canonical`, `format`, `sanitize`, `dedupe`, `slugify` |
| Invariant after any operation | a sorted list stays sorted, a total never goes negative, ids stay unique | property test | `reduce`, `reducer`, `sort`, `insert`, `merge`, `balance`, `total` |
| Old and new agree | a migration or rewrite gives the same answers | property test | `migrate`, `v1`, `v2`, `legacy`, `compat` |
| Order of events | no lost update, no stale overwrite, no double processing | Quint | `sync`, `conflict`, `retry`, `queue`, `lock`, `mutex`, `channel`, `status ===`, `state machine`, `transition` |

Search with `rg` on names and on `*.test.*` files. Code with many tests that all look alike points to a missing property.

## Pick and propose

For each candidate, write four lines:

- **Rule:** one sentence, in the language of the domain.
- **Where:** `file:line` of the code.
- **Tool:** property test or Quint, and why.
- **Why it passes the filter:** the number of cases the unit tests would need, or the orders of events.

Rank by the cost of a bug (data loss first). Propose at most 3. Ask the user which one to start with. Write nothing before the user picks.
