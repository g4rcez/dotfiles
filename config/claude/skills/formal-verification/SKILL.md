---
name: formal-verification
description: Finds bugs before users do by checking rules that the code must always obey. Uses property-based tests (fast-check for TypeScript, proptest for Rust, rapid and native fuzzing for Go, PropertyBased for Swift) and Quint model checking for the order of events. First checks which tools are installed, warns about the missing ones and teaches the install, then runs the loop rule, run, counterexample, unit test, fix, rerun. Use when the user asks for formal verification, property-based tests, fuzzing, model checking, Quint, or invariant, round-trip, or idempotence checks. Also use for race conditions and sync or ordering bugs, or when the user says "find the edge cases" for a parser, converter, migration, or sync logic.
---

# Formal verification with agents

Describe a rule. Let a machine search for the case that breaks it. Turn each case it finds into a plain test. The two tools are:

- **Property tests** for "this holds for every input". They sample many inputs and shrink a failure to a minimal case.
- **Quint** for "the order of events matters". It checks a model of the system, by random simulation or by exhaustive search.

Types come first. If a static type can state the rule, use the type.

## Hard rules

- **Never install anything.** For a missing tool, print the exact command and what the user loses without it. Continue with what is available.
- **Write on your own only new test files and new spec files.** Ask before you change `package.json`, `Cargo.toml`, `go.mod`, `Package.swift`, or a lockfile. A dependency change shows the command, the reason, and waits.
- **Sampling is not proof.** Write "no counterexample in N runs", never "verified". Say "up to K steps" for `quint verify`.
- **A counterexample always becomes a unit test**, written in the style of the project.
- **Run every tool with `timeout`.** Some runners never exit.
- **Do not claim a check that did not run.** If a tool was missing, list what was not checked.
- **Keep the scope.** One rule at a time. Do not refactor unrelated code.

## Step 0: preflight (always first)

```bash
bash <skill-dir>/scripts/preflight.sh [project-dir]
```

The script is read-only. It lists the languages of the project, then one line per tool: `ok` or `missing`, with the install command.

Then tell the user, in a short table:

1. What is ready and what is missing.
2. For each missing tool that this task needs: the install command and the cost of not having it. Examples: "no `fast-check`: no property tests for TypeScript"; "no JDK 17+: `quint verify` (exhaustive) is not available, `quint run` still works".
3. Whether you continue. **Continue with what is available.** Stop only if the tool the chosen rule needs is the missing one (an event-ordering rule cannot continue without `quint`). When you stop, say which command to run and say "ask me to continue".

Quint has two levels: `quint run` needs Node and `quint`; `quint verify` also needs JDK 17 or newer. Report them separately. If the language has no supported property tool (not TypeScript, Rust, Go, or Swift), say so and offer only Quint, or name the closest equivalent without driving it.

## Step 1: get the rule

- **The user names a rule.** Restate it as one sentence that can be false ("for any document, `encode(decode(doc)) == doc`"). Go to Step 2.
- **The user gives no rule.** Run discovery: read [references/discovery.md](references/discovery.md). Propose at most 3 candidates that pass the filter (must hold always, and would need hundreds of unit tests). Ask which one to start with. Write nothing before the user picks.

If the rule fails the filter, say "end-to-end tests of the main flows are enough here" and stop.

## Step 2: choose the tool

| The rule says | Tool | Read |
|---|---|---|
| "for any input, X holds" (round trip, idempotence, invariant, old equals new) | property test | [references/property-testing.md](references/property-testing.md) |
| "in any order of these actions, X holds" (sync, queue, lock, state machine) | Quint | [references/quint.md](references/quint.md) |
| Both | Quint for the ordering, a property test for the data | both |

## Step 3: write and run

1. Property test: put the file next to the existing tests, with the runner and naming of the project. Quint: put the model in `specs/<name>.qnt`.
2. Make the generator realistic. A bare random string rarely finds bugs in a format with syntax: give it the characters and fragments that matter.
3. Quint: type-check before you run. If `quint` is missing, you may write the spec, but mark it "not type-checked, not run".
4. Run with `timeout`. Start with 5,000 runs (property test) or the default bounds (Quint).

## Step 4: triage each counterexample

A counterexample is one of three things. Decide which before you touch the code.

1. **Real bug.** The code breaks the rule on a case that can happen. Write the minimal case as a unit test. Then fix the code. If the user did not ask for fixes, ask once.
2. **Wrong rule.** The rule was too strong ("a file name never changes" fails on rename). Change the rule, and say why.
3. **Wrong generator or model.** The input cannot happen in the real system, or the Quint model is looser than the code. Add a guard to the generator or the action.

Group counterexamples by class, as the tools do. Fix one class, then run again: each round can show new classes. Stop when a run with the same seed and a run with a new seed both find nothing. Raise the number of runs once (for example 5,000 to 10,000) if the run is fast.

## Step 5: report

Use this shape:

```
Rule:            <one sentence>
Tool and level:  <fast-check | proptest | rapid | go fuzz | PropertyBased | quint run | quint verify>
Checked:         <runs or steps, seed, bounds>
Found:           <classes of counterexample, each with the minimal case>
Tests added:     <paths>
Fixed:           <paths, or "not fixed: asked the user">
Not checked:     <missing tools, unmodeled parts, the model-versus-code gap for Quint>
Next:            <one step>
```

For Quint, always add: the model is not the code, and list which function each action stands for.

## Which tool, in short

| Tool | Cost | Use when |
|---|---|---|
| Static types | none | Always. The first lesson. |
| Property test | low | Core logic: converters, parsers, migrations, rules that need more than about 200 unit tests. |
| Quint | medium | A finite set of actions where order matters: sync, concurrency, infrastructure. |

For most of an application, end-to-end tests of the main flows are enough. Do not apply these tools to ordinary code.
