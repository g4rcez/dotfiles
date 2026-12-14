#!/usr/bin/env bash
# Repository rules that used to be prose in the agent instructions.
# When a mistake repeats, add a rule here, not a line in AGENTS.md.
set -euo pipefail

source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/test-helper.bash"
cd "$TEST_REPO_ROOT"

# Tracked and new files, so a rule applies before the first commit.
repo_files() {
    git ls-files --cached --others --exclude-standard -- "$@"
}

expect_empty() {
    [[ -z "$2" ]] || fail "$1:"$'\n'"$2"
}

# A completion file that zshrc does not source has no effect.
unsourced="$(repo_files 'config/zsh/completion/*.zsh' 'config/zsh/completion/*.sh' | while IFS= read -r file; do
    grep -qF "\$DOTFILES/$file\"" config/zsh/zshrc || printf '%s\n' "$file"
done)"
expect_empty 'completion file missing from the SOURCE array in config/zsh/zshrc' "$unsourced"

# Without a group, a reload registers the autocmd again.
ungrouped="$(repo_files 'config/nvim/*.lua' | xargs perl -0777 -ne '
    while (/nvim_create_autocmd\s*(\((?:[^()]++|(?1))*\))/g) {
        my ($call, $end) = ($1, pos);
        next if $call =~ /\bgroup\s*=/;
        my $line = 1 + (substr($_, 0, $end - length $call) =~ tr/\n//);
        print "$ARGV:$line\n";
    }')"
expect_empty 'nvim_create_autocmd without a group' "$ungrouped"

# Without "; extends" a query file replaces the base query.
replacing="$(repo_files 'config/nvim/after/queries/*.scm' | while IFS= read -r file; do
    [[ "$(head -n 1 "$file")" == '; extends' ]] || printf '%s\n' "$file"
done)"
expect_empty 'after/queries file whose first line is not "; extends"' "$replacing"

# The later vim.opt assignment silently wins over vim.o.
option_keys() {
    repo_files 'config/nvim/*.lua' | xargs grep -hoE "\\bvim\\.$1\\.[a-z]+[[:space:]]*=" | sed -E "s/^vim\\.$1\\.([a-z]+).*/\\1/" | sort -u
}
expect_empty 'option set through both vim.o and vim.opt' "$(comm -12 <(option_keys o) <(option_keys opt))"

expect_empty 'mise tool version not pinned' "$(grep -nE '"latest"' config/mise/config.toml || true)"

expect_empty 'Claude hook without a bash shebang' "$(repo_files 'config/claude/hooks/*.sh' | while IFS= read -r file; do
    [[ "$(head -n 1 "$file")" == '#!/usr/bin/env bash' ]] || printf '%s\n' "$file"
done)"

# A config directory without a bunsen entry never reaches ~/.config.
not_deployed=' carapace espanso gnome i3 iterm karabiner kde macos zlayouts '
unlinked="$(repo_files 'config/*/*' | cut -d/ -f2 | sort -u | while IFS= read -r tool; do
    [[ "$not_deployed" == *" $tool "* ]] && continue
    grep -qE "config/$tool([\"'/]|\$)" dotfiles.config.ts bunsen/*.ts || printf 'config/%s\n' "$tool"
done)"
expect_empty 'config directory without an entry in dotfiles.config.ts' "$unlinked"

# Claude Code loads CLAUDE.md and AGENTS.md, so a second global file doubles the context.
expect_empty 'global CLAUDE.md link' "$(grep -n '\.claude/CLAUDE\.md' dotfiles.config.ts || true)"

# The Rex Lua sandbox has no utf8 library.
expect_empty 'utf8 library used in a Rex extension' "$(repo_files 'config/rex/extensions/*.lua' | xargs grep -nE '\butf8\.' || true)"

expect_empty 'banned Neovim API or plugin' "$(repo_files 'config/nvim/*.lua' | xargs grep -nE 'resession|Snacks\.terminal\.toggle' || true)"

# A raw ESC byte breaks jq filters; pass it with --arg.
expect_empty 'raw ESC byte in a script' "$(repo_files 'bin/*' | xargs grep -lI $'\033' || true)"

# exports.sh runs on every shell start.
expect_empty 'subprocess in exports.sh' "$(grep -nE '^[^#]*\$\((brew|command -v)' config/zsh/exports.sh || true)"
expect_empty 'nvr editor outside the NVIM guard' "$(grep -nE '^[^#]*nvr' config/zsh/exports.sh || true)"

bash tests/shell/syntax-test.bash
bash tests/shell/fzf-layout-test.bash
printf 'repo rules test: PASS\n'
