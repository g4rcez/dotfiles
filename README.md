# dotfiles

Personal, macOS-first development environment for daily software work. This repository keeps my shell, terminal, editor, keyboard, window-management, text-expansion, and command-line workflows in one place.

The setup is opinionated and designed for my machines. TypeScript and Bun, together with [`@g4rcez/bunsen`](https://github.com/g4rcez/bunsen), handle deployment. The behavior lives in the zsh, Lua, TOML, JSON, and standalone script files under this repository.

![My shell](./assets/shell.png)

## What is included

- **Zsh** — znap plugins, Starship, fzf, zoxide, mise, direnv, custom completions, Git helpers, and startup diagnostics.
- **Neovim** — lazy.nvim, LSP, completion, Treesitter, Snacks, formatting, linting, debugging, HTTP tools, and GitHub integration. See [`config/nvim/README.md`](config/nvim/README.md).
- **Terminal and sessions** — [Rex](config/rex/) as the terminal and multiplexer, configured in Lua with one extension per behavior, and Yazi for file management. Ghostty, WezTerm, tmux, and Zellij configurations stay in the repository as legacy references.
- **macOS automation** — Karabiner Elements, Aerospace, Raycast, Espanso, and application shortcuts.
- **Developer tools** — Git with delta and SSH signing, mise-managed runtimes, Homebrew packages, and configuration for Zed, VS Code, IntelliJ IDEA Vim, Kitty, Alacritty, Posting, Lazygit, and other CLI tools.
- **Agent workflow** — a global Claude Code instruction file and hooks, Rex agent notifications and repo sessions, the `ai` project launcher, the legacy tmux-native [`agentmux`](agentmux/) dashboard, Pi lifecycle status integration, helper scripts, and prompts.

## Quick reference

- Hold **Caps Lock** for the Hyper key (`Control` + `Option` + `Shift` + `Command`); tap it for Escape.
- **Hyper + `h`/`j`/`k`/`l`** sends arrow keys.
- **Control + `P`** is the Rex prefix (the same key as the old tmux prefix) for sessions, tabs, panes, pickers, and reloads.
- **Option + `P`** opens Rex app mode: then `n` opens Neovim, `a` the AI harness, and `g` Lazygit in a new tab. **Option + `R`** toggles resize mode.
- Espanso matches use the **`;`** prefix, for example `;date`, `;time`, `;uuid`, `;hex`, and `;rgb`.
- Neovim uses **Space** as its leader key.

## Repository layout

```text
dotfiles/
├── dotfiles.config.ts       # Bunsen deployment config, environment, and symlink map
├── install                   # Machine setup script
├── Brewfile                  # Homebrew formulae and casks
├── .tool-versions            # Runtime versions managed by mise
├── bunsen/                   # Generated Karabiner and Espanso profiles
├── config/                   # Application and shell configuration
│   ├── zsh/                  # zsh entrypoint, modules, aliases, and completions
│   ├── nvim/                 # Neovim configuration
│   ├── rex/                  # Rex terminal and multiplexer (init.lua, extensions/, types/)
│   ├── ghostty/ wezterm/     # Legacy terminal configurations
│   ├── tmux/ zellij/         # Legacy multiplexer configurations
│   ├── aerospace/            # macOS window management
│   ├── vscode/ zed/ idea/   # Editor configurations
│   ├── git/                  # Git configuration and global ignore rules
│   ├── pi/ claude/           # Assistant and agent integrations (global AGENTS.md, hooks)
│   └── ...                   # Yazi, Lazygit, Posting, Kitty, and other tools
├── bin/                      # Standalone shell, TypeScript, and utility scripts
├── agentmux/                 # Rust tmux dashboard for coding agents (legacy)
├── .githooks/                # Opt-in pre-push secret scan (gitleaks)
├── espanso/                  # Runtime helpers used by Espanso matches
├── raycast/                  # Raycast extensions
├── snippets/                 # Reusable snippets
├── prompts/                  # Prompt templates
└── tests/                    # Shell, Bun, and agent integration tests
```

`dotfiles.config.ts` is the source of truth for deployment. A directory under `config/` is not deployed just because it exists; add its destination to the `symlinks` map when it should be managed. The current configuration targets `~/dotfiles` and defines an `osx` profile for the Karabiner and Espanso integrations. Some Linux-specific configurations are kept in the repository but are not part of that default profile.

## Installation

Run the installer. You do not need to clone the repository first:

```bash
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/g4rcez/dotfiles/master/install)"
```

For the minimal setup, add `install --minimal` after the closing quote. The script clones the repository to `~/dotfiles`, which is the path used by [`dotfiles.config.ts`](dotfiles.config.ts), and runs the installer from that checkout. It uses an existing checkout without an update. On a Mac without the Command Line Tools, it installs Homebrew first. It asks for your confirmation and `sudo` password, so do not pipe it into `bash`.

From an existing checkout, run `bash install`.

`bash install` runs these steps in order. You can run it again.

1. Creates `~/.config`, `~/.tmp`, and `~/tools`, and links `~/.zshrc`. It refuses to replace a conflicting `~/.zshrc`.
2. Bootstraps mise if missing.
3. On macOS, installs Homebrew if missing and applies the [`Brewfile`](Brewfile).
4. Installs the tool versions pinned in `config/mise/config.toml`.
5. Runs `bun install --frozen-lockfile`, `dots validate`, and `dots apply` (profile `osx` on macOS). `dots apply` renames a conflicting destination to `<name>.backup.<timestamp>`.
6. Installs znap, enables the `.githooks` secret scan, and restores the Neovim plugins.
7. Runs [`config/claude/install.sh`](config/claude/install.sh): shows a diff and asks before it merges each Claude Code settings key, links `AGENTS.md` and the statusline, and asks before it installs plugins, the ai-memory MCP server, or third-party skills (`--yes` accepts all).
8. On macOS, builds `Open in Neovim.app` and runs `bin/setup-osx`. This uses `sudo` to change system settings: it enables the firewall and disables Spotlight indexing.

Use `bash install --minimal` to only create the directories, link `~/.zshrc`, and bootstrap mise.

After you change the configuration, review the deployment before you apply it:

```bash
dots validate
dots diff
dots apply
```

If the repository is not at `~/dotfiles`, only `--minimal` works. The `file()` helper in `dotfiles.config.ts` and the node `postinstall` in `config/mise/config.toml` use that path.

## Deployment model

`dotfiles.config.ts` declares both environment variables and managed destinations. It currently covers:

- Shell, runtime, and editor paths such as `~/.zshrc`, `~/.config/mise`, `~/.config/nvim`, `~/.config/rex`, `~/.gitconfig`, and `~/.ideavimrc`.
- Terminal and CLI tools such as Ghostty, WezTerm, Kitty, Alacritty, tmux, Zellij, Yazi, Lazygit, Posting, fd, bat, lsd, vivid, and Starship.
- Zed and VS Code settings, keybindings, the Aerospace configuration, the Pi `agentmux-status.ts` extension, and the global Claude Code instructions (`~/.claude/AGENTS.md`).
- The `osx` profile, which generates the Karabiner Elements and Espanso configuration from [`bunsen/karabiner.ts`](bunsen/karabiner.ts) and [`bunsen/espanso.ts`](bunsen/espanso.ts).

Review the output of `dots diff` before every `apply`. Use `dots status` to inspect the current deployment.

`~/.claude/settings.json` is a merged copy, because Claude Code rewrites it. Edit it on a machine, run `config/claude/export.sh` to refresh the repo (home paths become `$HOME`), commit, then run `config/claude/install.sh` on the other machine. Do not create `~/.claude/CLAUDE.md`: Claude Code loads it together with `AGENTS.md`, so a copy doubles the context cost.

## Shell

`config/zsh/zshrc` is the entrypoint. It derives `DOTFILES` from the checkout, loads guarded integrations, initializes completions, then sources the modules in its `SOURCE` array. Missing optional tools do not prevent the shell from starting.

The shell includes:

- znap-managed Oh My Zsh libraries and plugins for suggestions, syntax highlighting, history search, completions, and notifications;
- Starship, fzf, zoxide, direnv, GitHub CLI, and other optional integrations;
- Git, Node, fzf, aliases, history, and custom completion modules;
- `zsh:doctor` for dependencies, completion registration, caches, and PATH problems;
- `zshx profile [runs]` for startup timing.

Direnv is the preferred per-directory environment workflow. Automatic `.env` loading is off by default; use `dotenv TRUSTED_FILE` explicitly or set `ZSH_AUTO_DOTENV=1` when that behavior is wanted. Commit helpers do not push implicitly, and destructive cleanup helpers show a dry run or require `--confirm`.

## Keyboard and macOS automation

The Karabiner profile is generated from TypeScript. Caps Lock becomes a Hyper key when held and remains Escape when tapped. Its layers cover:

- Vim-style navigation;
- Aerospace workspace and window management;
- media, brightness, volume, and notification controls;
- Raycast actions and browser profile switching;
- quick access to applications and terminal utilities.

Espanso uses `;` as its trigger prefix. [`bunsen/espanso.ts`](bunsen/espanso.ts) defines links, dates, Markdown helpers, color conversion, emoji, clipboard utilities, UUIDs, test data, and other generated values. The helper runtime is in [`espanso/`](espanso/).

## Terminal and agent workflow

Rex is the active terminal and multiplexer. [`config/rex/init.lua`](config/rex/init.lua) keeps the old tmux prefix (Control-P) and its session, tab, and pane bindings. Each added behavior lives in its own file under [`config/rex/extensions/`](config/rex/extensions/):

- numbered tabs (`numbers.lua`) and tab names from the running program and Git repo (`window.lua`);
- desktop notifications when a coding agent is blocked, done, or failed in a pane you are not viewing (`agents.lua`);
- URL and path picking from terminal output (`rexurl.lua`), a file-path prompt (`openpath.lua`), and repo sessions with Neovim, Claude, and a shell (`project.lua`);
- a pane picker that shows a big number over each pane (the `rexpanes` Homebrew formula from `g4rcez/tap`);
- app mode (`apps.lua`) and per-block Tokyo Night theming (`theme.lua`).

Common keys after the Control-P prefix: `t`/`x` new and close tab, `1`–`9` go to tab, `-` and `\` split, `h`/`j`/`k`/`l` move focus, `q` pick a pane by its number, `H`/`J`/`K`/`L` resize, `z` zoom, `f` floating shell, `g` Lazygit, `e` file picker, `s` scroll mode (`K`/`J`, Esc leaves), `S` skill picker, `a` agent picker, `p` session picker, `n` open the current repo as a session, `v` copy mode, `,` edit scrollback in Neovim, and `u` open a URL. The fzf pickers are `bin/rex-fzf-*`; they reuse the shared styling in `config/zsh/fzf.sh`.

The Rex Lua API types are in [`config/rex/types/`](config/rex/types/), so lua-language-server (pinned in mise) completes `rex.*` calls in Neovim.

Ghostty, WezTerm, Kitty, and Alacritty configurations are kept for other environments. `bin/ghostty.keybind 'super+1'` prints `text:\x10\x31` for a Ghostty `text:` binding; `super` adds the Control-P prefix.

tmux and Zellij are legacy. The shell loads Zellij only when it is installed and tmux is not active.
[`agentmux/README.md`](agentmux/README.md) documents the tmux-native dashboard and its `gh.runs` view. Pi reports lifecycle state through [`config/pi/extensions/agentmux-status.ts`](config/pi/extensions/agentmux-status.ts); the extension is a no-op outside tmux. Under Rex, agents report state with the program status protocol, and `agents.lua` turns it into notifications.

Claude Code uses one global instruction file, [`config/claude/AGENTS.md`](config/claude/AGENTS.md), linked to `~/.claude/AGENTS.md`. The whole harness (settings, statusline, plugins, skills manifest, ai-memory MCP) is described in [`config/claude/README.md`](config/claude/README.md). Its hooks are in [`config/claude/hooks/`](config/claude/hooks/); the repository rules are in [`AGENTS.md`](AGENTS.md).

## Editor and runtime setup

Neovim is the primary editor. Its configuration includes:

- LSP for TypeScript, Deno, Lua, Rust, web, Docker, YAML, JSON, and Bash;
- Blink completion, LuaSnip, Treesitter, Snacks pickers, and project navigation;
- Conform formatting, nvim-lint, DAP, Neotest, Kulala, and GitHub tools;
- Tokyo Night styling, relative line numbers, persistent undo, autosave, and custom keymaps.

The full feature list and Neovim-specific prerequisites are in [`config/nvim/README.md`](config/nvim/README.md).

Mise manages the language runtimes and CLI tools. Versions are recorded in [`.tool-versions`](.tool-versions) and [`config/mise/config.toml`](config/mise/config.toml). Run `mise install` after mise is available to install the declared tools.

## Git and command-line tools

[`config/git/gitconfig`](config/git/gitconfig) configures:

- delta and difftastic for reviewing changes;
- SSH-format commit signing;
- GitHub CLI credential integration;
- rebasing pulls, automatic remote setup, and useful aliases;
- global ignore rules and a commit message template.

Run `bin/filepicker` for an ignore-aware recursive file/directory picker; Enter or Ctrl-Y copies the selected path, Ctrl-D and Ctrl-F switch entry types, and Ctrl-R refreshes the active list. Pass `--agent-mode` to prefix the returned and copied path with `@` (for example, `@src/component.ts`). Run `bin/skillspicker` to pick skills with a `SKILL.md` from common project or home skill folders (`.agents/skills`, `.claude/skills`, `.codex/skills`, `.pi/agent/skills`, and `.ai/skills`); Enter or Ctrl-Y copies the selected skill file path, Ctrl-R refreshes the list, and `--agent-mode` adds an `@` prefix. In Rex, Prefix+e opens the file picker and Prefix+Shift+s opens the skill picker from the current pane's directory. The rest of [`bin/`](bin/) contains tools for worktrees, GitHub, fzf, tmux, notifications, notes, JSON, releases, repository checks, startup profiling, and other daily tasks. Read a script before using it: several commands are intentionally specific to macOS, Homebrew, or the local workflow.

## Themes and fonts

The configuration uses a small set of shared visual choices rather than one theme in every application. Tokyo Night and Catppuccin Mocha are used across the terminals, editor, prompt, Git tools, and file managers. JetBrains Mono Nerd Font is the default programming font where the application supports it.

## Maintenance

When changing a managed configuration:

```bash
dots validate
dots diff
# Apply only after reviewing the diff.
dots apply
```

Run the shell test suite before changing shell behavior:

```bash
bash tests/shell/run.bash
```

Enable the opt-in pre-push hook to scan the pushed commits for secrets with [gitleaks](https://github.com/gitleaks/gitleaks). The hook skips the scan with a warning when gitleaks is not installed:

```bash
git config core.hooksPath .githooks
```

This is a personal configuration repository. It is provided as-is for reference and adaptation.

![My keyboard](./assets/keyboard.jpg)
