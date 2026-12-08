#!/usr/bin/env bash
# Refresh config/claude from this machine's live Claude Code setup.
#
#   settings.json        <- ~/.claude/settings.json        (home path -> $HOME)
#   settings.local.json  <- ~/.claude/settings.local.json
#   statusline.sh        <- ~/.claude/statusline.sh
#   skills.tsv           <- new skill names are appended as "manual"
#
# The repo is public: the script refuses to write a file that holds a home
# path, a "/home/<name>" path or an e-mail address.
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CLAUDE_HOME="${CLAUDE_HOME:-$HOME/.claude}"
AGENTS_HOME="${AGENTS_HOME:-$HOME/.agents}"

die() { printf 'export: %s\n' "$*" >&2; exit 1; }
command -v jq >/dev/null 2>&1 || die "jq is required"
[[ -f "$CLAUDE_HOME/settings.json" ]] || die "$CLAUDE_HOME/settings.json not found"

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

# Replace the home path with $HOME. Commands in settings.json run in a shell,
# so $HOME expands there. A path inside single quotes becomes a double-quoted
# one, because single quotes would stop the expansion.
portable() {
    local esc
    esc="$(printf '%s' "$HOME" | sed 's/[][\.*^$/|+?(){}]/\\&/g')"
    sed -E \
        -e "s|'${esc}([^']*)'|\\\\\"\$HOME\\1\\\\\"|g" \
        -e "s|${esc}|\$HOME|g"
}

# A marketplace from a local folder cannot exist on another machine. Use the
# GitHub remote of that folder when it has one; otherwise drop the entry.
marketplace_overrides() {
    local name path url repo out='{}'
    while IFS=$'\t' read -r name path; do
        [[ -z "$name" ]] && continue
        url="$(git -C "$path" remote get-url origin 2>/dev/null || true)"
        repo="$(printf '%s' "$url" | sed -nE 's#^(https://github\.com/|git@github\.com:)([^/]+/[^/]+)$#\2#p' | sed 's/\.git$//')"
        if [[ -n "$repo" ]]; then
            out="$(jq -c --arg n "$name" --arg r "$repo" '.[$n] = {source: {source: "github", repo: $r}}' <<<"$out")"
        else
            printf 'export: marketplace "%s" is a local folder without a GitHub remote; dropped\n' "$name" >&2
            out="$(jq -c --arg n "$name" '.[$n] = null' <<<"$out")"
        fi
    done < <(jq -r '.extraKnownMarketplaces // {} | to_entries[] | select(.value.source.source == "directory") | [.key, .value.source.path] | @tsv' "$CLAUDE_HOME/settings.json")
    printf '%s' "$out"
}

OVERRIDES="$(marketplace_overrides)"

jq --argjson o "$OVERRIDES" '
    .extraKnownMarketplaces = ((.extraKnownMarketplaces // {}) + $o | with_entries(select(.value != null)))
    | if (.extraKnownMarketplaces | length) == 0 then del(.extraKnownMarketplaces) else . end
' "$CLAUDE_HOME/settings.json" | portable >"$TMP/settings.json"

if [[ -f "$CLAUDE_HOME/settings.local.json" ]]; then
    jq . "$CLAUDE_HOME/settings.local.json" | portable >"$TMP/settings.local.json"
fi
[[ -f "$CLAUDE_HOME/statusline.sh" ]] && portable <"$CLAUDE_HOME/statusline.sh" >"$TMP/statusline.sh"

# Skills manifest: keep every line, append names that are on this machine and not listed.
cp "$HERE/skills.tsv" "$TMP/skills.tsv" 2>/dev/null || printf '# name\tkind\tsource\n' >"$TMP/skills.tsv"
for root in "$AGENTS_HOME/skills" "$CLAUDE_HOME/skills"; do
    [[ -d "$root" ]] || continue
    for dir in "$root"/*/; do
        name="$(basename "$dir")"
        [[ "$name" == "synced" ]] && continue
        if ! grep -q -E "^${name}[[:space:]]" "$TMP/skills.tsv"; then
            printf '%s\tmanual\t-\n' "$name" >>"$TMP/skills.tsv"
            printf 'export: new skill "%s" added to skills.tsv as manual; set its source\n' "$name" >&2
        fi
    done
done

# Public-repo hygiene: nothing personal leaves this script.
if grep -n -E '/Users/|/home/[A-Za-z]|[A-Za-z0-9._-]+@[A-Za-z0-9-]+\.[a-z]{2,}' "$TMP"/* >&2; then
    die "the lines above hold a personal path or e-mail; nothing was written"
fi

for f in settings.json settings.local.json statusline.sh skills.tsv; do
    [[ -f "$TMP/$f" ]] || continue
    cp "$TMP/$f" "$HERE/$f"
done
chmod +x "$HERE/statusline.sh" 2>/dev/null || true
printf 'export: config/claude refreshed from %s\n' "$CLAUDE_HOME"
