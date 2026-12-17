#!/usr/bin/env bash
set -euo pipefail

source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/test-helper.bash"

wk="$TEST_REPO_ROOT/bin/wk"
make_temp_dir
tmp="$(cd "$REPLY" && pwd -P)"
repo="$tmp/my repo"
trees="$tmp/my repo.worktrees"

export HOME="$tmp/home" GIT_CONFIG_NOSYSTEM=1 NO_COLOR=1
unset WK_CD_FILE REX_SERVER GIT_DIR GIT_WORK_TREE
mkdir -p "$HOME"
git config --global user.name 'wk test'
git config --global user.email 'wk@example.invalid'

git init -q --bare -b main "$tmp/origin.git"
git init -q -b main "$repo"
cd "$repo"
printf 'base\n' >file.txt
printf '.env\n*.secret\ncache/\n' >.gitignore
printf '.env\nnotes.txt\n*.secret\ncache/\n' >.worktreeinclude
git add file.txt .gitignore .worktreeinclude
git commit -qm 'base commit'
git remote add origin "$tmp/origin.git"
git push -qu origin main
mkdir -p config cache/pkg
printf 'cached\n' >'cache/pkg/a b.txt'
printf 'TOKEN=fake\n' >.env
printf 'scratch\n' >notes.txt
printf 'fake\n' >config/local.secret

# Runs wk and keeps the exit code in $status, stdout in $out, stderr in $err.
run() {
    status=0
    out="$("$wk" "$@" 2>"$tmp/stderr" </dev/null)" || status=$?
    err="$(<"$tmp/stderr")"
}

expect_status() {
    [[ "$status" == "$1" ]] || fail "expected exit $1, got $status: $err"
}

# --- help and usage -------------------------------------------------------

run help
expect_status 0
assert_contains "$out" 'Usage: wk [command] [arguments]'
run new --help
expect_status 0
assert_contains "$out" 'Usage: wk new <branch>'
run help merge
expect_status 0
assert_contains "$out" 'Usage: wk merge [name]'
run rm -h
expect_status 0
assert_contains "$out" 'Usage: wk remove'
run bogus
expect_status 2
assert_contains "$err" 'unknown command: bogus'
run new
expect_status 2
assert_contains "$err" 'missing branch name'
run list --nope
expect_status 2
run pick
expect_status 2
assert_contains "$err" 'needs a terminal'

# --- create ---------------------------------------------------------------

run new feature/a
expect_status 0
[[ "$out" == "$trees/feature-a" ]] || fail "stdout must be the path only: $out"
[[ "$(git -C "$trees/feature-a" branch --show-current)" == feature/a ]] || fail 'wrong branch'
[[ "$(<"$trees/feature-a/.env")" == 'TOKEN=fake' ]] || fail '.env was not copied'
[[ -f "$trees/feature-a/config/local.secret" ]] || fail 'nested ignored file was not copied'
[[ -f "$trees/feature-a/cache/pkg/a b.txt" ]] || fail 'ignored directory was not copied'
[[ ! -e "$trees/feature-a/notes.txt" ]] || fail 'a file that git does not ignore was copied'

run new feature/a
expect_status 1
assert_contains "$err" 'already checked out'

run open feature/a
expect_status 1
assert_contains "$err" 'not inside a Rex terminal'

# --- list, path, switch ---------------------------------------------------

run list --json
expect_status 0
[[ "$(jq -r '.[] | "\(.kind) \(.branch) \(.current)"' <<<"$out")" == $'main main true\nlinked feature/a false' ]] ||
    fail "unexpected JSON: $out"

run list
expect_status 0
assert_contains "$out" 'BRANCH'
assert_contains "$out" 'feature/a'

run
expect_status 0
assert_contains "$out" 'feature/a'

run path
[[ "$out" == "$repo" ]] || fail "default path must be the main worktree: $out"
run path feature-a
[[ "$out" == "$trees/feature-a" ]] || fail "directory name did not resolve: $out"

WK_CD_FILE="$tmp/cd" run switch feature/a
expect_status 0
[[ "$(<"$tmp/cd")" == "$trees/feature-a" ]] || fail 'switch did not write the cd target'

run switch missing
expect_status 1
assert_contains "$err" 'wk new missing'

run switch --create feature/created
expect_status 0
[[ "$out" == "$trees/feature-created" ]] || fail "switch --create printed: $out"

run _lines
assert_contains "$out" "$trees/feature-a"$'\t'

run _remove "$repo"
assert_contains "$out" 'the main worktree cannot be removed'
assert_contains "$out" 'ctrl-d remove'

# --- remove ---------------------------------------------------------------

printf 'change\n' >>"$trees/feature-a/file.txt"
run remove feature/a
expect_status 1
assert_contains "$err" 'feature/a has changes; --force discards them'
[[ -d "$trees/feature-a" ]] || fail 'a dirty worktree was removed'

run remove feature/a --force
expect_status 0
[[ ! -e "$trees/feature-a" ]] || fail '--force did not remove the worktree'
git show-ref --verify --quiet refs/heads/feature/a && fail '--force kept the branch'

run remove main
expect_status 1
assert_contains "$err" 'main worktree cannot be removed'

run new feature/unmerged
printf 'work\n' >"$trees/feature-unmerged/work.txt"
git -C "$trees/feature-unmerged" add work.txt
git -C "$trees/feature-unmerged" commit -qm 'unmerged work'
cd "$trees/feature-unmerged"
WK_CD_FILE="$tmp/cd" run remove
cd "$repo"
expect_status 0
assert_contains "$err" 'kept branch feature/unmerged'
[[ "$(<"$tmp/cd")" == "$repo" ]] || fail 'removing the current worktree must cd to main'
git show-ref --verify --quiet refs/heads/feature/unmerged || fail 'an unmerged branch was deleted'

# --- merge ----------------------------------------------------------------

run new feature/b
printf 'b\n' >"$trees/feature-b/b.txt"
git -C "$trees/feature-b" add b.txt
git -C "$trees/feature-b" commit -qm 'add b'
printf 'main\n' >main.txt
git add main.txt
git commit -qm 'move main'

printf 'pending\n' >"$trees/feature-b/pending.txt"
run merge feature/b
expect_status 1
assert_contains "$err" 'uncommitted changes'
rm "$trees/feature-b/pending.txt"

run merge feature/b
expect_status 0
[[ "$out" == "$repo" ]] || fail "merge must print the target worktree: $out"
[[ "$(<b.txt)" == b ]] || fail 'main did not receive the commit'
[[ ! -e "$trees/feature-b" ]] || fail 'merge kept the worktree'
git show-ref --verify --quiet refs/heads/feature/b && fail 'merge kept the branch'

# --- prune ----------------------------------------------------------------

run new feature/done
printf 'done\n' >"$trees/feature-done/done.txt"
git -C "$trees/feature-done" add done.txt
git -C "$trees/feature-done" commit -qm 'add done'
git merge -q --ff-only feature/done
run new feature/fresh

run prune
expect_status 2
assert_contains "$err" '--yes'
run prune --dry-run
[[ "$out" == $'feature/done\t'"$trees/feature-done" ]] || fail "unexpected candidates: $out"
[[ -d "$trees/feature-done" ]] || fail 'dry run removed a worktree'

run prune --yes
expect_status 0
[[ ! -e "$trees/feature-done" ]] || fail 'prune kept a merged worktree'
[[ -d "$trees/feature-fresh" ]] || fail 'prune removed a new branch without commits'
[[ -d "$trees/feature-created" ]] || fail 'prune removed a new branch without commits'

# --- all ------------------------------------------------------------------

other="$tmp/nest/deep/other"
git init -q -b main "$other"
git -C "$other" commit -q --allow-empty -m 'other commit'
git -C "$other" worktree add -q -b feature/x "$tmp/nest/deep/other.worktrees/feature-x"

run all "$tmp/nest"
expect_status 0
[[ "$out" == "$tmp/nest/deep/other.worktrees/feature-x" ]] || fail "unexpected paths: $out"

cd "$tmp/nest"
run all
cd "$repo"
expect_status 0
assert_contains "$out" "$tmp/nest/deep/other.worktrees/feature-x"

# A folder that is left behind without its .git file is not a worktree.
rm "$tmp/nest/deep/other.worktrees/feature-x/.git"
run all "$tmp/nest"
[[ -z "$out" ]] || fail "a folder that is not a worktree was listed: $out"

mkdir "$tmp/empty"
run all "$tmp/empty"
expect_status 0
[[ -z "$out" ]] || fail "expected no paths: $out"
assert_contains "$err" 'no worktrees'
run all "$tmp/nope"
expect_status 1
assert_contains "$err" 'not a directory'

# --- preview --------------------------------------------------------------

preview="$("$TEST_REPO_ROOT/bin/lessfilter.sh" "$trees/feature-fresh" 2>&1 || true)"
assert_contains "$preview" 'feature/fresh'
assert_contains "$preview" 'move main'

printf 'wk tests: PASS\n'
