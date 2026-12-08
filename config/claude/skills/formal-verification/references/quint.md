# Quint: model checking for the order of events

Use Quint when the rule depends on the **order** of a finite set of actions: create, update, delete, upload, download, retry, lock. Examples: sync between clients, queues, race conditions, state machines. Do not use it for rules over data (a parser, a converter): use a property test.

Quint checks a **model** that you write. It does not run the application code. The model can drift from the code. Say this in every report.

## Two levels

| Level | Command | Needs | What it gives |
|---|---|---|---|
| 1. Simulation | `quint run` | Node and `quint` | Random runs. It finds many bugs fast. If it finds nothing, that is not a proof. |
| 2. Exhaustive | `quint verify` | Level 1, and JDK 17 or newer | Checks every sequence up to the step bound (Apalache runs underneath). |

Run level 1 first. Run level 2 when level 1 finds nothing for a while.

## Install lesson

```bash
npm i @informalsystems/quint -g      # or: brew install quint
quint --version
java -version                         # level 2 only: must print 17 or newer
```

If `java` exists but `java -version` fails, the shim has no JDK behind it (a version manager does this). Install one, for example `mise use -g java@temurin-17`, then check `java -version` again. The preflight script reports this case.

## Model skeleton

Put the file in `specs/<name>.qnt` (new file: allowed without asking).

```quint
module counter {
    var n: int

    action init = n' = 0
    action increment = n' = n + 1
    action reset = n' = 0
    action step = any { increment, reset }

    // the rule: this must hold in every reachable state
    val nonNegative = n >= 0
}
```

Real models need these pieces: a `var` for each part of the state (a map for the server, a map for each client), one `action` for each thing that can happen, `any { ... }` to let the checker pick the order, `nondet x = oneOf(set)` to pick a client or a file name, and one `val` for each rule.

## Commands

Type-check first. Fix errors before you run anything.

```bash
quint typecheck specs/sync.qnt
timeout 120 quint run specs/sync.qnt --invariant=noLostEdit --max-samples=10000 --max-steps=20
timeout 600 quint verify specs/sync.qnt --invariant=noLostEdit --max-steps=10
```

If a flag is rejected, run `quint run --help` and `quint verify --help`: flags change between versions. Do not guess.

## Read a counterexample

The tool prints a trace: the state after each step. Turn the trace into a story with client names and actions ("A edits, B deletes, A uploads"). Then:

1. Is the sequence possible in the real system? If not, the model is too loose: add a guard to the action.
2. If it is possible, the code has the bug. Write a test that replays that sequence against the real code.
3. If the rule is wrong, change the rule and say why.

## What to say in the report

- Which level ran. Level 1 only means "no counterexample found in N runs of M steps".
- Level 2 means "no counterexample up to K steps". It is not a proof for longer sequences.
- The model is not the code. List which function each action stands for, so the user can keep them in step.
- If `quint` is not installed, you may still write the spec, but write "not type-checked, not run" at the top of the report.
