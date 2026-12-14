#!/usr/bin/env bash
# Rebuild the Claude Code harness from this folder. Safe to run again.
#
#   bash install.sh             apply; ask before each step that changes settings or installs third-party code
#   bash install.sh --dry-run   print every change, write nothing, ask nothing
#   bash install.sh --yes       accept every question (unattended run)
#
# Steps: settings, instruction and statusline links, plugins, the ai-memory
# MCP server, skills. It never installs tools (claude, jq, ai-memory, ...):
# it reports what is missing and what to run.
#
# Questions need a terminal on stdin. Without one (a pipe, CI) and without
# --yes, every question is declined and nothing third-party is installed.
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CLAUDE_HOME="${CLAUDE_HOME:-$HOME/.claude}"
AGENTS_HOME="${AGENTS_HOME:-$HOME/.agents}"
AI_MEMORY="${AI_MEMORY:-$HOME/.local/bin/ai-memory}"
DRY=0
YES=0
for arg in "$@"; do
    case "$arg" in
    --dry-run) DRY=1 ;;
    --yes) YES=1 ;;
    *) printf 'usage: install.sh [--dry-run] [--yes]\n' >&2; exit 2 ;;
    esac
done
if ((DRY && YES)); then
    printf 'usage: --dry-run and --yes exclude each other\n' >&2
    exit 2
fi

DONE=()
SKIP=()
TODO=()
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

say() { printf '==> %s\n' "$*"; }
run() {
    if ((DRY)); then
        printf 'dry-run: %s\n' "$*"
    else
        "$@"
    fi
}
have() { command -v "$1" >/dev/null 2>&1; }
stamp() { date +%Y%m%d%H%M%S; }

# confirm <question>: true after "y". --yes accepts; no terminal declines.
confirm() {
    local answer
    ((YES)) && return 0
    [[ -t 0 ]] || return 1
    read -r -p "$1 [y/N] " answer
    [[ "$answer" == [yY]* ]]
}
# ask <question>: like confirm, but a dry run never asks and lets the step print its own dry-run line.
ask() { ((DRY)) || confirm "$1"; }

# ── 1. Tools ────────────────────────────────────────────────────────────────
missing=()
for tool in claude jq; do have "$tool" || missing+=("$tool"); done
if ((${#missing[@]})); then
    printf 'Missing tools: %s\nInstall them, then run this script again.\n' "${missing[*]}" >&2
    exit 1
fi

# ── 2. Settings ─────────────────────────────────────────────────────────────
# Hooks that call a program this machine does not have would fail on every
# event, so they are left out until the program exists.
MISSING_BINS='[]'
{ [[ -x "$AI_MEMORY" ]] || have ai-memory; } || MISSING_BINS="$(jq -c '. + ["ai-memory"]' <<<"$MISSING_BINS")"

# merge_json <repo file> <live file>: the repo wins for keys it sets; keys that
# only exist on the machine stay; allow and deny lists are joined.
merge_json() {
    local src="$1" dst="$2" base="$WORK/base.json" out="$WORK/merged.json"
    if [[ -f "$dst" ]]; then cp "$dst" "$base"; else printf '{}' >"$base"; fi
    jq -s --argjson missing "$MISSING_BINS" '
        def prune($bins):
            if .hooks == null then . else
                .hooks |= (
                    with_entries(.value |= (
                        map(.hooks |= map(select(((.command // "") as $c | ($bins | map(. as $b | $c | contains($b)) | any) | not))))
                        | map(select((.hooks | length) > 0))
                    ))
                    | with_entries(select((.value | length) > 0))
                )
            end;
        .[0] as $a | (.[1] | prune($missing)) as $b
        | ($a * $b)
        | reduce ("allow", "deny") as $k (.;
            if ($b.permissions[$k] // null) == null then .
            else .permissions[$k] = ((($a.permissions[$k] // []) + $b.permissions[$k]) | unique) end)
    ' "$base" "$src" >"$out"
    if [[ -f "$dst" ]] && [[ "$(jq -S . "$out")" == "$(jq -S . "$dst")" ]]; then
        SKIP+=("$dst already matches")
        return
    fi
    if ((DRY)); then
        printf 'dry-run: write %s (backup first if it exists)\n' "$dst"
        if [[ -f "$dst" ]]; then diff <(jq -S . "$dst") <(jq -S . "$out") | head -40 || true; fi
        return
    fi
    # Ask per top-level key. The result is the live file plus only the accepted keys.
    local accepted="$WORK/accepted.json" key applied=0
    cp "$base" "$accepted"
    # The loop reads keys from fd 3, so stdin stays the terminal for confirm.
    while IFS= read -r key <&3; do
        printf '\n--- %s, key "%s" (- now, + after the merge)\n' "$dst" "$key"
        diff -u <(jq -S --arg k "$key" 'if has($k) then .[$k] else "(not set)" end' "$base") <(jq -S --arg k "$key" '.[$k]' "$out") | tail -n +3 || true
        case "$key" in
        skipDangerousModePermissionPrompt | permissions | hooks | enabledPlugins | extraKnownMarketplaces)
            printf 'WARNING: "%s" changes what Claude Code may run or load without asking you.\n' "$key"
            ;;
        esac
        if confirm "Apply \"$key\" to $dst?"; then
            jq --arg k "$key" --slurpfile m "$out" '.[$k] = $m[0][$k]' "$accepted" >"$accepted.next"
            mv "$accepted.next" "$accepted"
            applied=1
        else
            SKIP+=("declined key \"$key\" in $dst")
        fi
    done 3< <(jq -r -s '.[0] as $b | .[1] | to_entries[] | select(.value != $b[.key]) | .key' "$base" "$out")
    if ((!applied)); then
        TODO+=("$dst: no key was applied (run in a terminal, or use --yes)")
        return
    fi
    mkdir -p "$(dirname "$dst")"
    [[ -f "$dst" ]] && cp "$dst" "$dst.bak-$(stamp)"
    cp "$accepted" "$dst"
    DONE+=("wrote $dst")
}

say "Settings"
merge_json "$HERE/settings.json" "$CLAUDE_HOME/settings.json"
[[ -f "$HERE/settings.local.json" ]] && merge_json "$HERE/settings.local.json" "$CLAUDE_HOME/settings.local.json"
if [[ "$MISSING_BINS" != "[]" ]]; then
    TODO+=("hooks for $(jq -r 'join(", ")' <<<"$MISSING_BINS") were left out of settings.json: install the program, then run this script again")
fi

# ── 3. Links: AGENTS.md, statusline.sh, keybindings and mods ───────────────────────────────────
# link_file <repo file> <live path>: a symlink, so a repo change reaches Claude Code at once.
link_file() {
    local src="$1" dst="$2"
    if [[ -e "$dst" && "$dst" -ef "$src" ]]; then
        SKIP+=("$dst already links to the repo")
        return
    fi
    if ((DRY)); then
        printf 'dry-run: link %s -> %s\n' "$dst" "$src"
        return
    fi
    mkdir -p "$(dirname "$dst")"
    if [[ -e "$dst" || -L "$dst" ]]; then mv "$dst" "$dst.bak-$(stamp)"; fi
    ln -s "$src" "$dst"
    DONE+=("linked $dst")
}

say "Instruction file, statusline, keybindings and mods"
chmod +x "$HERE/statusline.sh" 2>/dev/null || true
link_file "$HERE/AGENTS.md" "$CLAUDE_HOME/AGENTS.md"
link_file "$HERE/statusline.sh" "$CLAUDE_HOME/statusline.sh"
link_file "$HERE/keybindings.json" "$CLAUDE_HOME/keybindings.json"
link_file "$HERE/mods" "$CLAUDE_HOME/mods"

# ── 4. Plugins ──────────────────────────────────────────────────────────────
say "Plugins"
known_marketplaces="$(claude plugin marketplace list --json 2>/dev/null | jq -r '.[].name' 2>/dev/null || true)"
# Loops that ask or run a command read their list from fd 3: stdin stays the terminal.
while IFS=$'\t' read -r name source <&3; do
    [[ -z "$name" ]] && continue
    if grep -qx -- "$name" <<<"$known_marketplaces"; then
        SKIP+=("marketplace $name")
    elif [[ -z "$source" ]]; then
        TODO+=("marketplace $name has a source this script does not read: run 'claude plugin marketplace add <source>'")
    elif ! ask "Add plugin marketplace $name ($source)? Its plugins can ship hooks and MCP servers."; then
        SKIP+=("declined marketplace $name")
    elif run claude plugin marketplace add "$source"; then
        DONE+=("marketplace $name")
    else
        TODO+=("marketplace $name failed: run 'claude plugin marketplace add $source'")
    fi
done 3< <(jq -r '.extraKnownMarketplaces // {} | to_entries[]
    | [.key, (.value.source | if .source == "github" then .repo elif (.source == "git" or .source == "url") then .url else "" end)] | @tsv' "$HERE/settings.json")

installed_plugins="$(claude plugin list --json 2>/dev/null | jq -r '.[].id' 2>/dev/null || true)"
while IFS= read -r id <&3; do
    [[ -z "$id" ]] && continue
    if grep -qx -- "$id" <<<"$installed_plugins"; then
        SKIP+=("plugin $id")
    elif ! ask "Install plugin $id?"; then
        SKIP+=("declined plugin $id")
    elif run claude plugin install "$id" --scope user; then
        DONE+=("plugin $id")
    else
        TODO+=("plugin $id failed: run 'claude plugin install $id --scope user'")
    fi
done 3< <(jq -r '.enabledPlugins // {} | to_entries[] | select(.value == true) | .key' "$HERE/settings.json")

# ── 5. MCP: ai-memory only ──────────────────────────────────────────────────
say "MCP server ai-memory"
if claude mcp get ai-memory >/dev/null 2>&1; then
    SKIP+=("mcp ai-memory")
elif [[ -x "$AI_MEMORY" ]] && ! ask "Register the ai-memory MCP server? Its hooks record your sessions in a local database."; then
    SKIP+=("declined mcp ai-memory")
elif [[ -x "$AI_MEMORY" ]]; then
    if run claude mcp add -s user ai-memory -- "$AI_MEMORY" mcp-bridge --server-url http://127.0.0.1:49374/mcp; then
        DONE+=("mcp ai-memory")
    else
        TODO+=("mcp ai-memory failed to register")
    fi
else
    TODO+=("ai-memory is not installed at $AI_MEMORY: install it, then run this script again (hooks and MCP wait for it)")
fi

# ── 6. Skills ───────────────────────────────────────────────────────────────
say "Skills"
skill_present() { [[ -e "$CLAUDE_HOME/skills/$1" || -e "$AGENTS_HOME/skills/$1" ]]; }

# repo: a skill kept in this repository (no public source). Link it. A different
# copy goes to $CLAUDE_HOME/backups, not beside it: a backup in skills/ would load as a second skill.
link_repo_skill() {
    local name="$1" src="$HERE/$2" dst="$CLAUDE_HOME/skills/$1"
    if [[ ! -f "$src/SKILL.md" ]]; then
        TODO+=("skill $name: $src/SKILL.md is missing")
        return
    fi
    if ((! DRY)) && [[ -e "$dst" || -L "$dst" ]] && ! [[ "$dst" -ef "$src" ]]; then
        mkdir -p "$CLAUDE_HOME/backups"
        mv "$dst" "$CLAUDE_HOME/backups/skill-$name-$(stamp)"
    fi
    link_file "$src" "$dst"
}

: >"$WORK/missing.tsv"
while IFS=$'\t' read -r name kind source; do
    [[ -z "$name" || "$name" == \#* ]] && continue
    if [[ "$kind" == "repo" ]]; then
        link_repo_skill "$name" "$source"
    elif skill_present "$name"; then
        SKIP+=("skill $name")
    else
        printf '%s\t%s\t%s\n' "$kind" "$source" "$name" >>"$WORK/missing.tsv"
    fi
done <"$HERE/skills.tsv"

# skills: one npx call per source repo.
npx_group() {
    local source="$1"
    shift
    local args=() n
    for n in "$@"; do args+=(--skill "$n"); done
    if ! have npx; then
        TODO+=("npx is missing: run 'npx -y skills add $source ${args[*]} -g -a claude-code -y'")
    elif ! ask "Install $# skill(s) from github.com/${source%%@*} (not reviewed by this repo): $*?"; then
        SKIP+=("declined skills from $source: $*")
    elif run npx -y skills add "$source" "${args[@]}" -g -a claude-code -y; then
        DONE+=("skills from $source: $*")
    else
        TODO+=("skills from $source failed: $*")
    fi
}

prev=""
group=()
while IFS=$'\t' read -r source name <&3; do
    if [[ "$source" != "$prev" ]]; then
        [[ -n "$prev" ]] && npx_group "$prev" "${group[@]}"
        prev="$source"
        group=()
    fi
    group+=("$name")
done 3< <(awk -F'\t' '$1 == "skills" {print $2 "\t" $3}' "$WORK/missing.tsv" | sort)
[[ -n "$prev" ]] && npx_group "$prev" "${group[@]}"

# git: a skill kept in its own repository.
while IFS=$'\t' read -r source name <&3; do
    if ! have git; then
        TODO+=("git is missing: clone $source into $CLAUDE_HOME/skills/$name")
    elif ! ask "Clone skill $name from $source (not reviewed by this repo)?"; then
        SKIP+=("declined skill $name from $source")
    elif run git clone "$source" "$CLAUDE_HOME/skills/$name"; then
        DONE+=("skill $name cloned")
    else
        TODO+=("skill $name: clone of $source failed")
    fi
done 3< <(awk -F'\t' '$1 == "git" {print $2 "\t" $3}' "$WORK/missing.tsv")

# run: a tool writes its own skills. Run each command once, if its program exists.
: >"$WORK/ran.txt"
while IFS=$'\t' read -r source name <&3; do
    grep -qxF -- "$source" "$WORK/ran.txt" && continue
    printf '%s\n' "$source" >>"$WORK/ran.txt"
    read -r -a cmd <<<"$source"
    bin="${cmd[0]}"
    if [[ "$bin" == "ai-memory" && -x "$AI_MEMORY" ]]; then cmd[0]="$AI_MEMORY"; fi
    if ! { have "${cmd[0]}" || [[ -x "${cmd[0]}" ]]; }; then
        TODO+=("$bin is not installed; its skills (e.g. $name) come from '$source' after you install it")
    elif ! ask "Run '$source' to install skills?"; then
        SKIP+=("declined: $source")
    elif run "${cmd[@]}"; then
        DONE+=("ran $source")
    else
        TODO+=("'$source' failed")
    fi
done 3< <(awk -F'\t' '$1 == "run" {print $2 "\t" $3}' "$WORK/missing.tsv")

# hint: a command for you to run (it also changes other settings, so it is not automatic).
while IFS= read -r source; do
    TODO+=("run: $source")
done < <(awk -F'\t' '$1 == "hint" {print $2}' "$WORK/missing.tsv" | sort -u)

# manual: no public source. Copy the folders from the old machine.
manual="$(awk -F'\t' '$1 == "manual" {printf "%s ", $3}' "$WORK/missing.tsv")"
[[ -n "$manual" ]] && TODO+=("copy these skill folders from the old machine into $CLAUDE_HOME/skills: $manual")

# ── 7. Summary ──────────────────────────────────────────────────────────────
printf '\n'
label=""
if ((DRY)); then label=" (dry run)"; fi
say "Summary$label"
printf 'done:    %d\n' "${#DONE[@]}"
printf 'present: %d\n' "${#SKIP[@]}"
printf 'to do:   %d\n' "${#TODO[@]}"
if ((${#DONE[@]})); then printf '\nDone:\n'; printf '  - %s\n' "${DONE[@]}"; fi
if ((${#TODO[@]})); then printf '\nNeeds you:\n'; printf '  - %s\n' "${TODO[@]}"; fi
exit 0
