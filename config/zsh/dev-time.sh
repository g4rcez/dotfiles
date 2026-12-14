# zsh functions for `dev time`. See bin/dev and `dev` in alias.sh.

# Runs "$@" once and sets `reply` to: wall_us user_us sys_us max_rss_kb. Returns the command status.
# Arguments: report file, then 1 to discard the command's stdout (repeated runs), then the command.
# The command's stderr stays on the terminal; only the `time` report goes to the file.
_dev_time_run() {
    local tf=$1 quiet=$2 rc
    shift 2
    local TIMEFMT='%uE %uU %uS %M'
    # fd 3 keeps the real stderr for the command; open it before fd 2 goes to the report file.
    # zsh prints a `time` report only for forked processes. `command` forces an external program (a
    # builtin gets no report); a shell function runs in a subshell, which adds about 1 ms of fork cost.
    if (($+functions[$1])); then
        if ((quiet)); then
            { time ( "$@" >/dev/null 2>&3 ) } 3>&2 2>"$tf"
        else
            { time ( "$@" 2>&3 ) } 3>&2 2>"$tf"
        fi
    elif ((quiet)); then
        { time command "$@" >/dev/null 2>&3 } 3>&2 2>"$tf"
    else
        { time command "$@" 2>&3 } 3>&2 2>"$tf"
    fi
    rc=$?
    # %uE, %uU and %uS print microseconds with a "us" suffix.
    reply=(${${=$(<"$tf")}%us})
    return $rc
}

_dev_time_ms() {
    printf '%9.2f ms  (%.3f s)' $(($1 / 1000.)) $(($1 / 1000000.))
}

# Shared by bin/dev and the `dev` function in alias.sh, so that `dev time` can also run shell
# functions such as `n`. A bin/ script cannot see the functions of the interactive shell.
# Like `time`, with ms and s, CPU use, peak memory and exit status. -n repeats the command and
# reports mean, standard deviation, median, min and max; -w adds warmup runs that are not counted.
# The report goes to stderr, so the command's stdout stays pipeable. Repeated runs discard stdout,
# and the first failing run stops the benchmark.
dev_time() {
    emulate -L zsh
    zmodload zsh/mathfunc
    local -a runs warmup
    zparseopts -D -- n:=runs w:=warmup || return 2
    [[ "${1-}" == -- ]] && shift
    if (($# == 0)) || [[ "${runs[2]:-1}" != <1-> || "${warmup[2]:-0}" != <0-> ]]; then
        print -u2 -r -- "Usage: dev time [-n runs] [-w warmup] [--] <command> [args]"
        return 2
    fi

    # A report-less failure would hide behind zsh's own error text, so reject a missing command first.
    local found=0
    if [[ "$1" == */* ]]; then
        [[ -x "$1" ]] && found=1
    else
        (($+commands[$1] || $+functions[$1])) && found=1
    fi
    if ((!found)); then
        print -u2 -r -- "dev time: command not found: $1"
        return 127
    fi

    local -i count=${runs[2]:-1} skip=${warmup[2]:-0} i rc=0
    local -i quiet=$((count > 1 || skip > 0))
    local -a walls users syss rss
    local tf
    tf="$(mktemp)" || return 1
    {
        for ((i = 1; i <= skip + count; i++)); do
            _dev_time_run "$tf" $quiet "$@"
            rc=$?
            if ((rc != 0 && quiet)); then
                print -u2 -r -- "dev time: run $i exited with status $rc"
                return $rc
            fi
            ((i > skip)) || continue
            walls+=($reply[1]) users+=($reply[2]) syss+=($reply[3]) rss+=($reply[4])
        done
    } always {
        rm -f -- "$tf"
    }

    local -F mean var=0 median user sys peak
    local w
    local -a sorted=(${(on)walls})
    ((mean = (${(j:+:)walls}) / count, user = (${(j:+:)users}) / count, sys = (${(j:+:)syss}) / count))
    local -a by_size=(${(On)rss})
    ((peak = by_size[1] / 1024.))
    ((median = count % 2 ? sorted[(count + 1) / 2] : (sorted[count / 2] + sorted[count / 2 + 1]) / 2.))
    for w in $walls; do ((var += (w - mean) ** 2)); done

    {
        print -r -- "\$ ${(j: :)${(q-)@}}"
        if ((count == 1)); then
            print -r -- "  real    $(_dev_time_ms $walls[1])"
            print -r -- "  user    $(_dev_time_ms $user)"
            print -r -- "  sys     $(_dev_time_ms $sys)"
        else
            print -r -- "  runs    $count${skip:+ (+$skip warmup)}"
            print -r -- "  mean    $(_dev_time_ms $mean)  ± $(printf '%.2f ms' $((sqrt(var / (count - 1)) / 1000.)))"
            print -r -- "  median  $(_dev_time_ms $median)"
            print -r -- "  min     $(_dev_time_ms $sorted[1])"
            print -r -- "  max     $(_dev_time_ms $sorted[-1])"
            print -r -- "  user    $(_dev_time_ms $user)  (mean)"
            print -r -- "  sys     $(_dev_time_ms $sys)  (mean)"
        fi
        printf '  cpu     %.0f%%\n' $(((user + sys) * 100 / mean))
        printf '  memory  %.1f MB peak\n' $peak
        ((count == 1)) && print -r -- "  exit    $rc"
    } >&2
    return $rc
}
