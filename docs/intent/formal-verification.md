# Intent: the `/formal-verification` skill

Status: confirmed by the user. Built as `config/claude/skills/formal-verification/`.

Sources: the article "Verificação formal para agentes de código" (based on the Warp webinar "Formal verification for coding agents: a complete guide"). The video page exposes no transcript, so the article is the only source.

## Statement

- **Outcome:** A skill, `/formal-verification`, written in English. It lives in `config/claude/skills/formal-verification/` and is registered as a `repo` skill. `install.sh` links it to `~/.claude/skills`, so every project sees it.
- **User:** One developer who works with coding agents on TypeScript, Rust, Go, and Swift projects.
- **Why now:** Agents are patient enough to make property testing and model checking affordable for everyday applications. Bugs get found before users find them.
- **Success:**
  - Two entry modes work. The user names a rule: the skill goes straight to a property test (fast-check, proptest, rapid, or PropertyBased) or a Quint spec. The user gives no rule: the skill finds candidates (round trips, state machines, sync or queue code, migrations), applies the filter (the rule must hold always, and unit tests would need hundreds of cases), proposes at most 3, and asks which to start with.
  - A preflight table reports each tool as found or missing, with an install lesson. Quint has two levels: `quint run` needs Node, and `quint verify` also needs JDK 17 or newer.
  - The run continues with the tools that exist. It stops only when the tool that the chosen rule needs is the missing one.
  - The loop is: rule, run, counterexample, unit test, fix, rerun.
- **Constraint:**
  - The skill never installs anything. It teaches the exact command and waits.
  - It writes only new test and spec files on its own. It asks before it changes `package.json`, `Cargo.toml`, `go.mod`, or `Package.swift`.
  - No personal data in the public repository.
  - Swift library maintenance is not verified: the skill says "verify before adopting".
- **Out of scope:** TLA+ with Java, Bend and Lean, other languages, CI wiring, keeping a Quint model in sync with the code, any auto-install.

## Decisions from the interview

| Question | Decision |
|---|---|
| Which tools? | fast-check and Quint only, first. Rust, Go, and Swift were added with their equivalent tools. |
| A tool is missing? | Keep going. Warn, and teach how to install. |
| Languages and tools | TypeScript: fast-check. Rust: proptest. Go: rapid and native fuzzing. Swift: PropertyBased. Quint for event ordering in any language. |
| How a run starts | Both: the user names the rule, or the skill discovers candidates. |
| Where it lives | In the config skills folder of the dotfiles, linked to the global skills folder. |
| What it may write | New test and spec files freely. Manifests only after asking. |
