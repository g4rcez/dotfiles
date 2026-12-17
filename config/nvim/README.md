# Neovim Configuration

A modern, feature-rich Neovim configuration optimized for full-stack development with excellent LSP support, intelligent completion, and a productivity-focused workflow.

## Features

### 🎨 UI & Aesthetics

- **Theme**: Tokyo Night
- **Statusline**: Lualine with mode indicator, diagnostics, git status, LSP info
- **Buffer Tabs**: Bufferline with LSP diagnostics per buffer
- **Winbar**: Dropbar for context-aware breadcrumbs and symbol hierarchy
- **Notifications**: Noice.nvim for beautiful command-line and notification UI
- **Color Highlighting**: Live preview of hex, RGB, HSL colors and Tailwind classes

### 🔍 Navigation & Fuzzy Finding

Powered by **Snacks.nvim picker** (telescope-inspired layout):

- `<leader><space>` - Find files (with frecency and smart matching)
- `<leader>fg` / `<C-S-f>` - Live grep across project
- `<leader>fb` - Browse buffers
- `<leader>fr` - Recent files
- `<leader>ft` - Treesitter symbols
- `<leader>fe` - File explorer (Snacks explorer)
- Oil.nvim - File explorer as a buffer (`<leader>so`)

### 💻 LSP & Language Support

Configured language servers for:

- **JavaScript/TypeScript**: tsgo with native TypeScript project support and inlay hints
- **Deno**: Automatic detection when `deno.json` present (alternative to TypeScript LSP)
- **Lua**: lua_ls with Neovim API completion via lazydev.nvim
- **Rust**: rust_analyzer
- **Web**: HTML, CSS, Tailwind CSS (50+ filetypes), CSS Variables
- **Docker**: Dockerfile, docker-compose with multiple language servers
- **YAML**: yamlls with schema support for GitHub workflows
- **Bash**: bashls
- **JSON**: jsonls with SchemaStore integration

#### Smart TypeScript/Deno Switching

The configuration automatically detects whether you're in a Node.js or Deno project:

- Standard JavaScript/TypeScript projects → use tsgo
- Projects with `deno.json` → use denols
- Prevents conflicts by running only the appropriate server

#### LSP Servers Enabled

Located in `lua/config/lsp.lua`:

1. **html** - HTML language server
2. **bashls** - Bash scripting
3. **cssls** - CSS/SCSS/Less
4. **jsonls** - JSON with auto-schema detection
5. **css_variables** - CSS custom properties
6. **denols** - Deno runtime (TypeScript/JavaScript)
7. **dockerls** - Dockerfile
8. **docker_compose_language_service** - Docker Compose YAML
9. **docker_language_server** - Docker (Go-based)
10. **lua_ls** - Lua with third-party checks disabled
11. **harper_ls** - Grammar/spell checker for supported filetypes, enabled broadly
12. **oxlint** - Fast JavaScript/TypeScript linter
13. **rust_analyzer** - Rust
14. **tailwindcss** - Tailwind CSS with 50+ template types
15. **taplo** - TOML language server with JSON Schema completion
16. **yamlls** - YAML with GitHub Actions schemas

### ⌨️ Completion

**Blink.cmp** - Fast, modern completion engine with:

- LSP completions with function signatures
- Snippet support via LuaSnip
- Path completion with file type icons
- Buffer completions
- Git completions (branches, commits)
- Conventional commits for git commit messages
- Environment variable completions
- Database completions (vim-dadbod)
- Fuzzy matching with frecency
- Ghost text preview
- Automatic documentation popup

**Completion Sources** (priority order):

1. lazydev - Neovim Lua API (score_offset: +100)
2. lsp - Language server (score_offset: +10)
3. git - Git branches/commits
4. path - File paths with icons
5. snippets - LuaSnip snippets
6. conventional_commits - Git commit messages
7. dadbod - Database completion
8. buffer - Current buffer words

**AI-harness mentions** (`lua/mention_ls`, an in-process LSP server for markdown and text buffers):

- `@` completes files below the working directory. It runs `fd` and respects `.gitignore`, also outside a git repository.
- `$` completes skills from the project and home folders of Claude, Codex, pi and omp (`.claude`, `.agents`, `.codex`, `.pi`, `.omp`), and from the Claude Code plugins that `settings.json` enables (`plugin:skill`). Project skills win over home skills with the same name. Accepting one inserts the syntax of the harness that opened Neovim: `/skill-name` for Claude Code, `/skill:name` for pi and omp (temp file `pi-extension-editor-*.md`, `*.omp.md`), and `$skill-name` otherwise (Codex).
- `/` at the start of a line completes the commands of the harness that opened Neovim, each with its description: built-in commands, command files (Claude: `.claude/commands` and plugin `commands/` as `plugin:name`; Codex: `.codex/prompts` as `prompts:name`; pi: `prompts/`; omp: `commands/`, `prompts/`) and, for Claude, pi and omp, skills. A built-in wins over a command or skill with the same name. Without a known harness, `/` offers no commands. The built-in lists are in `lua/mention_ls/builtins.lua`; pi and omp come from their sources, so refresh them after an upgrade.
- Harness detection: `$MENTION_HARNESS` (`claude|codex|pi|omp`) first, then the temp file name (`pi-extension-editor-*.md`, `pi-editor-*.md`, `*.omp.md`), then the Claude Code temp file name (`claude-prompt-*.md`) or `CLAUDE_CODE_ENTRYPOINT`. Codex leaves no signal, so export `MENTION_HARNESS=codex` where you start it.
- The completion menu opens by itself only after `@` or `$`; it stays hidden in normal prose.
- Test: `nvim --headless -u NONE -l tests/mention_ls.lua`

**Keybindings**:

- `<Tab>` / `<CR>` - Accept completion
- `<C-j>` / `<C-k>` - Navigate completions
- `<C-Space>` - Show/toggle documentation
- `<C-c>` / `<Esc>` - Cancel
- `<C-/>` - Show signature help

### 🎯 Code Editing

- **Auto-pairs**: Intelligent bracket/quote pairing (mini.pairs)
- **Auto-tag**: Auto-close and auto-rename HTML/JSX tags (ts-autotag)
- **Emmet**: HTML/CSS abbreviation expansion
- **Template Strings**: Auto-convert to template literals when typing `${` in JS/TS
- **Surround**: mini.surround for quick wrapping/changing
- **Comments**: ts-comments for smart, language-aware comment toggling
- **Todo Comments**: Highlight and search TODO, FIXME, NOTE, etc.
- **Multi-cursor**: Advanced multi-cursor editing (multicursor.nvim)
- **Matchup**: Enhanced bracket matching
- **Dial.nvim**: Increment/decrement numbers, dates, and language-specific constants
- **Yanky**: Enhanced yank history with SQLite persistence

### 🔧 Formatting & Linting

Powered by **Conform.nvim** for formatting and **nvim-lint** for linting:

- **Formatters**: stylua (Lua), prettier (JS/TS/JSON/etc), oxfmt (Oxlint projects), shfmt, isort, and black
- **Linters**: hadolint (Dockerfile), yamllint (YAML), and stylelint (CSS/SCSS)
- **JavaScript/TypeScript LSP linting**: Oxlint is used when an Oxlint config exists; ESLint is used when only an ESLint config exists
- `<leader>cf` - Format current buffer
- `<leader>co` - Organize imports

### 🔀 Git Integration

**Gitsigns** for inline git decorations:

- `]c` / `[c` - Navigate between hunks
- `<leader>hs` - Stage hunk
- `<leader>hr` - Reset hunk
- `<leader>hS` - Stage buffer
- `<leader>hR` - Reset buffer
- `<leader>hp` - Preview hunk
- `<leader>hb` - Blame line
- `<leader>hd` - Diff against index
- `<leader>tb` - Toggle blame line

**Snacks.nvim** git pickers:

- `<leader>gs` - Git status
- `<leader>gb` - Git branches
- `<leader>gl` - Git log
- `<leader>gL` - Git log for current line
- `<leader>gd` - Git diff (hunks)
- `<leader>gf` - Git log for current file
- `<leader>gB` - Git browse (open in browser)
- `<leader>gg` - Lazygit integration

**Octo.nvim** - GitHub integration:

- `<leader>oi` - List issues
- `<leader>op` - List pull requests
- `<leader>od` - List discussions
- `<leader>on` - List notifications
- `<leader>os` - Search GitHub

**Mini.diff**: `<leader>g=` - Toggle inline diff overlay (native Neovim mode)

### 📝 LSP Features

**Navigation**:

- `gd` - Go to definition (with picker if multiple)
- `gD` - Go to declaration
- `gr` - Find references
- `gI` - Go to implementation
- `gy` - Go to type definition
- `grn` - Rename symbol
- `gra` - Code actions
- `K` - Hover documentation
- `[[` / `]]` - Jump to previous/next Treesitter class

**Diagnostics**:

- `]d` / `[d` - Next/previous diagnostic
- `<leader>xd` - Open the custom diagnostics panel
- `<leader>sd` - Search diagnostics (workspace)
- `<leader>sD` - Search diagnostics (buffer)
- `<leader>cq` - Quickfix list

**Other**:

- `<leader>th` - Toggle inlay hints
- `<leader>ss` - LSP document symbols
- `<leader>sS` - LSP workspace symbols

### 📦 Buffer & Window Management

**Buffers**:

- `<C-h>` / `<C-l>` - Previous/next buffer
- `<leader>bd` / `<leader>qq` - Delete buffer
- `<leader>bo` - Close all buffers except current
- `<leader>bp` - Pin buffer
- `<leader>br` - Go to alternate buffer
- `<leader>,` / `<leader><Tab>` - Buffer picker
- `<Tab><Tab>` - Quick buffer picker

**Windows**:

- `<C-s>` - Save file (normal and insert mode)
- `<leader>Z` - Zoom toggle (maximize window)

### 🔎 Search & Replace

- `<leader>sg` - Grep project
- `<leader>sw` - Grep word under cursor
- `<leader>sb` - Search buffer lines
- `<leader>sB` - Search in open buffers
- `<leader>sk` - Search all keymaps
- `<leader>sh` - Search help pages
- `/` patterns auto-center with `*` and `#`

### 🛠️ Additional Utilities

- **Zen Mode**: `<leader>z` - Distraction-free coding
- **Zoom**: `<leader>Z` - Maximize current window
- **Scratch Buffer**: `<leader>.` - Temporary notes
- **Terminal**: `<C-_>` - Toggle floating terminal
- **Undo History**: `<leader>su` - Browse undo tree
- **Icons**: `<leader>si` - Icon picker (Nerdy)
- **Notifications**: `<leader>nh` - Notification history
- **REST Client**: Kulala.nvim for `.http` and `.rest` files
- **Debug Adapter Protocol**: nvim-dap with UI for debugging (`<leader>du` toggles the UI)
- **Markdown images**: Paste images into an `images/` directory beside the current Markdown file
- **Test Runner**: Neotest framework (adapters not configured)

### 🎓 Editor Behavior

**Smart Defaults**:

- Leader key: `Space`
- Line numbers with relative numbering
- Smart case-insensitive search
- Persistent undo history (1000 levels)
- Auto-save with autosave plugin
- Mouse support enabled
- System clipboard integration (`<leader>cy` yanks file path)
- 10-line scroll offset
- No swap files
- 300ms timeout for which-key
- Conceal level 0 (show everything)

**Folding**:

- Provider: Treesitter `foldexpr` with `foldmethod=expr`
- Level 99 (open by default)
- `zo` - Toggle fold
- `zR` - Open all folds
- `zM` - Close all folds
- `zm` - Close folds with depth

**Text Editing**:

- `J` - Join lines (keeps cursor position)
- `0` - Go to first non-whitespace character
- `vv` - Select entire line
- `+` / `-` - Increment/decrement numbers (dial.nvim)
- `>` / `<` - Indent/dedent (with visual mode reselect)
- `<BS>` - Black hole register prefix
- `p` in visual mode - Paste without yanking

**Multi-cursor** (visual mode):

- `<C-k>` - Add cursor above
- `<C-j>` - Add cursor below
- `<C-n>` - Match next word
- `<leader>nn` - New match cursor
- `<leader>ns` - Skip match
- `<leader>nN` - Previous match
- `<leader>nS` - Skip previous match
- `<leader>nA` - Add all matches
- `<leader>J` - Join with next match

## Installation

### Prerequisites

1. **Neovim** 0.11+
2. **Git**
3. **A Nerd Font** (e.g., JetBrains Mono Nerd Font)
4. **ripgrep** (for grep functionality)
5. **fd** (for file finding)
6. **Node.js** and **npm** (for LSP servers)

### Quick Start

1. This configuration is part of the main dotfiles repository:

```bash
# Clone dotfiles repository
git clone https://github.com/g4rcez/dotfiles "$HOME/dotfiles"
cd "$HOME/dotfiles"

bun install --frozen-lockfile
bash install
dots validate
dots diff

# Optional: apply the reviewed Bunsen deployment
dots apply
```

dots creates the `~/.config/nvim` symlink when you intentionally run `dots apply`. The `bash install` command alone links only `~/.zshrc` and refuses to replace a conflicting zshrc.

1. Install language servers:

```bash
# JavaScript/TypeScript ecosystem
npm i -g vscode-langservers-extracted  # html, css, json
npm i -g @typescript/native-preview  # tsgo
npm i -g tailwindcss-language-server
npm i -g css-variables-language-server
npm i -g bash-language-server
npm i -g dockerfile-language-server-nodejs
npm install -g @microsoft/compose-language-service

# Linters and formatters
npm i -g prettier
npm i -g oxlint

# Lua
brew install stylua
```

1. Launch Neovim:

```bash
nvim
```

Lazy.nvim will automatically install all plugins on first launch.

1. LSP servers will be installed automatically via Mason.

## Configuration Structure

```
~/.config/nvim/
├── init.lua                      # Entry point
├── lazy-lock.json                # Plugin version lock file
├── .stylua.toml                  # Lua formatting config
├── CLAUDE.md                     # AI assistant guidance
├── lua/
│   ├── config/
│   │   ├── lazy.lua              # Lazy.nvim bootstrap
│   │   ├── options.lua           # Vim options
│   │   ├── keymaps.lua           # Global keymaps with custom bind helper
│   │   ├── autocmds.lua          # Autocommands
│   │   ├── diagnostics.lua       # Custom diagnostic panel
│   │   ├── ensure-installed.lua  # Mason LSP and tool lists
│   │   ├── javascript_tools.lua  # ESLint/Oxlint project policy
│   │   └── lsp.lua               # LSP configurations (vim.lsp.config/enable)
│   ├── mention_ls/           # In-process LSP: @file and $skill mentions
│   └── plugins/
│       ├── blinkcmp.lua          # Completion engine
│       ├── nvimlspconfig.lua     # LSP plugin declaration

│       ├── mason.lua             # LSP/tool installer
│       ├── snacks.lua            # Picker, project palette, git, terminal
│       ├── format.lua            # Conform formatters and nvim-lint
│       ├── treesitter.lua        # Syntax highlighting
│       ├── ui.lua                # Tokyo Night, noice, dropbar
│       ├── lualine.lua           # Statusline
│       ├── bufferline.lua        # Buffer tabs
│       ├── git.lua               # Gitsigns integration
│       ├── octo.lua              # GitHub integration
│       ├── code.lua              # Editing helpers
│       ├── whichkey.lua          # Which-key menu
│       ├── autosave.lua          # Auto-save
│       ├── multicursor.lua       # Multi-cursor
│       ├── yanky.lua             # Yank history
│       ├── dial.lua              # Increment/decrement
│       ├── oilnvim.lua           # File explorer
│       ├── kulalahttp.lua        # HTTP client
│       ├── debug.lua             # DAP configuration
│       ├── tests.lua             # Neotest framework
│       └── ...
```

## Customization

### Adding a New Plugin

Create or edit a file in `lua/plugins/`:

```lua
return {
    {
        "author/plugin-name",
        event = "VeryLazy",  -- or cmd, ft, keys for lazy-loading
        opts = {
            -- plugin options
        },
        keys = {
            { "<leader>x", "<cmd>PluginCommand<cr>", desc = "Description" },
        },
    },
}
```

### Adding a Keymap

In `lua/config/keymaps.lua`:

```lua
bind.normal("<leader>xx", "<cmd>YourCommand<cr>", { desc = "Your description" })
```

### Adding an LSP Server

In `lua/config/lsp.lua`:

```lua
vim.lsp.config("server_name", {
    capabilities = capabilities,
    settings = {
        -- server-specific settings
    },
})

-- Then add to the enable list
vim.lsp.enable {
    -- ... existing servers
    "server_name",
}
```

### Changing Options

In `lua/config/options.lua`:

```lua
vim.opt.your_option = value
```

## Key Architectural Patterns

**LSP Configuration**: Uses Neovim's built-in `vim.lsp.config` and `vim.lsp.enable` pattern (not lspconfig) for base server setup. Configuration is split:

- `lua/config/lsp.lua` - Server configs, LSP attach keymaps, capabilities, settings, and filetypes
- `lua/plugins/nvimlspconfig.lua` - LSP plugin declaration

**TypeScript/Deno Strategy**: Uses tsgo for standard JavaScript/TypeScript projects and denols for Deno projects. Their built-in root detection prevents both servers from attaching to the same buffer.

**Keymap System**: Custom helper in `keymaps.lua` with mode-specific functions:

- `bind.normal`, `bind.visual`, `bind.insert`, `bind.cmd`, `bind.nx`

**Plugin Organization**: Modular files by function in `lua/plugins/`

**Common Keybind Prefixes**:

- `<leader>f*` - File/find operations
- `<leader>s*` - Search operations
- `<leader>g*` - Git operations
- `<leader>b*` - Buffer operations
- `<leader>c*` - Code actions
- `<leader>h*` - Git hunk operations
- `<leader>t*` - Toggle operations
- `<leader>o*` - Octo (GitHub)
- `<leader>n*` - Multicursor
- `<leader>p` - Project command palette
- `<leader>?` or `<leader>sk` - Leader keymap index
- `gr*` - LSP goto operations

### Keymap ownership

| Mapping | Owner | Context |
| --- | --- | --- |
| `<leader>p` | Snacks project palette | Native Neovim |
| `<leader>py` | Yanky history | Native Neovim |
| `<leader>bd` | Snacks buffer delete | Native Neovim |
| `<leader>ca` | tiny-code-action | LSP buffers |
| `<leader>g=` | Mini.diff | Native Neovim |
| `[[` / `]]` | Treesitter textobject movement | Code buffers |
| `[d` / `]d` | Mini/LSP diagnostic navigation | All/LSP buffers |
| `<C-j>` / `<C-k>` | Blink insert completion; multicursor normal/visual | Mode-specific |
| `<C-n>` | multicursor: select the word and add a cursor on its next match | Normal/visual |
| `<Esc>` / `<C-m>` | multicursor: clear all cursors (while cursors exist) | Normal mode |

## Troubleshooting

### LSP Not Working

1. Check if server is running: `:LspInfo`
2. Check Mason installations: `:Mason`
3. Check logs: `:Snacks picker notifications`
4. Restart LSP: `:LspRestart`

### Completion Not Showing

1. Verify blink.cmp is loaded: `:Lazy`
2. Check LSP is attached: `:LspInfo`
3. Check completion sources: `:lua print(vim.inspect(require('blink.cmp').get_sources()))`

### Formatting Not Working

1. Check Conform and nvim-lint are loaded: `:Lazy`
2. Verify the formatter or linter is installed: `:Mason`
3. Try manual format: `<leader>cf`

## Language-Specific Features

**JavaScript/TypeScript**:

- tsgo as the native TypeScript language server
- Code lens for all constructs
- JSX auto-close tags
- Complete function calls
- Template string auto-conversion
- Tailwind CSS completions (50+ filetypes)

**Lua**:

- lua_ls with code lens and inlay hints
- lazydev.nvim for Neovim API completions
- stylua formatter

**Rust**:

- rust_analyzer with full features

**Docker**:

- Multiple language servers (dockerls, compose, docker-language-server)
- hadolint linting

**Web Development**:

- HTML, CSS, Tailwind CSS, CSS Variables
- Emmet abbreviations
- Color highlighting (hex, RGB, HSL, Tailwind)
- Auto-tag closing/renaming

## Credits

Built with:

- [lazy.nvim](https://github.com/folke/lazy.nvim) - Plugin manager
- [blink.cmp](https://github.com/Saghen/blink.cmp) - Completion
- [snacks.nvim](https://github.com/folke/snacks.nvim) - Utilities
- [nvim-treesitter](https://github.com/nvim-treesitter/nvim-treesitter) - Syntax
- [tokyonight.nvim](https://github.com/folke/tokyonight.nvim) - Theme
- [typescript-go](https://github.com/microsoft/typescript-go) - Native TypeScript language server
- And many more excellent plugins from the Neovim community

## License

This configuration is personal and provided as-is for reference.
