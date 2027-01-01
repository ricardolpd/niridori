# zsh completions for config.sh, install.sh and the nd- commands.
# Loaded by omarchy-lite.sh, and only once zsh's completion system is there.

# The flags come from the help at the top of config.sh, so new ones show up by themselves
_nd_config_flags() { # _nd_config_flags CONFIG.SH: fills the array $flags
  local line
  flags=()
  while IFS= read -r line; do
    [[ $line == '#'* ]] || break
    if [[ $line =~ '^# \./config\.sh (--[a-z-]+) +(.+)$' ]]; then flags+=("$match[1]:$match[2]"); fi
  done < "$1"
}

_nd_config() {
  local script=${(Q)words[1]} flags match mbegin mend
  script=${script/#\~/$HOME}; script=${script:h}/config.sh
  # Other projects have a config.sh or install.sh too
  if ! grep -qs omarchy-lite "$script"; then _default; return; fi
  if (( CURRENT == 2 )); then
    _nd_config_flags "$script"
    _describe -o flag flags
  elif [[ $words[2] == --zen-setup ]]; then
    shift words; (( CURRENT-- )); _nd_zen
  fi
}

_nd_zen() {
  _arguments '--dry-run[only show what it would add]' '--profile[use this Zen profile]:profile folder:_directories'
}

_nd_theme() {
  (( CURRENT == 2 )) || return
  local -a cmds=('next:the next theme' 'list:list the themes' 'current:show the current theme') names=(${(f)"$(nd-theme list 2>/dev/null)"})
  _describe -t commands command cmds
  _describe -t themes theme names
}

_nd_keys() {
  (( CURRENT == 2 )) || return
  local -a cmds=('list:list their names') names=(${(f)"$(nd-keys list 2>/dev/null)"})
  _describe -t commands command cmds
  _describe -t cheatsheets cheatsheet names
}

_nd_wall() {
  (( CURRENT == 2 )) || return
  local -a cmds=('next:the next wallpaper for this theme' "all:pick from every theme's" "get:download Omarchy's wallpapers (170 MB)")
  _describe -t commands command cmds
  _files -g '*.(jpg|jpeg|png|webp|JPG|JPEG|PNG)(-.)'
}

_nd_webapp() {
  local -a cmds=('open:open a URL in its own window' 'add:add a name and URL to the launcher' 'remove:remove one' 'list:list yours') names
  if (( CURRENT == 2 )); then _describe -t commands command cmds
  elif (( CURRENT == 3 )) && [[ $words[2] == remove ]]; then
    names=(${(f)"$(nd-webapp list 2>/dev/null)"}); names=(${names//:/\\:})
    _describe -t webapps 'web app' names
  fi
}

_nd_app() {
  (( CURRENT == 2 )) || return
  local d; local -a names
  for d in "${XDG_DATA_HOME:-$HOME/.local/share}" "$HOME/.local/share/flatpak/exports/share" /var/lib/flatpak/exports/share ${(s.:.)${XDG_DATA_DIRS:-/usr/local/share:/usr/share}}; do
    names+=("$d"/applications/*.desktop(N:t:r))
  done
  names=(${(uL)names##*.}) # com.mitchellh.ghostty is just ghostty
  _describe -t apps app names
}

compdef _nd_config config.sh install.sh
compdef _nd_zen nd-zen
compdef _nd_theme nd-theme
compdef _nd_keys nd-keys
compdef _nd_wall nd-wall
compdef _nd_webapp nd-webapp
compdef _nd_app nd-app
compdef _directories nd-git nd-project
