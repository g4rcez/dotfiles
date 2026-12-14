# Claude Code harness

One folder rebuilds my Claude Code setup on another computer.

| File | Purpose |
|---|---|
| `AGENTS.md` | Global instructions. Linked to `~/.claude/AGENTS.md`. |
| `settings.json` | Model, hooks, plugins, marketplaces, status line, auto mode. Home paths are written as `$HOME`. |
| `settings.local.json` | Optional tool deny list. Not committed (it lists connected services); `install.sh` and `export.sh` skip it when it is missing. |
| `statusline.sh` | Status line. Linked to `~/.claude/statusline.sh`. |
| `skills.tsv` | Skill manifest: name, kind, source. Only skills without an upstream are committed (kind `repo`). |
| `skills/` | Skills that have no public source (kind `repo`). Each one is linked to `~/.claude/skills/<name>`. |
| `install.sh` | Applies everything above on this machine. |
| `export.sh` | Copies this machine's live setup back into this folder. |
| `hooks/` | Optional hook scripts (not wired in `settings.json`). |

## New machine

```bash
bash ~/dotfiles/config/claude/install.sh --dry-run   # read the plan; nothing is written or asked
bash ~/dotfiles/config/claude/install.sh             # ask before each step that matters
bash ~/dotfiles/config/claude/install.sh --yes       # accept every question (unattended)
```

The main `install` script of the dotfiles calls it too. It is safe to run again. It does not install tools.

Steps:

1. Merges `settings.json` and `settings.local.json` into `~/.claude/` (a copy, because Claude Code rewrites them). The repo wins for keys it sets; keys that exist only on the machine stay; `allow` and `deny` lists are joined. **It shows a diff for each top-level key that would change and asks before it applies the key.** The old file is kept as `<name>.bak-<time>`. Hooks that call a program the machine does not have (`ai-memory`) are left out until it exists.
2. Links `AGENTS.md`, `statusline.sh`, `keybindings.json` (`Ctrl+Shift+M` cycles the model), `mods/` (loaded through `CLAUDE_CODE_PLUGIN_DIRS`), and the skills of kind `repo` (content of this repository).
3. Adds the marketplaces and installs the plugins that `settings.json` enables. **It asks for each marketplace and each plugin.**
4. Registers the `ai-memory` MCP server when `~/.local/bin/ai-memory` exists. **It asks first.**
5. Installs skills from `skills.tsv` that are not yet in `~/.claude/skills` or `~/.agents/skills`. **It asks once for each upstream repository** (one owner, one question), and names the skills it would install.

Questions need a terminal. Without one (a pipe, CI) and without `--yes`, every question is declined and the run installs nothing third-party. Download the script first if you start it from `curl`.

It ends with a list of what needs you. Needs: `claude` and `jq` (hard), `npx` and `git` (for skills).

### Work laptop

Run it without `--yes` and read each diff. Answer `n` for the keys you do not want. These keys change what Claude Code does without asking you, so check them first: `permissions`, `skipDangerousModePermissionPrompt`, `hooks`, `enabledPlugins`, `extraKnownMarketplaces`. Third-party skills are not reviewed by this repository and are not pinned: a `source` such as `owner/repo@<tag or commit>` pins one repository.

## Skill kinds in `skills.tsv`

| Kind | What `install.sh` does |
|---|---|
| `skills` | `npx -y skills add <source> --skill <name> -g -a claude-code -y`, one call per source repo. |
| `git` | `git clone <source>` into `~/.claude/skills/<name>`. |
| `run` | Runs `<source>` once if its program exists (`ai-memory install-skills ...`). |
| `hint` | Prints `<source>` for you to run. These commands also change other settings (`rex skill setup`, `cua connect setup`). |
| `repo` | A skill kept in `config/claude/skills/<name>/`. Linked to `~/.claude/skills/<name>`; a different copy moves to `~/.claude/backups/`. |
| `manual` | No public source found. Copy the folder from the old machine. |

## Change the harness

1. Change it on a machine (settings, a new skill, a plugin).
2. Run `bash config/claude/export.sh`. It rewrites home paths to `$HOME`, turns a local-folder marketplace into its GitHub remote, appends new skills to `skills.tsv` as `manual` (set their source by hand), and refuses to write a file with a home path or an e-mail.
3. Review `git diff config/claude`, then commit.

## Not managed

Credentials and sign-ins, `~/.claude.json` (other MCP servers, project trust), project memory and transcripts, plugin caches, and the `ai-memory` data.
