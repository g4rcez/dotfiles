#!/usr/bin/env bash
set -euo pipefail

source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/test-helper.bash"

if ! command -v zsh >/dev/null 2>&1; then
    printf 'dev tests: SKIP (zsh unavailable)\n'
    exit 0
fi

script="$TEST_REPO_ROOT/bin/dev"
make_temp_dir
work="$REPLY"
mkdir -p "$work/node_modules/a" "$work/packages/my app/node_modules/b" "$work/src"
touch "$work/src/node_modules" "$work/src/index.js"
cd "$work"

if DOTFILES="$TEST_REPO_ROOT" "$script" clean src >/dev/null 2>&1; then
    fail 'clean accepted an argument'
fi
[[ -d node_modules/a ]] || fail 'rejected clean still deleted files'

DOTFILES="$TEST_REPO_ROOT" "$script" clean
[[ ! -e node_modules ]] || fail 'root node_modules remains'
[[ ! -e 'packages/my app/node_modules' ]] || fail 'nested node_modules remains'
[[ -f src/node_modules ]] || fail 'a file named node_modules was deleted'
[[ -f src/index.js ]] || fail 'source file was deleted'

export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1
git init -q
printf 'greet() {\n    local name=world\n    echo needle\n}\n' >src/untracked.sh
output="$(DOTFILES="$TEST_REPO_ROOT" "$script" find needle)"
[[ "$output" == *'src/untracked.sh'* ]] || fail 'find missed an untracked file'
[[ "$output" == *'1=greet() {'* ]] || fail 'find did not show the enclosing function'
output="$(DOTFILES="$TEST_REPO_ROOT" "$script" find -W needle -- src)"
[[ "$output" == *'local name=world'* ]] || fail 'find -W did not print the whole function'
if DOTFILES="$TEST_REPO_ROOT" "$script" find absent-text -- src/index.js; then
    fail 'find succeeded without a match'
fi

git config user.name test
git config user.email test@example.invalid
git add src/untracked.sh
git commit -qm 'add greet'
output="$(DOTFILES="$TEST_REPO_ROOT" "$script" fn-history greet src/untracked.sh)"
[[ "$output" == *'add greet'* ]] || fail 'fn-history missed the commit that added the function'
if DOTFILES="$TEST_REPO_ROOT" "$script" fn-history greet >/dev/null 2>&1; then
    fail 'fn-history accepted one argument'
fi
git rm -q src/untracked.sh
git commit -qm 'remove greet'
output="$(DOTFILES="$TEST_REPO_ROOT" "$script" history needle -- src)"
[[ "$output" == *'remove greet'* ]] || fail 'history missed the commit that removed the code'
[[ "$output" == *'-    local name=world'* ]] || fail 'history did not show the removed function'

output="$(DOTFILES="$TEST_REPO_ROOT" "$script" hotspots)"
[[ "$output" == *'2 src/untracked.sh'* ]] || fail 'hotspots did not count both commits'
if DOTFILES="$TEST_REPO_ROOT" "$script" hotspots absent-revision >/dev/null 2>&1; then
    fail 'hotspots hid a git log failure'
fi

touch src/.DS_Store
if DOTFILES="$TEST_REPO_ROOT" "$script" ds-clean src >/dev/null 2>&1; then
    fail 'ds-clean accepted an argument'
fi
[[ -f src/.DS_Store ]] || fail 'rejected ds-clean still deleted files'
DOTFILES="$TEST_REPO_ROOT" "$script" ds-clean >/dev/null
[[ ! -e src/.DS_Store ]] || fail '.DS_Store remains'
[[ -f src/index.js ]] || fail 'ds-clean deleted a source file'

printf 'dev tests passed\n'
