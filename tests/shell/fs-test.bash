#!/usr/bin/env bash
set -euo pipefail

source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/test-helper.bash"

script="$TEST_REPO_ROOT/bin/fs"
make_temp_dir
work="$(cd "$REPLY" && pwd -P)"
mkdir -p "$work/bin" "$work/my dir"
printf '#!/usr/bin/env bash\npwd -P\nprintf "%%s\\n" "$@"\n' >"$work/bin/nvim"
chmod +x "$work/bin/nvim"
export PATH="$work/bin:$PATH"
cd "$work"

output="$("$script")"
[[ "$output" == "$work"$'\n-c\nOil --preview .\noil://'"$work/" ]] || fail "unexpected call without argument: $output"

output="$("$script" 'my dir')"
[[ "$output" == "$work/my dir"$'\n-c\nOil --preview .\noil://'"$work/my dir/" ]] || fail "unexpected call with a directory: $output"

if output="$("$script" missing 2>/dev/null)"; then
    fail 'accepted a missing directory'
fi
[[ -z "$output" ]] || fail 'started nvim for a missing directory'

if "$script" . 'my dir' >/dev/null 2>&1; then
    fail 'accepted two arguments'
fi

printf 'fs tests: PASS\n'
