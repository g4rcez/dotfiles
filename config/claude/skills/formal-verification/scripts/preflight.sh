#!/usr/bin/env bash
# Read-only preflight for the formal-verification skill.
#
#   bash preflight.sh [project-dir]     default: the current directory
#
# It detects the languages of the project, then prints one line per tool:
#   ok       <tool>  <detail>
#   missing  <tool>  <what you lose> | install: <command>
# It installs nothing and always exits 0. The agent reads the table and teaches the install.
set -u

DIR="${1:-.}"
[[ -d "$DIR" ]] || { printf 'preflight: %s is not a directory\n' "$DIR" >&2; exit 2; }
DIR="$(cd "$DIR" && pwd)"

ok() { printf 'ok       %-16s %s\n' "$1" "$2"; }
missing() { printf 'missing  %-16s %s | install: %s\n' "$1" "$2" "$3"; }
have() { command -v "$1" >/dev/null 2>&1; }
# works <command...>: the program runs, not only exists (a version-manager shim can exist and fail).
works() { "$@" >/dev/null 2>&1; }

# manifests <name>: paths of a manifest file, three levels deep, without vendored folders.
manifests() {
    find "$DIR" -maxdepth 3 -name "$1" \
        -not -path '*/node_modules/*' -not -path '*/target/*' -not -path '*/.build/*' -not -path '*/vendor/*' 2>/dev/null
}
# mentions <pattern> <name>: first manifest called <name> that matches the pattern.
mentions() {
    local f
    while IFS= read -r f; do
        [[ -n "$f" ]] && grep -Eq "$1" "$f" 2>/dev/null && { printf '%s' "${f#"$DIR"/}"; return 0; }
    done < <(manifests "$2")
    return 1
}

TS="$(manifests package.json | head -1)"
RS="$(manifests Cargo.toml | head -1)"
GO="$(manifests go.mod | head -1)"
SW="$(manifests Package.swift | head -1)"

langs=""
[[ -n "$TS" ]] && langs="$langs typescript"
[[ -n "$RS" ]] && langs="$langs rust"
[[ -n "$GO" ]] && langs="$langs go"
[[ -n "$SW" ]] && langs="$langs swift"
printf 'Project:   %s\n' "$DIR"
langs="${langs# }"
printf 'Languages: %s\n\n' "${langs:-none detected (no package.json, Cargo.toml, go.mod or Package.swift within 3 levels)}"
printf '%-8s %-16s %s\n' STATUS TOOL DETAIL

# ── TypeScript / JavaScript: fast-check ────────────────────────────────────
if [[ -n "$TS" ]]; then
    add="npm i -D"
    [[ -f "$DIR/bun.lock" || -f "$DIR/bun.lockb" ]] && add="bun add -d"
    [[ -f "$DIR/pnpm-lock.yaml" ]] && add="pnpm add -D"
    [[ -f "$DIR/yarn.lock" ]] && add="yarn add -D"
    n_pkg="$(manifests package.json | wc -l | tr -d ' ')"
    [[ "$n_pkg" -gt 1 ]] && printf 'note     %-16s %s\n' monorepo "$n_pkg package.json files: run the install inside the package that owns the code (for example pnpm add -D fast-check --filter <package>)"
    if have bun; then ok bun "$(bun --version)"; elif have node; then ok node "$(node --version)"; else missing node "no JavaScript runtime to run the tests" "https://nodejs.org or your version manager"; fi
    if where="$(mentions '"fast-check"' package.json)"; then
        ok fast-check "listed in $where"
    else
        missing fast-check "no property tests for TypeScript" "$add fast-check   (dependency change: the skill asks you first)"
    fi
    if where="$(mentions '"vitest"' package.json)"; then ok test-runner "vitest ($where)"
    elif where="$(mentions '"jest"' package.json)"; then ok test-runner "jest ($where)"
    else printf 'note     %-16s %s\n' test-runner "no vitest or jest in package.json: use 'bun test' or 'node --test' if the project does"; fi
fi

# ── Rust: proptest ─────────────────────────────────────────────────────────
if [[ -n "$RS" ]]; then
    if have cargo && works cargo --version; then ok cargo "$(cargo --version)"; else missing cargo "cannot build or test Rust" "https://rustup.rs"; fi
    if where="$(mentions '^[[:space:]]*proptest' Cargo.toml)"; then
        ok proptest "listed in $where"
    else
        missing proptest "no property tests for Rust" "cargo add --dev proptest   (dependency change: the skill asks you first)"
    fi
fi

# ── Go: rapid, and native fuzzing ──────────────────────────────────────────
if [[ -n "$GO" ]]; then
    if have go && works go version; then
        v="$(go version | sed -E 's/.*go([0-9]+)\.([0-9]+).*/\1 \2/')"
        set -- $v
        if [[ "${1:-0}" -gt 1 || ( "${1:-0}" -eq 1 && "${2:-0}" -ge 18 ) ]]; then
            ok go-fuzz "go $1.$2 has native fuzzing (go test -fuzz)"
        else
            missing go-fuzz "Go $1.$2 has no native fuzzing (needs 1.18+)" "upgrade Go"
        fi
    else
        missing go "cannot build or test Go" "https://go.dev/doc/install"
    fi
    if where="$(mentions 'pgregory.net/rapid' go.mod)"; then
        ok rapid "listed in $where"
    else
        missing rapid "no typed generators or shrinking for Go (native fuzzing still works)" "go get pgregory.net/rapid   (dependency change: the skill asks you first)"
    fi
fi

# ── Swift: PropertyBased ───────────────────────────────────────────────────
if [[ -n "$SW" ]]; then
    if have swift && works swift --version; then ok swift "$(swift --version 2>&1 | head -1 | cut -c1-80)"; else missing swift "cannot build or test Swift" "install Xcode or a Swift toolchain"; fi
    if where="$(mentions 'swift-property-based|PropertyBased|SwiftCheck' Package.swift)"; then
        ok swift-pbt "property-testing package listed in $where"
    else
        missing swift-pbt "no property tests for Swift" "add https://github.com/x-sheep/swift-property-based to Package.swift (check its README and maintenance first)"
    fi
fi

# ── Quint: two levels (any language: it checks a model, not the code) ──────
printf '\n'
node_ok=0
have node && works node --version && node_ok=1
if have quint && works quint --version; then
    ok quint "$(quint --version 2>&1 | head -1) (level 1: 'quint run' random simulation)"
    quint_ok=1
else
    missing quint "no model checking of event ordering" "npm i @informalsystems/quint -g   (or: brew install quint)"
    quint_ok=0
fi
java_major=""
if works java -version; then
    jv="$(java -version 2>&1 | head -1 | sed -E 's/.*version "([0-9]+)(\.([0-9]+))?.*/\1 \3/')"
    set -- $jv
    java_major="${1:-0}"
    [[ "$java_major" == "1" ]] && java_major="${2:-0}"
fi
if [[ -n "$java_major" && "$java_major" -ge 17 ]]; then
    ok java "JDK $java_major (level 2: 'quint verify' exhaustive check, via Apalache)"
elif [[ -n "$java_major" ]]; then
    missing java "JDK $java_major is too old for 'quint verify' (needs 17+); 'quint run' still works" "Temurin or Zulu JDK 17+ (for example: mise use -g java@temurin-17)"
else
    missing java "no working JDK: 'quint verify' (exhaustive) is unavailable; 'quint run' still works" "Temurin or Zulu JDK 17+ (for example: mise use -g java@temurin-17)"
fi
[[ "$quint_ok" -eq 1 && "$node_ok" -eq 0 ]] && printf 'note     %-16s %s\n' node "quint needs Node to run"
exit 0
