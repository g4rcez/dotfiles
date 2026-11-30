_dots() {
  if (( CURRENT == 2 )); then
    local -a cmds=(
      'init:initialize a new dotfiles.config.ts'
      'validate:validate the configuration'
      'status:show current dotfiles status'
      'apply:apply the configuration'
      'diff:preview changes before applying'
      'profile:set active profile and apply'
      'profiles:list available profiles'
      'config:move a ~/.config folder into the dotfiles'
    )
    _describe 'command' cmds
  elif [[ $words[2] == config ]] && (( CURRENT == 3 )); then
    # The (/) qualifier skips symlinks, so folders already linked do not show.
    local -a dirs=("$HOME"/.config/*(N/:t))
    compadd -a dirs
  else
    _files
  fi
}

compdef _dots dots
