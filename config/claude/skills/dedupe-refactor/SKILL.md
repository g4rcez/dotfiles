---
name: dedupe-refactor
description: Behavior-preserving refactor that removes duplicated code and makes a codebase cheaper for agents to read. Finds duplicate functions and repeated logic with fast subagents, reuses utilities from existing dependencies before writing new ones, extracts the rest to a shared path, and rewrites callers. Use this whenever the user asks to dedupe, DRY up, consolidate, extract shared helpers, find copy-pasted code, reduce repetition, clean up a messy module, or make a codebase easier or cheaper for agents to read or navigate, even if they do not say "refactor". Works in any language and in plan mode (analysis and plan first, edits after approval).
---

# Dedupe Refactor

Remove duplication without changing behavior. The existing tests and type checker are the only proof of "same behavior", so every edit must pass them.

## Hard rules

- **Behavior stays the same.** Same outputs, errors, side effects, order of effects, and public API.
- **Gate:** after each extraction, the project's own type checker and the existing tests that cover the touched files must pass. Compare with the baseline from Phase 1, so old failures do not count against you.
- **No new tests, no new dependencies, no commits.** If a duplicate group has no test coverage, skip it and report it. Adding a package or test tool needs the user's decision.
- **One group per phase.** Extract, update callers, run the gate, then move on. A small failing diff is easy to fix; a large one is not.
- **Undo by hand.** If the gate fails and you cannot fix it fast, put the original code back by editing. Do not use `git checkout`, `git reset --hard`, or `git stash`: other processes may edit the same tree.
- **Do not widen scope.** Unrelated findings go in the report, not in the diff.
- **Do not remove validation or error handling** as "cleanup".

## Plan mode

If plan mode is on, or the user asks for a plan, run Phases 1–4 as analysis only. Write the plan (format below) and stop for approval. Edit only after approval. Outside plan mode, show the plan in short form and continue with edits unless a group needs a decision from the user.

## Phase 1: Map the project

Collect only what later phases need. Prefer one batch of parallel reads.

1. **Manifest and lockfile:** language, framework, and direct dependencies (`package.json`, `pyproject.toml`, `go.mod`, `Cargo.toml`, `pom.xml`, and so on). Direct dependencies are the reuse candidates in Phase 3.
2. **Check commands:** find the type check, lint, and test commands in scripts, Makefile, or CI config. Pick the narrowest command that covers a path (a single test file or package). If only a full suite exists, ask the user once before running it.
3. **Existing shared code:** locate `utils`, `lib`, `shared`, `common`, `helpers`, or the equivalent. New code goes next to these, following the repository's layout and naming.
4. **Baseline:** run the check commands once, before any edit. Record what already fails.
5. **Layout:** note the source roots and the test layout, so subagents skip `node_modules`, `dist`, `vendor`, generated files, and lockfiles. Never edit generated files; change the generator.

## Phase 2: Find duplicates with small subagents

Split the source roots into slices (by directory or package). Launch one fast, small-model subagent per slice (`Explore` with `model: "sonnet"`, or the smallest model available). Each one only reads and reports; it never edits.

Give each subagent this brief:

- Its slice, and the paths to skip.
- Find: (a) functions or blocks with the same body, or the same body with different names or constants; (b) the same sequence of steps repeated inside different functions (parse, guard, map, retry, format, build request, and so on).
- Ignore: generated code, tests that repeat setup on purpose, and trivial one-liners.
- Return a list, one entry per group: `locations (file:line)`, `signature or purpose`, `lines`, `what differs between copies`, `callers count if cheap`.

Then, in the main context, merge the lists and do a cross-slice pass: the same group often appears in two slices, and no single subagent sees it. Search by distinctive identifiers or literals (`grep`) to confirm copies. If the project already has a duplicate detector configured (for example `jscpd` in scripts), run it; do not install one.

Rank groups by (copies × lines). Drop a group when the copies are the same by accident and change for different reasons (two validators that look alike but belong to different domains). Merging those couples code that should stay apart.

## Phase 3: Extract each duplicated function

For each group, in rank order:

1. **Coverage:** find a test that runs at least one copy (search tests for the function or its callers). No coverage means skip and report.
2. **Reuse first.** Look in this order and stop at the first fit:
   1. The language standard library or platform.
   2. A direct dependency (read its exports or docs; check the installed version, not memory).
   3. An existing helper in the project's shared code.
   4. New code.

   Reuse only when the semantics are the same, including edge cases (empty input, `null`, ordering, errors). A library function that looks equal but differs on one edge case is a behavior change. If unsure, do not reuse.
3. **Choose the path** for new code: the nearest common parent of all callers, or the project's shared-code directory if the callers are far apart. Use the repository's naming, export style, and file layout. Do not create a new top-level directory or a barrel file for one helper.
4. **Extract** the most general version and keep the parameters minimal. Make the copies' differences into parameters only when there are few of them. If it needs more than about three flags or callbacks, the copies are not the same thing: stop and report.
5. **Replace** every copy with an import of the new path. Keep exported names, signatures, and sync/async nature of the callers unchanged.
6. **Gate.** Run the narrowest type check and tests that cover the touched files. Fix or undo before the next group.

### Behavior traps to check before you merge copies

- Sync vs async, throw vs return an error value, and error types and messages.
- Mutating an argument vs returning a copy.
- Default values, `null`/`undefined`/empty handling, and falsy checks (`||` vs `??`).
- Order of side effects, logging, and metrics.
- Evaluation order and short-circuit behavior.
- Hot paths where an extra call or allocation matters (check before you extract).
- Different package boundaries: a shared helper must not create a circular import or make a leaf package depend on an app package.

## Phase 4: Extract repeated behavior inside functions

Same loop as Phase 3, but the unit is a fragment, not a whole function: a repeated guard, a repeated parse-and-validate step, the same map/filter/reduce chain, the same request building, and similar. Extract the fragment to the best path (Phase 3, step 3) and replace the legacy code with imports. Skip fragments under about 3 lines unless there are many copies, because an extra name can cost more to read than the lines it replaces.

## Phase 5: Make the code cheap for agents to read

Shape only. Do not change what the code does.

Ask for each touched file: can an agent find and understand this with few reads and few tokens? If not, improve the shape:

- **Public names are the search index.** Exported functions, types, and modules get descriptive, unique, greppable names (`parseInvoiceLine`, not `process` or `helper2`). Names that reach other packages or external clients stay as they are; report them instead. Internal names can be short.
- **Fewer tokens, same meaning.** Use the shortest syntax that the language idiom and the project style accept: early returns instead of nested `else`, expression forms instead of temporary variables used once, destructuring, optional chaining where it is exactly equivalent. Delete comments that repeat the code. Keep comments that state a constraint, a rule, or a trade-off.
- **Flat and local.** One concept per file, small exports, no pass-through wrappers and no re-export chains that add a hop without a responsibility.
- **Language details** live in `references/` (for example `references/typescript-javascript.md`). Read the file for the project's language. If none exists, apply the points above with the language's own idioms.

Do not trade correctness for brevity. If a shorter form is not provably the same (see the equivalence table in the reference file), keep the longer form.

### Found, not fixed

You will see slow code, missing error handling, missing timeouts, unbounded loops, and races. Do not fix them: that changes behavior. Record each one in the report as an item of a follow-up plan: `file:line`, the issue, the risk, a suggested fix, and how to test it. The user can run it as a separate task.

## Output

### Plan (plan mode, or before edits)

```
Project: <language, framework, check commands, baseline failures>
Groups (ranked):
1. <name> — N copies, ~L lines — locations — reuse: <stdlib | dep.fn | project helper | new> — target path — covered by: <test> | NO COVERAGE (skip)
...
Fragments: same format
Agent-readability: <files and the shape changes planned>
Risks: <behavior traps found>
```

### Final report

- **Summary:** groups and fragments extracted, lines removed, reuse from dependencies.
- **Changed paths:** new files and edited files.
- **Checks run:** exact commands and results, with the baseline for comparison.
- **Skipped:** group, reason (no coverage, not the same behavior, needs a decision).
- **Found, not fixed:** follow-up plan items (see above).
- **Risks and unrelated findings.**
