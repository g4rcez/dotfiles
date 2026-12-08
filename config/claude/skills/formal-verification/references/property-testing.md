# Property tests: one section per language

A property test states a rule that must hold for every input. The tool generates many inputs, tries to break the rule, and shrinks a failure to a minimal example. It samples. "No counterexample in N runs" is not a proof.

Never run an install. Print the command and wait for the user.

## TypeScript / JavaScript: fast-check

Install (dependency change, ask first). Use the package manager of the project:
`bun add -d fast-check` / `pnpm add -D fast-check` / `yarn add -D fast-check` / `npm i -D fast-check`.
In a monorepo, install in the package that owns the code.

```ts
import fc from "fast-check";
import { test } from "vitest"; // or the runner of the project

test("a document survives a round trip", () => {
    fc.assert(
        fc.property(fc.string(), (doc) => encode(decode(doc)) === doc),
        { numRuns: 5000 },
    );
});
```

- Build structured input with `fc.array`, `fc.oneof`, `fc.constantFrom`, `fc.record`. A bare `fc.string()` rarely finds bugs in a format with syntax: give the generator the characters and fragments that matter (for Markdown: `#`, `*`, `_`, `>`, `-`, digits and a dot, backticks, brackets).
- On failure the report prints a `seed` and a `path`. Replay with `fc.assert(prop, { seed, path })`.
- Start at 5,000 runs. Raise to 10,000 or more once, only if the run is fast.
- Run with the project runner, with a timeout: `timeout 300 bun x vitest run <file>`.

## Rust: proptest

Install (dependency change, ask first): `cargo add --dev proptest`.

```rust
use proptest::prelude::*;

proptest! {
    #![proptest_config(ProptestConfig::with_cases(5000))]
    #[test]
    fn a_document_survives_a_round_trip(doc in ".*") {
        prop_assert_eq!(encode(&decode(&doc)), doc);
    }
}
```

- `proptest` defines generation and shrinking per value. `quickcheck` is simpler but defines them per type, so it shrinks structured data worse. Prefer `proptest`.
- A failure is saved in `proptest-regressions/`. Tell the user to commit that folder: it replays the case on every run.
- Heavy `prop_filter` plus shrinking works badly: build the generator so it cannot make invalid input.
- Run: `timeout 300 cargo test <name>`.

## Go: rapid, and native fuzzing

Two tools. Use `rapid` for rules over typed data. Use native fuzzing for parsers and decoders that take bytes or strings, and when coverage guidance matters.

`rapid` (dependency change, ask first): `go get pgregory.net/rapid`.

```go
func TestRoundTrip(t *testing.T) {
    rapid.Check(t, func(t *rapid.T) {
        doc := rapid.String().Draw(t, "doc")
        if got := Encode(Decode(doc)); got != doc {
            t.Fatalf("got %q, want %q", got, doc)
        }
    })
}
```

Run: `timeout 300 go test -run TestRoundTrip -rapid.checks=5000`. `rapid` shrinks on its own and prints the flags to reproduce a failure. `rapid.MakeFuzz` runs a `rapid` property under native fuzzing.

Native fuzzing needs no dependency (Go 1.18 and later):

```go
func FuzzRoundTrip(f *testing.F) {
    f.Add("# title") // seed corpus
    f.Fuzz(func(t *testing.T, doc string) {
        if got := Encode(Decode(doc)); got != doc {
            t.Fatalf("got %q, want %q", got, doc)
        }
    })
}
```

Run: `timeout 120 go test -run '^$' -fuzz=FuzzRoundTrip -fuzztime=60s`. A failing input is saved in `testdata/fuzz/FuzzRoundTrip/`. Tell the user to commit it: it becomes a regression test that plain `go test` replays.

`gopter` is older and `testing/quick` is frozen. Do not propose them.

## Swift: PropertyBased

Candidate for Swift 6 with swift-testing: `PropertyBased` (https://github.com/x-sheep/swift-property-based). Other options: `SwiftCheck` (written for XCTest), `Exhaust` and `SwiftQC` (stateful testing).

I could not verify the API of any of these, and I did not check their maintenance. Do this:

1. Open the README of the chosen package. Copy its example. Do not write code from memory.
2. Tell the user: "Check that the package is maintained before you adopt it."
3. Add it to `Package.swift` only after the user agrees (dependency change).

Run: `timeout 300 swift test --filter <name>`.

## After a failure

1. Take the minimal counterexample the tool printed.
2. Write it as a plain unit test in the project's own style. This test stays even if the property test is later removed.
3. Fix the code, or fix the property if the rule was wrong (see "Triage" in SKILL.md).
4. Run the property test again with the same seed, then with a new one.
