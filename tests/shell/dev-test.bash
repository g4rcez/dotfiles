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

make_temp_dir
fakebin="$REPLY/bin"
mkdir -p "$fakebin"
printf '#!/bin/sh\nprintf "%%s\\n" "$*"\n' >"$fakebin/xcrun"
# ssh stand-in: drop the host argument and run the remote command in a local shell.
printf '#!/bin/sh\nshift\nexec sh -c "$*"\n' >"$fakebin/ssh"
chmod +x "$fakebin/xcrun" "$fakebin/ssh"

output="$(PATH="$fakebin:$PATH" DEV_NOTARY_APPLE_ID=me@example.invalid DEV_NOTARY_TEAM_ID=TEAM123456 DOTFILES="$TEST_REPO_ROOT" "$script" notary demo)"
[[ "$output" == 'notarytool store-credentials demo-notary --apple-id me@example.invalid --team-id TEAM123456' ]] || fail "notary store ran: $output"
output="$(PATH="$fakebin:$PATH" DOTFILES="$TEST_REPO_ROOT" "$script" notary history demo-notary)"
[[ "$output" == 'notarytool history --keychain-profile demo-notary' ]] || fail "notary history ran: $output"
if env -u DEV_NOTARY_APPLE_ID -u DEV_NOTARY_TEAM_ID PATH="$fakebin:$PATH" DOTFILES="$TEST_REPO_ROOT" "$script" notary demo >/dev/null 2>&1; then
    fail 'notary stored credentials without DEV_NOTARY_APPLE_ID and DEV_NOTARY_TEAM_ID'
fi

make_temp_dir
remote="$REPLY/remote"
make_temp_dir
project="$REPLY/print"
mkdir -p "$remote" "$project/node_modules"
git -C "$project" init -q
printf 'node_modules\n' >"$project/.gitignore"
touch "$project/index.js" "$project/node_modules/dep.js"
sync_env=(env PATH="$fakebin:$PATH" DEV_SYNC_HOST=me@example.invalid DEV_SYNC_DIR="$remote" DOTFILES="$TEST_REPO_ROOT")

"${sync_env[@]}" "$script" sync "$project" >/dev/null
[[ -f "$remote/print/index.js" ]] || fail 'sync did not copy a source file'
[[ -f "$remote/print/.gitignore" ]] || fail 'sync did not copy .gitignore'
[[ ! -e "$remote/print/node_modules" ]] || fail 'sync copied an ignored directory'
[[ ! -e "$remote/print/.git" ]] || fail 'sync copied .git'

git -C "$remote/print" init -q
touch "$remote/print/remote-only.js"
"${sync_env[@]}" "$script" sync --pull --dry-run "$project" >/dev/null
[[ ! -e "$project/remote-only.js" ]] || fail 'sync --dry-run changed files'
"${sync_env[@]}" "$script" sync --pull "$project" >/dev/null
[[ -f "$project/remote-only.js" ]] || fail 'sync --pull did not fetch a remote file'
[[ -f "$project/node_modules/dep.js" ]] || fail 'sync --pull deleted a local ignored file'

rm "$project/index.js"
"${sync_env[@]}" "$script" sync "$project" >/dev/null
[[ -f "$remote/print/index.js" ]] || fail 'sync deleted a remote file'
if env -u DEV_SYNC_HOST PATH="$fakebin:$PATH" DEV_SYNC_DIR="$remote" DOTFILES="$TEST_REPO_ROOT" "$script" sync "$project" >/dev/null 2>&1; then
    fail 'sync ran without DEV_SYNC_HOST'
fi

output="$(DOTFILES="$TEST_REPO_ROOT" "$script" time echo hello 2>/dev/null)"
[[ "$output" == hello ]] || fail "time changed the command stdout: $output"
report="$(DOTFILES="$TEST_REPO_ROOT" "$script" time true 2>&1 >/dev/null)"
[[ "$report" == '$ true'*'  real '*' ms  ('*' s)'*'  memory '*' MB peak'*'  exit    0' ]] || fail "time report: $report"
report="$(DOTFILES="$TEST_REPO_ROOT" "$script" time -n 3 -w 1 -- true 2>&1)"
[[ "$report" == *'  runs    3 (+1 warmup)'* && "$report" == *'  median '* && "$report" == *'  mean '*'± '* ]] || fail "time -n report: $report"
code=0
DOTFILES="$TEST_REPO_ROOT" "$script" time sh -c 'exit 3' >/dev/null 2>&1 || code=$?
[[ "$code" == 3 ]] || fail "time returned $code instead of the command status 3"
code=0
DOTFILES="$TEST_REPO_ROOT" "$script" time -n 2 sh -c 'exit 4' >/dev/null 2>&1 || code=$?
[[ "$code" == 4 ]] || fail "time -n returned $code instead of the failing run status 4"
code=0
DOTFILES="$TEST_REPO_ROOT" "$script" time no-such-command-here >/dev/null 2>&1 || code=$?
[[ "$code" == 127 ]] || fail "time returned $code for a missing command"
code=0
DOTFILES="$TEST_REPO_ROOT" "$script" time -n 0 true >/dev/null 2>&1 || code=$?
[[ "$code" == 2 ]] || fail "time accepted -n 0"
errors="$(DOTFILES="$TEST_REPO_ROOT" "$script" time sh -c 'echo oops >&2' 2>&1 >/dev/null)"
[[ "$errors" == *oops* && "$errors" == *'  real '* ]] || fail "time lost the command stderr: $errors"
errors="$(DOTFILES="$TEST_REPO_ROOT" "$script" time -n 2 sh -c 'echo oops >&2' 2>&1 >/dev/null)"
[[ "$errors" == *oops* && "$errors" == *'  runs    2'* ]] || fail "time -n lost the command stderr: $errors"
# A shell function only exists in the interactive shell, so this runs dev_time as zsh does after sourcing.
output="$(zsh -f -c 'source "$1"; greet() { echo hi-from-function; return 5 }; dev_time -n 2 greet' _ "$TEST_REPO_ROOT/config/zsh/dev-time.sh" 2>&1 || true)"
[[ "$output" == *'dev time: run 1 exited with status 5'* ]] || fail "time did not run a shell function: $output"
output="$(zsh -f -c 'source "$1"; greet() { echo hi-from-function }; dev_time greet' _ "$TEST_REPO_ROOT/config/zsh/dev-time.sh" 2>&1)"
[[ "$output" == 'hi-from-function'*'  real '*'  exit    0' ]] || fail "time report for a shell function: $output"

printf 'dev tests passed\n'
