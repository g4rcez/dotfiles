# TypeScript / JavaScript: shape for agents

Read this in Phase 5 when the project uses TS or JS. Every item keeps behavior the same.

## Make code easy to find

- Prefer **named exports** over `default`. A named export has one greppable name in every file that uses it.
- One exported concept per file when the file has a single responsibility; the file name matches the main export.
- Avoid `index.ts` barrels that only re-export. An agent must open the barrel, then the source. Keep a barrel only when it is the package's public entry point.
- Give exported types and functions unique names across the repository. Run `grep -rw <name>` on a new name before you pick it.
- Keep module paths short and stable. Use the project's path aliases if it has them; do not add new ones.

## Make code cheap to read

| Before | After | Notes |
|---|---|---|
| `if (a) { return x } else { return y }` | `return a ? x : y`, or early return | Keep `if` when a branch has several statements. |
| `const v = f(); return v` | `return f()` | Keep the variable when it names a non-obvious value. |
| `const a = o.a; const b = o.b` | `const { a, b } = o` | |
| `{ a: a, b: b }` | `{ a, b }` | |
| `function f(x) { return x + 1 }` as a one-use callback | `x => x + 1` | Keep a named function when the name is a useful search target. |
| Comment that repeats the next line | delete | Keep comments about constraints, rules, trade-offs. |
| Nested `if` pyramid | guard clauses at the top | Same order of checks. |

## Equivalence traps: do not "simplify" these without proof

| Looks the same | Differs when |
|---|---|
| `a \|\| b` vs `a ?? b` | `a` is `0`, `""`, `false`, `NaN` |
| `a && a.b` vs `a?.b` | `a` is `0`, `""`, `false` (the first returns `a`, the second returns `undefined` only for `null`/`undefined`) |
| `for` loop vs `.map`/`.filter`/`.reduce` | Hot paths, early exit, sparse arrays, mutation during the loop |
| `await` in a loop vs `Promise.all` | Order of effects, error behavior, load on the target service |
| `async` function vs plain function returning a promise | A synchronous `throw` becomes a rejected promise |
| `Object.assign` / spread | Getters, prototype, key order, mutation of the target |
| `arr.sort()` vs `[...arr].sort()` | The first mutates the input |
| `JSON.parse(JSON.stringify(x))` vs `structuredClone(x)` | `Date`, `undefined`, `Map`, `Set`, functions, errors |
| `function` vs arrow | `this`, `arguments`, hoisting, `new` |
| `==` vs `===` | Type coercion |
| `try/catch` removed because "it never throws" | Never remove it |

## Typing

- Extracted helpers keep exact parameter and return types. Do not widen to `any` or `unknown` to make two copies fit; use a generic or a small union.
- Reuse existing types from the project before declaring new ones.
- Run the project's type check (`tsc --noEmit` or its script) after each extraction; it finds most broken callers at once.

## Dependency reuse hints

Before you write a helper, check these in order: the platform (`Array`, `Object`, `URL`, `Intl`, `structuredClone`, `AbortSignal`, `crypto`), the direct dependencies in `package.json` (a utility library such as lodash/es-toolkit/remeda, a date library, a schema library like zod, a query library), then the repository's shared directory. Read the installed version's exports; do not guess from memory.
