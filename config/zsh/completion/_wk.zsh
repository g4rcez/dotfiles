# All local branches and the branches of origin.
_wk_branches() {
    local -a branches
    branches=(${(f)"$(git for-each-ref --format='%(refname)' refs/heads refs/remotes/origin 2>/dev/null |
        sed -e 's|^refs/heads/||' -e 's|^refs/remotes/origin/||' | grep -vx HEAD | sort -u)"})
    _describe -t branches 'branch' branches
}

# Branches that have a worktree.
_wk_worktrees() {
    local -a names
    names=(${(f)"$(git worktree list --porcelain 2>/dev/null | sed -n 's|^branch refs/heads/||p')"})
    _describe -t worktrees 'worktree' names
}

# The same without the main worktree, which cannot be removed.
_wk_linked() {
    local -a names
    names=(${(f)"$(git worktree list --porcelain 2>/dev/null |
        sed -n -e '1,/^$/d' -e 's|^branch refs/heads/||p')"})
    _describe -t worktrees 'worktree' names
}

_wk() {
    local curcontext="$curcontext" state line
    local -a commands help
    commands=(
        'pick:fzf picker'
        'list:list worktrees'
        'all:list linked worktrees of all repositories under a path'
        'new:create a worktree'
        'switch:go to a worktree'
        'path:print the path of a worktree'
        'open:open a worktree in a Rex tab'
        'remove:remove worktrees and merged branches'
        'merge:rebase, fast-forward and clean up'
        'prune:remove merged worktrees'
        'help:show help'
    )
    help=('(- *)'{-h,--help}'[show help]')

    _arguments -C $help '1:command:->command' '*::argument:->argument' && return

    if [[ $state == command ]]; then
        _describe -t commands 'command' commands
        return
    fi
    case $words[1] in
    pick) _arguments $help ;;
    list | ls) _arguments $help '--json[print JSON]' ;;
    all) _arguments $help '1:directory:_files -/' ;;
    new | add | create)
        _arguments $help \
            '--base=[start point of the new branch]:ref:_wk_branches' \
            '--open[open a Rex tab]' \
            '--no-copy[do not copy ignored files]' \
            '1:branch:_wk_branches'
        ;;
    switch | sw | cd)
        # With --create, a branch without a worktree is a valid name.
        local names=_wk_worktrees
        ((${words[(I)-c|--create]})) && names=_wk_branches
        _arguments $help \
            '(-c --create)'{-c,--create}'[create the worktree when missing]' \
            "1:worktree:$names"
        ;;
    path | open) _arguments $help '1:worktree:_wk_worktrees' ;;
    remove | rm)
        _arguments $help \
            '(-f --force)'{-f,--force}'[discard changes and delete the branch]' \
            '--keep-branch[never delete the branch]' \
            '*:worktree:_wk_linked'
        ;;
    merge)
        _arguments $help \
            '--into=[target branch]:branch:_wk_branches' \
            '--keep[keep the worktree and the branch]' \
            '1:worktree:_wk_linked'
        ;;
    prune)
        _arguments $help \
            '(-y --yes)'{-y,--yes}'[do not ask]' \
            '(-n --dry-run)'{-n,--dry-run}'[only list candidates]'
        ;;
    help) _describe -t commands 'command' commands ;;
    esac
}
compdef _wk wk
