#!/usr/bin/env bash
set -u
INPUT="$(cat)"

# One JSON parse per refresh. Fields are joined with the unit separator
# (non-whitespace, so empty fields are preserved by `read`).
if command -v jq >/dev/null 2>&1; then
  FIELDS="$(printf '%s' "$INPUT" | jq -r '
    [.thinking.enabled?, .effort.level?, .model.display_name?, .workspace.current_dir?, .cwd?,
     .cost.total_lines_added?, .cost.total_lines_removed?, .rate_limits.seven_day.used_percentage?,
     .context_window.used_percentage?, .cost.total_duration_ms?]
    | map(if . == null then "" else tostring end) | join("\u001f")' 2>/dev/null)"
else
  PY=python3; command -v python3 >/dev/null 2>&1 || PY=python
  FIELDS="$(printf '%s' "$INPUT" | "$PY" -c '
import json, sys
try: d = json.load(sys.stdin)
except Exception: d = {}
def g(p):
    for k in p.split("."):
        d_ = g.cur
        g.cur = d_.get(k) if isinstance(d_, dict) else None
    v = g.cur; g.cur = d
    return "" if v is None else str(v).lower() if isinstance(v, bool) else str(v)
g.cur = d
print("\x1f".join(g(p) for p in ["thinking.enabled","effort.level","model.display_name","workspace.current_dir","cwd","cost.total_lines_added","cost.total_lines_removed","rate_limits.seven_day.used_percentage","context_window.used_percentage","cost.total_duration_ms"]), end="")
' 2>/dev/null)"
fi
IFS=$'\x1f' read -r THINK EFFORT MODEL CWD CWD2 LINES REMOVED RATE7 CTX DUR <<< "$FIELDS"
CWD="${CWD:-$CWD2}"

dur_human() {
  local total=$(( ${1%%.*} / 1000 )) h m s
  if [ "$total" -lt 60 ]; then printf '%ds' "$total"; return; fi
  m=$((total/60)); s=$((total%60))
  if [ "$m" -lt 60 ]; then
    if [ "$s" -gt 0 ]; then printf '%dm %ds' "$m" "$s"; else printf '%dm' "$m"; fi
    return
  fi
  h=$((m/60)); m=$((m%60))
  if [ "$m" -gt 0 ]; then printf '%dh %dm' "$h" "$m"; else printf '%dh' "$h"; fi
}

# Branch and dirty flag from a single git call. fsmonitor is disabled so an
# untrusted repo config cannot run code; --no-optional-locks avoids lock
# contention with the user's own git commands.
BRANCH="" DIRTY=0
if [ -n "$CWD" ] && command -v git >/dev/null 2>&1; then
  GIT="$(git -c core.fsmonitor=false --no-optional-locks -C "$CWD" status --porcelain -b 2>/dev/null)" || GIT=""
  if [ -n "$GIT" ]; then
    BRANCH="${GIT%%$'\n'*}"; BRANCH="${BRANCH#\#\# }"
    BRANCH="${BRANCH#No commits yet on }"; BRANCH="${BRANCH%%...*}"; BRANCH="${BRANCH%% *}"
    case "$GIT" in *$'\n'*) DIRTY=1 ;; esac
  fi
fi

# Added/removed lines of tracked changes vs HEAD (staged + unstaged); binary files count as 0.
ADD=0 DEL=0
if [ -n "$BRANCH" ]; then
  read -r ADD DEL < <(git -c core.fsmonitor=false --no-optional-locks -C "$CWD" diff HEAD --numstat 2>/dev/null \
    | awk '{a+=$1; d+=$2} END {print a+0, d+0}')
fi

C() { printf '\033[%sm%b\033[0m' "$1" "$2"; }

# Chunks joined by " | "; empty chunks (e.g. no rate limits) are skipped.
OUT=""
add() { # $1 style, $2 text
  [ -z "$2" ] && return
  [ -n "$OUT" ] && OUT+="$(C '38;2;86;95;137' ' | ')"
  OUT+="$(C "$1" "$2")"
}
MODEL_TXT=" $MODEL"; [ "$THINK" = true ] && [ -n "$EFFORT" ] && MODEL_TXT="$MODEL_TXT ($EFFORT)"
MARK=✓; [ "$DIRTY" = 1 ] && MARK=✗
GIT_TXT="$MARK"; [ -n "$BRANCH" ] && GIT_TXT+="  $BRANCH"; [ -n "$BRANCH" ] && GIT_TXT+=" $(C '38;2;158;206;106' "+$ADD")\033[38;2;224;175;104m $(C '38;2;247;118;142' "-$DEL")"

add '38;2;187;154;247' "$MODEL_TXT"
[ -n "$CWD" ] && add '38;2;122;162;247' " ${CWD##*/}"
add '38;2;224;175;104' "$GIT_TXT"
[ -n "$RATE7" ] && add '38;2;255;158;100' " 7d ${RATE7}%"
[ -n "$CTX" ] && add '38;2;125;207;255' " ${CTX}%"
add '38;2;86;95;137' " $(dur_human "${DUR:-0}")"
printf '%s' "$OUT"
exit 0
