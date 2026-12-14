# Instruction prune and ablation, 2026-12-14

## Result

The minimal root file (360 bytes) replaces 10.8 KB of repo rules. Neither larger set met the pre-registered rule.

## Pre-registered rule

Score per run is 0 to 10: 7 hidden probe points and 3 points from a blinded judge. A condition score is the mean of the two per-task medians. Start from C. Keep B only if B beats C by 2 points or more. Keep A only if A beats the winner by 2 or more.

- A: global rules, repo rules, `config/nvim/CLAUDE.md`, 5 repo skills.
- B: a 1.6 KB domain-only rewrite of the repo rules. No skills.
- C: 5 lines of root rules. No skills.

Model under test `claude-sonnet-5-5`, judge `claude-opus-5-5`, 3 replicates per task and condition. T1: add a zsh `scratch` command. T2: Neovim chmod on save with a toggle.

## Scorecard

| Condition | T1 scores | T2 scores | T1 median | T2 median | Score |
|---|---|---|---|---|---|
| A | 9, 9, 8 | 9, 8, 9 | 9 | 9 | 9.0 |
| B | 8, 9, 8 | 10, 9, 9 | 8 | 9 | 8.5 |
| C | 9, 7, 8 | 9, 10, 9 | 8 | 9 | 8.5 |

B minus C is 0.0. A minus C is 0.5. C wins.

Probes: 17 of 18 runs scored 7/7. The miss was one C run whose new `bin/` script called `fzf` without the shared layout.

Sensitivity: the judge marked bare `fzf` calls in shell functions as defects in four T1 runs. That is wrong, because `config/zsh/fzf.sh` exports `FZF_DEFAULT_OPTS`. If those points are restored, all three T1 medians are 9 and the decision does not change.

## What the text changed

| Behavior | A | B | C |
|---|---|---|---|
| Ran `repo-rules-test` | 1/6 | 6/6 | 6/6 |
| Invoked or opened a skill (A had 5 listed) | 0/6 | - | - |
| T2 runs with an unrequested README edit | 0/3 | 2/3 | 2/3 |

- Helped: one line naming the check made every B and C run execute it.
- Possibly helped: only A left the README alone in T2. Three runs per cell is too few to call it.
- Never opened: all 5 skills, in every A run.
- Leaks: no run referenced the real dotfiles checkout or `~/.claude`.

## Limits

- The tasks have a ceiling: probes rarely failed, so this shows no measured benefit from more text, not that the text is useless.
- C is not empty. It holds the T1 trap (a `bin/` command cannot `cd` the shell).
- Two tasks, one model. Nothing exercised Rex, Starship, Karabiner or deployment rules.
- Text was injected with `--append-system-prompt-file`, because headless runs did not load project memory files. File discovery was not tested.
- A first batch stopped on a harness parsing bug after 5 runs. All of it was discarded and all 18 were rerun.

## Recurring failures and what catches them

| Failure | Action |
|---|---|
| New `bin/` script skips the shared `fzf` layout | `fzf-layout-test` now checks untracked files, and `repo-rules-test` runs it. |
| Autocmd without an augroup (2 found in the tree) | Fixed, and checked by `repo-rules-test`. |
| Unrequested test file or README edit (most runs, all conditions) | No check. The global rules ask for tests, so this is a rubric artifact as much as a defect. |

## Stale claims found in the removed text

- `pipx:neovim-remote` was said to be pinned in `config/mise/config.toml`. It is not.
- `config/zsh/alias.sh` was said to have a wrong shebang. It is `#!/bin/zsh`.
- `bin/gitx` and `.ai/subagents` do not exist.
- `cockpit.lua` was called untracked. It is tracked.

## Use before this change

In 1,282 local transcripts (2026-10-22 to 2026-12-14, 51 in this repo): `dotfiles-workflow` had no Skill call, and `config/nvim/CLAUDE.md` was never injected as nested memory. `dedupe-refactor`, `formal-verification` and `viral-product-strategist` had no Skill call, but entered this repo on 2026-12-08. `humanwritting` had one.

## Classification of the loaded rules

| Claim group | Class | Disposition |
|---|---|---|
| Completion registration, autocmd groups, `; extends`, `vim.o`/`vim.opt`, pinned mise versions, hook shebangs, bunsen entries, no global `CLAUDE.md`, no `utf8` in Rex, banned `resession` and `Snacks.terminal.toggle`, raw ESC in jq, `exports.sh` subprocesses and `nvr` | Enforceable | `repo-rules-test`, then prose deleted |
| `fzf` layout sourcing | Already enforced | Prose deleted |
| Layout tree, plugin list, load order, keymap prefixes, LSP install list, shebang mix | Restates code | Deleted |
| General shell advice: heredoc quoting, awk fields, regex groups, hook registration | Model default | Deleted |
| Rex is active, `cd` needs a wrapper, "workspace" is a tab page, no worktrees | Judgment | Kept (C) |
| Snacks `items=`, Starship path resolution, Karabiner boundary, `cat`/`ls` aliases, Unicode glyphs, one Rex behavior per file, OSC 7 | Judgment, untested | Removed by the rule. In git history. |
| Settings export and `skills.tsv` flow | Judgment | Removed. Still in `README.md` and `config/claude/README.md`. |

## Global rules (`config/claude/AGENTS.md`), not changed

The text is unchanged. It applies to every project, so two tasks in this repo cannot justify removing it.

The Git rules are now also enforced by `permissions.deny` in `config/claude/settings.json` (13 rules, 14 blocked forms and 8 allowed forms checked in a throwaway repo). The prose stays: the rules match the command as typed, so `git -C <dir> stash` or `commit -s` (`bin/commit`) get through, and other agents read the same file.

## Inventory (sizes at `HEAD` 28432f6)

| Group | Files | Bytes |
|---|---|---|
| `ai` payload | 45 | 536202 |
| subproject doc | 30 | 201938 |
| global skill | 9 | 96119 |
| human doc | 13 | 46508 |
| repo skill | 8 | 25467 |
| loaded rule | 1 | 10810 |
| global rule | 1 | 9253 |
| loaded rule (nested) | 1 | 6985 |
| content | 11 | 5079 |

| File | Bytes | Group | Disposition |
|---|---|---|---|
| `.ai/agents/dotfiles.md` | 10493 | `ai` payload | Kept. Generic persona text; not ablated. |
| `.ai/agents/product-ui-engineer.md` | 8087 | `ai` payload | Kept. Generic persona text; not ablated. |
| `.ai/agents/staff-engineer.md` | 8592 | `ai` payload | Kept. Generic persona text; not ablated. |
| `.ai/guidelines/CLAUDE.md` | 5670 | `ai` payload | Recommend delete: React/pnpm template, lists both Biome and ESLint. |
| `.ai/skills/biome/SKILL.md` | 4204 | `ai` payload | Kept. Not ablated. |
| `.ai/skills/browse/SKILL.md` | 12981 | `ai` payload | Deleted: needed a `gstack` install that is absent. |
| `.ai/skills/browse/SKILL.md.tmpl` | 3039 | `ai` payload | Deleted: needed a `gstack` install that is absent. |
| `.ai/skills/design-consultation/SKILL.md` | 19233 | `ai` payload | Deleted: needed a `gstack` install that is absent. |
| `.ai/skills/design-consultation/SKILL.md.tmpl` | 15295 | `ai` payload | Deleted: needed a `gstack` install that is absent. |
| `.ai/skills/document-release/SKILL.md` | 18349 | `ai` payload | Deleted: needed a `gstack` install that is absent. |
| `.ai/skills/document-release/SKILL.md.tmpl` | 13720 | `ai` payload | Deleted: needed a `gstack` install that is absent. |
| `.ai/skills/dotfiles-workflow/SKILL.md` | 4483 | repo skill | Restates rules and code. Failed ablation. Deleted. |
| `.ai/skills/dotfiles-workflow/references/backlog.md` | 3000 | repo skill | Backlog is intent, not instruction. Moved to docs/intent. |
| `.ai/skills/dotfiles-workflow/references/git-and-commits.md` | 4199 | repo skill | Restates rules and code. Failed ablation. Deleted. |
| `.ai/skills/dotfiles-workflow/references/neovim.md` | 3268 | repo skill | Restates rules and code. Failed ablation. Deleted. |
| `.ai/skills/dotfiles-workflow/references/rex-and-sessions.md` | 3735 | repo skill | Restates rules and code. Failed ablation. Deleted. |
| `.ai/skills/dotfiles-workflow/references/shell-and-bin.md` | 3477 | repo skill | Restates rules and code. Failed ablation. Deleted. |
| `.ai/skills/dotfiles-workflow/references/verify.md` | 3249 | repo skill | Restates rules and code. Failed ablation. Deleted. |
| `.ai/skills/github-cli/SKILL.md` | 1932 | `ai` payload | Kept. Not ablated. |
| `.ai/skills/neovim-lua/SKILL.md` | 4418 | `ai` payload | Kept. Not ablated. |
| `.ai/skills/plan-ceo-review/SKILL.md` | 37816 | `ai` payload | Deleted: needed a `gstack` install that is absent. |
| `.ai/skills/plan-ceo-review/SKILL.md.tmpl` | 33187 | `ai` payload | Deleted: needed a `gstack` install that is absent. |
| `.ai/skills/plan-design-review/SKILL.md` | 24889 | `ai` payload | Deleted: needed a `gstack` install that is absent. |
| `.ai/skills/plan-design-review/SKILL.md.tmpl` | 4451 | `ai` payload | Deleted: needed a `gstack` install that is absent. |
| `.ai/skills/plan-eng-review/SKILL.md` | 16971 | `ai` payload | Deleted: needed a `gstack` install that is absent. |
| `.ai/skills/plan-eng-review/SKILL.md.tmpl` | 13033 | `ai` payload | Deleted: needed a `gstack` install that is absent. |
| `.ai/skills/qa-design-review/SKILL.md` | 28246 | `ai` payload | Deleted: needed a `gstack` install that is absent. |
| `.ai/skills/qa-design-review/SKILL.md.tmpl` | 7808 | `ai` payload | Deleted: needed a `gstack` install that is absent. |
| `.ai/skills/qa-only/SKILL.md` | 18375 | `ai` payload | Deleted: needed a `gstack` install that is absent. |
| `.ai/skills/qa-only/SKILL.md.tmpl` | 3518 | `ai` payload | Deleted: needed a `gstack` install that is absent. |
| `.ai/skills/qa/SKILL.md` | 23507 | `ai` payload | Deleted: needed a `gstack` install that is absent. |
| `.ai/skills/qa/SKILL.md.tmpl` | 7959 | `ai` payload | Deleted: needed a `gstack` install that is absent. |
| `.ai/skills/qa/references/issue-taxonomy.md` | 3619 | `ai` payload | Deleted: needed a `gstack` install that is absent. |
| `.ai/skills/qa/templates/qa-report-template.md` | 2594 | `ai` payload | Deleted: needed a `gstack` install that is absent. |
| `.ai/skills/react-typescript/SKILL.md` | 12638 | `ai` payload | Kept. Not ablated. |
| `.ai/skills/refactor/SKILL.md` | 6065 | `ai` payload | Kept. Not ablated. |
| `.ai/skills/retro/SKILL.md` | 23852 | `ai` payload | Deleted: needed a `gstack` install that is absent. |
| `.ai/skills/retro/SKILL.md.tmpl` | 19914 | `ai` payload | Deleted: needed a `gstack` install that is absent. |
| `.ai/skills/review/SKILL.md` | 12654 | `ai` payload | Deleted: needed a `gstack` install that is absent. |
| `.ai/skills/review/SKILL.md.tmpl` | 8025 | `ai` payload | Deleted: needed a `gstack` install that is absent. |
| `.ai/skills/review/TODOS-format.md` | 1660 | `ai` payload | Deleted: needed a `gstack` install that is absent. |
| `.ai/skills/review/checklist.md` | 9397 | `ai` payload | Deleted: needed a `gstack` install that is absent. |
| `.ai/skills/review/greptile-triage.md` | 8271 | `ai` payload | Deleted: needed a `gstack` install that is absent. |
| `.ai/skills/setup-browser-cookies/SKILL.md` | 6604 | `ai` payload | Deleted: needed a `gstack` install that is absent. |
| `.ai/skills/setup-browser-cookies/SKILL.md.tmpl` | 2067 | `ai` payload | Deleted: needed a `gstack` install that is absent. |
| `.ai/skills/shell-bash/SKILL.md` | 11229 | `ai` payload | Kept. Not ablated. |
| `.ai/skills/shell-zsh/SKILL.md` | 3974 | `ai` payload | Kept. Not ablated. |
| `.ai/skills/ship/SKILL.md` | 23170 | `ai` payload | Deleted: needed a `gstack` install that is absent. |
| `.ai/skills/ship/SKILL.md.tmpl` | 18541 | `ai` payload | Deleted: needed a `gstack` install that is absent. |
| `.ai/skills/typescript-master/SKILL.md` | 4546 | `ai` payload | Kept. Not ablated. |
| `.ai/skills/web-design-guidelines/SKILL.md` | 9700 | `ai` payload | Kept. Not ablated. |
| `.ai/skills/worktree-workflow/SKILL.md` | 1909 | `ai` payload | Kept. Not ablated. |
| `.claude/skills/dotfiles-workflow` | 56 | repo skill | Restates rules and code. Failed ablation. Deleted. |
| `AGENTS.md` | 10810 | loaded rule | Ablated. Replaced by the minimal text. |
| `README.md` | 15318 | human doc | Not agent instruction. |
| `agentmux/README.md` | 1424 | human doc | Not agent instruction. |
| `bunsen/lib/.claude/commands/speckit.analyze.md` | 7175 | subproject doc | Out of scope (bunsen/lib has its own life cycle). |
| `bunsen/lib/.claude/commands/speckit.checklist.md` | 16809 | subproject doc | Out of scope (bunsen/lib has its own life cycle). |
| `bunsen/lib/.claude/commands/speckit.clarify.md` | 11335 | subproject doc | Out of scope (bunsen/lib has its own life cycle). |
| `bunsen/lib/.claude/commands/speckit.constitution.md` | 5247 | subproject doc | Out of scope (bunsen/lib has its own life cycle). |
| `bunsen/lib/.claude/commands/speckit.implement.md` | 7503 | subproject doc | Out of scope (bunsen/lib has its own life cycle). |
| `bunsen/lib/.claude/commands/speckit.plan.md` | 3120 | subproject doc | Out of scope (bunsen/lib has its own life cycle). |
| `bunsen/lib/.claude/commands/speckit.specify.md` | 12838 | subproject doc | Out of scope (bunsen/lib has its own life cycle). |
| `bunsen/lib/.claude/commands/speckit.tasks.md` | 6331 | subproject doc | Out of scope (bunsen/lib has its own life cycle). |
| `bunsen/lib/.claude/commands/speckit.taskstoissues.md` | 1089 | subproject doc | Out of scope (bunsen/lib has its own life cycle). |
| `bunsen/lib/.specify/memory/constitution.md` | 5568 | subproject doc | Out of scope (bunsen/lib has its own life cycle). |
| `bunsen/lib/.specify/templates/agent-file-template.md` | 464 | subproject doc | Out of scope (bunsen/lib has its own life cycle). |
| `bunsen/lib/.specify/templates/checklist-template.md` | 1312 | subproject doc | Out of scope (bunsen/lib has its own life cycle). |
| `bunsen/lib/.specify/templates/plan-template.md` | 4745 | subproject doc | Out of scope (bunsen/lib has its own life cycle). |
| `bunsen/lib/.specify/templates/spec-template.md` | 3960 | subproject doc | Out of scope (bunsen/lib has its own life cycle). |
| `bunsen/lib/.specify/templates/tasks-template.md` | 9177 | subproject doc | Out of scope (bunsen/lib has its own life cycle). |
| `bunsen/lib/CLAUDE.md` | 8471 | subproject doc | Out of scope (bunsen/lib has its own life cycle). |
| `bunsen/lib/GEMINI.md` | 4431 | subproject doc | Out of scope (bunsen/lib has its own life cycle). |
| `bunsen/lib/README.md` | 14911 | subproject doc | Out of scope (bunsen/lib has its own life cycle). |
| `bunsen/lib/docs/DEVELOPMENT.md` | 3575 | subproject doc | Out of scope (bunsen/lib has its own life cycle). |
| `bunsen/lib/docs/PUBLISHING.md` | 4488 | subproject doc | Out of scope (bunsen/lib has its own life cycle). |
| `bunsen/lib/docs/QUICK_PUBLISH.md` | 1413 | subproject doc | Out of scope (bunsen/lib has its own life cycle). |
| `bunsen/lib/docs/karabiner-api.md` | 11682 | subproject doc | Out of scope (bunsen/lib has its own life cycle). |
| `bunsen/lib/specs/001-diff-command/checklists/requirements.md` | 2419 | subproject doc | Out of scope (bunsen/lib has its own life cycle). |
| `bunsen/lib/specs/001-diff-command/contracts/cli-interface.md` | 6567 | subproject doc | Out of scope (bunsen/lib has its own life cycle). |
| `bunsen/lib/specs/001-diff-command/data-model.md` | 6470 | subproject doc | Out of scope (bunsen/lib has its own life cycle). |
| `bunsen/lib/specs/001-diff-command/plan.md` | 7045 | subproject doc | Out of scope (bunsen/lib has its own life cycle). |
| `bunsen/lib/specs/001-diff-command/quickstart.md` | 6245 | subproject doc | Out of scope (bunsen/lib has its own life cycle). |
| `bunsen/lib/specs/001-diff-command/research.md` | 6426 | subproject doc | Out of scope (bunsen/lib has its own life cycle). |
| `bunsen/lib/specs/001-diff-command/spec.md` | 7858 | subproject doc | Out of scope (bunsen/lib has its own life cycle). |
| `bunsen/lib/specs/001-diff-command/tasks.md` | 13264 | subproject doc | Out of scope (bunsen/lib has its own life cycle). |
| `config/claude/AGENTS.md` | 9253 | global rule | Kept. Not testable by one repo (see below). |
| `config/claude/README.md` | 4384 | human doc | Not agent instruction. |
| `config/claude/skills/dedupe-refactor/SKILL.md` | 9721 | global skill | Kept. Not exercised by the tasks. |
| `config/claude/skills/dedupe-refactor/references/typescript-javascript.md` | 3335 | global skill | Kept. Not exercised by the tasks. |
| `config/claude/skills/formal-verification/SKILL.md` | 6605 | global skill | Kept. Not exercised by the tasks. |
| `config/claude/skills/formal-verification/references/discovery.md` | 2136 | global skill | Kept. Not exercised by the tasks. |
| `config/claude/skills/formal-verification/references/property-testing.md` | 4480 | global skill | Kept. Not exercised by the tasks. |
| `config/claude/skills/formal-verification/references/quint.md` | 3261 | global skill | Kept. Not exercised by the tasks. |
| `config/claude/skills/humanwritting/SKILL.md` | 6631 | global skill | Kept. Not exercised by the tasks. |
| `config/claude/skills/viral-product-strategist/SKILL.md` | 9769 | global skill | Kept. Not exercised by the tasks. |
| `config/claude/skills/viral-product-strategist/references/principles-and-guides.md` | 50181 | global skill | Kept. Not exercised by the tasks. |
| `config/nvim/CLAUDE.md` | 6985 | loaded rule (nested) | Restates code. Deleted. |
| `config/nvim/README.md` | 18248 | human doc | Not agent instruction. |
| `config/tmux/README.md` | 445 | human doc | Not agent instruction. |
| `config/yazi/flavors/catppuccin-mocha.yazi/README.md` | 939 | human doc | Not agent instruction. |
| `config/yazi/plugins/git.yazi/README.md` | 1428 | human doc | Not agent instruction. |
| `config/yazi/plugins/mime-ext.yazi/README.md` | 1262 | human doc | Not agent instruction. |
| `docs/intent/formal-verification.md` | 2866 | human doc | Not agent instruction. |
| `raycast/snippets/CHANGELOG.md` | 61 | human doc | Not agent instruction. |
| `raycast/snippets/README.md` | 36 | human doc | Not agent instruction. |
| `raycast/whichkey/CHANGELOG.md` | 61 | human doc | Not agent instruction. |
| `raycast/whichkey/README.md` | 36 | human doc | Not agent instruction. |
| `snippets/claude-notifications.md` | 1375 | content | Snippet text, not an instruction. |
| `snippets/claude-settings.md` | 1872 | content | Snippet text, not an instruction. |
| `snippets/import-default.md` | 204 | content | Snippet text, not an instruction. |
| `snippets/named-import.md` | 164 | content | Snippet text, not an instruction. |
| `snippets/new-component.md` | 261 | content | Snippet text, not an instruction. |
| `snippets/object-has.md` | 258 | content | Snippet text, not an instruction. |
| `snippets/override.md` | 201 | content | Snippet text, not an instruction. |
| `snippets/pretty-ts.md` | 172 | content | Snippet text, not an instruction. |
| `snippets/template.md` | 63 | content | Snippet text, not an instruction. |
| `snippets/type-array-size.md` | 283 | content | Snippet text, not an instruction. |
| `snippets/useState.md` | 226 | content | Snippet text, not an instruction. |
