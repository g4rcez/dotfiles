#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
installer="$repo_root/install"
tmp_dir="$(mktemp -d "${TMPDIR:-/tmp}/install-test.XXXXXX")"
trap 'rm -rf "$tmp_dir"' EXIT

fail() {
    printf 'FAIL: %s\n' "$*" >&2
    exit 1
}

stub_dir="$tmp_dir/bin"
mkdir -p "$stub_dir"
cat >"$stub_dir/mise" <<'EOF'
#!/usr/bin/env bash
exit 0
EOF
cat >"$stub_dir/curl" <<'EOF'
#!/usr/bin/env bash
printf 'FAIL: install attempted network access\n' >&2
exit 99
EOF
chmod +x "$stub_dir/mise" "$stub_dir/curl"

run_install() {
    local home="$1"
    HOME="$home" PATH="$stub_dir:/usr/bin:/bin:/usr/sbin:/sbin" "$installer" --minimal
}

missing_home="$tmp_dir/missing"
mkdir -p "$missing_home"
run_install "$missing_home"
[[ -L "$missing_home/.zshrc" ]] || fail 'missing destination did not become a symlink'
[[ "$missing_home/.zshrc" -ef "$repo_root/config/zsh/zshrc" ]] || fail 'new symlink has the wrong target'

correct_home="$tmp_dir/correct"
mkdir -p "$correct_home"
ln -s "$repo_root/config/zsh/zshrc" "$correct_home/.zshrc"
correct_before="$(readlink "$correct_home/.zshrc")"
run_install "$correct_home"
[[ "$(readlink "$correct_home/.zshrc")" == "$correct_before" ]] || fail 'correct symlink changed'

regular_home="$tmp_dir/regular"
mkdir -p "$regular_home"
printf 'sentinel regular file\n' >"$regular_home/.zshrc"
if run_install "$regular_home" >"$tmp_dir/regular-output" 2>&1; then
    fail 'regular destination was accepted'
fi
[[ "$(<"$regular_home/.zshrc")" == 'sentinel regular file' ]] || fail 'regular destination changed'
grep -q 'refusing to replace existing' "$tmp_dir/regular-output" || fail 'regular-file error was not clear'

different_home="$tmp_dir/different"
mkdir -p "$different_home"
printf 'different target\n' >"$different_home/other-zshrc"
ln -s "$different_home/other-zshrc" "$different_home/.zshrc"
different_before="$(readlink "$different_home/.zshrc")"
if run_install "$different_home" >"$tmp_dir/different-output" 2>&1; then
    fail 'different symlink was accepted'
fi
[[ "$(readlink "$different_home/.zshrc")" == "$different_before" ]] || fail 'different symlink changed'
[[ "$(<"$different_home/other-zshrc")" == 'different target' ]] || fail 'different symlink target changed'

broken_home="$tmp_dir/broken"
mkdir -p "$broken_home"
ln -s "$broken_home/missing-target" "$broken_home/.zshrc"
broken_before="$(readlink "$broken_home/.zshrc")"
if run_install "$broken_home" >"$tmp_dir/broken-output" 2>&1; then
    fail 'broken symlink was accepted'
fi
[[ -L "$broken_home/.zshrc" ]] || fail 'broken symlink was removed'
[[ "$(readlink "$broken_home/.zshrc")" == "$broken_before" ]] || fail 'broken symlink changed'

outside_home="$tmp_dir/outside"
mkdir -p "$outside_home"
if HOME="$outside_home" PATH="$stub_dir:/usr/bin:/bin:/usr/sbin:/sbin" "$installer" >"$tmp_dir/outside-output" 2>&1; then
    fail 'full install outside ~/dotfiles was accepted'
fi
grep -q 'clone the repository to' "$tmp_dir/outside-output" || fail 'location error was not clear'
[[ ! -e "$outside_home/.zshrc" ]] || fail 'rejected install changed HOME'

# Remote run: the script text is passed to bash, as in `bash -c "$(curl ...)"`.
remote_stub_dir="$tmp_dir/remote-bin"
mkdir -p "$remote_stub_dir"
cat >"$remote_stub_dir/git" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$*" >>"$HOME/git-calls"
ln -s "$FAKE_REMOTE" "$3"
EOF
cat >"$remote_stub_dir/xcode-select" <<'EOF'
#!/usr/bin/env bash
exit "${XCODE_SELECT_STATUS:-0}"
EOF
cat >"$remote_stub_dir/uname" <<'EOF'
#!/usr/bin/env bash
printf 'Darwin\n'
EOF
chmod +x "$remote_stub_dir/git" "$remote_stub_dir/xcode-select" "$remote_stub_dir/uname"

run_remote_install() {
    local home="$1"
    (cd "$home" && HOME="$home" FAKE_REMOTE="$repo_root" PATH="$remote_stub_dir:$stub_dir:/usr/bin:/bin:/usr/sbin:/sbin" \
        /bin/bash -c "$(<"$installer")" install --minimal)
}

remote_home="$tmp_dir/remote"
mkdir -p "$remote_home"
run_remote_install "$remote_home"
[[ "$(<"$remote_home/git-calls")" == "clone https://github.com/g4rcez/dotfiles $remote_home/dotfiles" ]] || fail 'remote install did not clone into ~/dotfiles'
[[ "$remote_home/.zshrc" -ef "$repo_root/config/zsh/zshrc" ]] || fail 'remote install did not run the cloned installer'

rm "$remote_home/git-calls"
run_remote_install "$remote_home"
[[ ! -e "$remote_home/git-calls" ]] || fail 'existing checkout was cloned again'

foreign_home="$tmp_dir/foreign"
mkdir -p "$foreign_home/dotfiles"
if run_remote_install "$foreign_home" >"$tmp_dir/foreign-output" 2>&1; then
    fail 'foreign ~/dotfiles was accepted'
fi
grep -q 'is not this repository' "$tmp_dir/foreign-output" || fail 'foreign directory error was not clear'
[[ ! -e "$foreign_home/.zshrc" ]] || fail 'foreign directory run changed HOME'

no_tools_home="$tmp_dir/no-tools"
mkdir -p "$no_tools_home"
if XCODE_SELECT_STATUS=2 run_remote_install "$no_tools_home" >"$tmp_dir/no-tools-output" 2>&1; then
    fail 'failed Homebrew download was ignored'
fi
[[ ! -e "$no_tools_home/git-calls" ]] || fail 'cloned after a failed Homebrew download'

printf 'install tests passed\n'
