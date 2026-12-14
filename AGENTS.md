# Dotfiles Project Guidelines

- Rex is the active terminal; tmux and zellij files are reference only.
- A `bin/` command that must `cd` needs a zsh function in `config/zsh/alias.sh`.
- "Workspace" means a Neovim tab page.
- Do not use worktrees: `~/.config/*` links point into the main checkout.
- After a change, run `bash tests/shell/repo-rules-test.bash`.
