#!/usr/bin/env bash
# ./config.sh              install for your user (no sudo, no system files)
# ./config.sh --replace-config  same, but overwrite your live copies of config/ with this folder's
# ./config.sh --cheatsheets  only update the cheatsheets, and the wallpapers that show them
# ./config.sh --zen-setup  add spaces, containers and link rules to Zen (close Zen first)
# ./config.sh --vscode-setup  let VS Code follow the theme
# ./config.sh --uninstall  put everything back
set -euo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
share="${XDG_DATA_HOME:-$HOME/.local/share}"
data="$share/omarchy-lite"
conf="${XDG_CONFIG_HOME:-$HOME/.config}"
state="${XDG_STATE_HOME:-$HOME/.local/state}/omarchy-lite"
bin="$HOME/.local/bin"
niri="$conf/niri/config.kdl"
dms="$conf/dms/settings.json"
inc='include "omarchy-lite.kdl"'
src='[ -f "${XDG_DATA_HOME:-$HOME/.local/share}/omarchy-lite/shell/omarchy-lite.sh" ] && . "${XDG_DATA_HOME:-$HOME/.local/share}/omarchy-lite/shell/omarchy-lite.sh" # omarchy-lite'
cmds=(nd-theme nd-app nd-webapp nd-wall nd-keys nd-git nd-zen nd-project)

session="${XDG_STATE_HOME:-$HOME/.local/state}/dms/session.json"

# Power settings for DMS, when plugged in, in seconds: screen off, then lock, then suspend
power='{"acMonitorTimeout":60,"acLockTimeout":300,"acSuspendTimeout":600,"lockBeforeSuspend":true}'

# The dock's pinned apps, as JSON: the ones you have installed, then DMS's system monitor
dock_pins() {
  local app dir dirs pins=()
  IFS=: read -ra dirs <<< "$share:${XDG_DATA_DIRS:-/usr/local/share:/usr/share}"
  for app in org.gnome.Nautilus com.mitchellh.ghostty zen com.microsoft.VSCode; do
    for dir in "${dirs[@]}"; do
      if [[ -f "$dir/applications/$app.desktop" ]]; then pins+=("$app"); break; fi
    done
  done
  jq -nc '$ARGS.positional' --args "${pins[@]}" dms_sysmon
}

# Edits in place, so symlinked dotfiles stay symlinks
drop_line() { [[ -f "$1" ]] || return 0; local t; t=$(grep -vF -- "$2" "$1" || true); printf '%s\n' "$t" > "$1"; }

if [[ "${1:-}" == --uninstall ]]; then
  command -v jq >/dev/null || { echo "Uninstalling needs jq" >&2; exit 1; }
  drop_line "$niri" "$inc"
  drop_line "$HOME/.zshrc" '# omarchy-lite'
  drop_line "$HOME/.bashrc" '# omarchy-lite'
  if [[ -f "$dms" ]] && [[ $(jq -r '.customThemeFile // ""' "$dms") == *omarchy-lite-theme.json ]]; then
    # Power settings go back too, unless you changed them
    if [[ -f "$data/power-added" ]]; then
      new=$(jq --argjson p "$power" 'if . + $p == . then delpaths([$p | keys[] | [.]]) else . end' "$dms"); printf '%s\n' "$new" > "$dms"
    fi
    old='{}'; if [[ -f "$data/dms-before.json" ]]; then old=$(cat "$data/dms-before.json"); fi
    new=$(jq --argjson o "$old" 'del(.currentThemeName,.customThemeFile,.currentThemeCategory) + $o' "$dms"); printf '%s\n' "$new" > "$dms"
  fi
  # The dock goes back to DMS's own pins, unless you changed it
  if [[ -s "$session" ]] && jq -e --argjson p "$(dock_pins)" '.dockPins == {dock: $p}' "$session" >/dev/null; then
    new=$(jq 'del(.dockPins)' "$session")
    if [[ "$new" == '{}' ]]; then rm -f "$session"; else printf '%s\n' "$new" > "$session"; fi
  fi
  rm -f "${conf:?}/niri/omarchy-lite.kdl" "${conf:?}/dms/omarchy-lite-theme.json" "${conf:?}/ghostty/themes/omarchy-lite" "${conf:?}/environment.d/10-omarchy-lite.conf"
  for f in "$here"/config/dms/cheatsheets/*.json; do rm -f "${conf:?}/dms/cheatsheets/$(basename "$f")"; done
  rmdir "$conf/dms/cheatsheets" 2>/dev/null || true
  if cmp -s "$here/config/tmux/tmux.conf" "$conf/tmux/tmux.conf"; then rm -f "${conf:?}/tmux/tmux.conf"; rmdir "$conf/tmux" 2>/dev/null || true; fi
  if cmp -s "$here/config/lazygit/config.yml" "$conf/lazygit/config.yml"; then rm -f "${conf:?}/lazygit/config.yml"; rmdir "$conf/lazygit" 2>/dev/null || true; fi
  for c in "${cmds[@]}"; do rm -f "${bin:?}/${c:?}" "${bin:?}/ol-${c#nd-}"; done
  rm -f "${share:?}/applications/"{nd,ol}-webapp-*.desktop
  rm -f "${data:?}/themes/"*.json "${data:?}/icons/"*.png "${data:?}/shell/omarchy-lite.sh" "${data:?}/shell/completions.zsh" "${data:?}/shell/starship.toml" "${data:?}/dms-before.json" "${data:?}/power-added" "${data:?}/LICENSE" "${data:?}/cheatsheets.py" "${state:?}/theme" "${state:?}/wall" "${state:?}/walls/"*
  rmdir "$data/themes" "$data/icons" "$data/shell" "$data" "$state/walls" "$state" 2>/dev/null || true
  echo "Removed. Your own settings are still in niri/omarchy-lite-personal.kdl and the omarchy-lite folder in $conf, and your wallpapers in Pictures/omarchy-wallpapers. If your Ghostty config has 'theme = omarchy-lite', take that line out."
  exit
fi
# Copies config/$1 into ~/.config. Your edited copy is kept unless --replace-config or --cheatsheets
replace=0; replaced=0
put_config() {
  local from="$here/config/$1" to="$conf/$1"
  if [[ ! -f "$to" ]]; then mkdir -p "$(dirname "$to")"; cp "$from" "$to"
  elif cmp -s "$from" "$to"; then :
  elif (( replace )); then
    cp "$to" "$to.bak"; cp "$from" "$to"; replaced=1
    echo "Replaced $1 (old one saved as $(basename "$to").bak)"
  else
    local flag=--replace-config; if [[ "$1" == dms/cheatsheets/* ]]; then flag=--cheatsheets; fi
    echo "Keeping your existing $1. To use this folder's: ./config.sh $flag"
  fi
}

# DMS cheatsheets, shown with: dms ipc call keybinds toggle NAME
put_cheatsheets() { local f; for f in "$here"/config/dms/cheatsheets/*.json; do put_config "dms/cheatsheets/$(basename "$f")"; done; }

if [[ "${1:-}" == --cheatsheets && $# -eq 1 ]]; then
  replace=1; put_cheatsheets
  # The wallpapers that show the desktop one
  pics="$(xdg-user-dir PICTURES 2>/dev/null || echo "$HOME/Pictures")/omarchy-wallpapers"
  for f in "$here"/wallpapers/*/*-cheatsheet.*; do
    to="$pics/$(basename "$(dirname "$f")")"; mkdir -p "$to"; cp "$f" "$to/"
  done
  echo "Cheatsheets are up to date. Press Super+/ to see them."
  exit
fi
if [[ "${1:-}" == --zen-setup ]]; then
  shift; zen="$conf/omarchy-lite/zen.json"
  if [[ ! -e "$zen" ]]; then
    mkdir -p "$conf/omarchy-lite"; cp "$here/config/zen/zen.example.json" "$zen"
    echo "Created $zen. Edit it and run this again to add your own."
  fi
  exec "$here/bin/nd-zen" "$@"
fi
if [[ "${1:-}" == --vscode-setup ]]; then
  command -v code >/dev/null || { echo "VS Code isn't installed (no 'code' command)" >&2; exit 1; }
  now=$("$bin/nd-theme" current 2>/dev/null || true)
  [[ -n "$now" ]] || { echo "Run ./config.sh first" >&2; exit 1; }
  code --install-extension DankLinux.dms-theme
  bg=$(jq -r '.[.mode].background' "$data/themes/$now.json")
  has_colours() { grep -qs "\"editor.background\": \"$bg\"" "$HOME"/.vscode/extensions/danklinux.dms-theme-*/themes/dankshell-default.json; }
  if ! has_colours; then
    # DMS only writes the colours when the theme changes
    echo "Your desktop will change colour for a moment"
    other=gruvbox; if [[ "$now" == gruvbox ]]; then other=tokyo-night; fi
    "$bin/nd-theme" "$other" >/dev/null; sleep 3
    "$bin/nd-theme" "$now" >/dev/null; sleep 3
    has_colours || echo "DMS hasn't written the colours yet. Once you're logged in to niri, switch theme once."
  fi
  echo "In VS Code, press Ctrl+K Ctrl+T and choose 'Dynamic Base16 DankShell'. You only do this once."
  exit
fi
if [[ "${1:-}" == --replace-config ]]; then replace=1; shift; fi
[[ $# -eq 0 ]] || { sed -n '2,7s/^# //p' "$0"; exit 1; }

missing=(); for c in niri dms jq fzf ghostty; do command -v "$c" >/dev/null || missing+=("$c"); done
if (( ${#missing[@]} )); then echo "Install these first: ${missing[*]} (./install.sh does it for you)" >&2; exit 1; fi
if [[ ! -f "$niri" ]]; then
  echo "No niri config yet. Run 'dms setup', choose niri and ghostty, then run this again." >&2; exit 1
fi

mkdir -p "$data" "$bin" "$conf/dms"
cp -r "$here/themes" "$here/shell" "$here/LICENSE" "$here/tools/cheatsheets.py" "$data/"
pics="$(xdg-user-dir PICTURES 2>/dev/null || echo "$HOME/Pictures")"
mkdir -p "$pics/omarchy-wallpapers"; cp -r "$here/wallpapers/." "$pics/omarchy-wallpapers/"
for c in "${cmds[@]}"; do install -m755 "$here/bin/$c" "$bin/$c"; done

# The commands used to start with ol-. Your own shortcuts and web apps move to the new names too
old='\bol-(theme|app|webapp|wall|keys|git|zen)\b'
for f in "$conf"/niri/omarchy-lite{,-personal}.kdl "$conf"/dms/cheatsheets/*.json "$share"/applications/ol-webapp-*.desktop; do
  if [[ -f "$f" ]] && grep -qE "$old" "$f"; then
    sed -i --follow-symlinks -E "s/$old/nd-\1/g" "$f"; echo "Renamed ol- commands to nd- in $(basename "$f")"
  fi
done
for f in "$share"/applications/ol-webapp-*.desktop; do if [[ -f "$f" ]]; then mv "$f" "${f/ol-webapp-/nd-webapp-}"; fi; done
for c in "${cmds[@]}"; do rm -f "${bin:?}/ol-${c#nd-}"; done

# niri: one include line at the end, taken out again if niri rejects the result
kdl="$conf/niri/omarchy-lite.kdl"
put_config niri/omarchy-lite.kdl
# Personal shortcuts: created once, then left alone, even by --replace-config
mine="$conf/niri/omarchy-lite-personal.kdl"
if [[ ! -e "$mine" ]]; then
  cp "$here/config/niri/omarchy-lite-personal.example.kdl" "$mine"; echo "Your own shortcuts go in $mine"
fi
if ! grep -qF "$inc" "$niri"; then
  cp "$niri" "$niri.before-omarchy-lite"
  printf '\n%s\n' "$inc" >> "$niri"
fi
if ! niri validate -c "$niri"; then
  if (( replaced )); then
    cp "$kdl.bak" "$kdl"
    if niri validate -c "$niri" >/dev/null 2>&1; then
      echo "niri didn't accept this folder's omarchy-lite.kdl, so I put your old one back." >&2; exit 1
    fi
  fi
  drop_line "$niri" "$inc"
  echo "niri didn't accept the shortcuts, so I took them out again. The rest of your config is unchanged." >&2; exit 1
fi

# Makes the DMS launcher open terminal apps in Ghostty, not XTerm
put_config environment.d/10-omarchy-lite.conf

put_cheatsheets

# tmux that works with nvim (the same file as riftdori's, on the Mac). A ~/.tmux.conf would win over it
put_config tmux/tmux.conf
if [[ -f "$HOME/.tmux.conf" ]]; then echo "You have a ~/.tmux.conf, which tmux reads instead of ~/.config/tmux/tmux.conf"; fi

# lazygit: whole-file diffs, coloured by delta. Only if you have no settings yet, as lazygit edits this file itself
lg="$conf/lazygit/config.yml"
if [[ ! -s "$lg" ]]; then mkdir -p "$conf/lazygit"; cp "$here/config/lazygit/config.yml" "$lg"; fi

# DMS: point it at the theme file that nd-theme writes
"$bin/nd-theme" "$(cat "$state/theme" 2>/dev/null || echo tokyo-night)"
[[ -s "$dms" ]] || echo '{}' > "$dms"
if [[ $(jq -r '.customThemeFile // ""' "$dms") != *omarchy-lite-theme.json ]]; then
  first=1; if [[ -f "$data/dms-before.json" ]]; then first=0; fi
  jq 'with_entries(select(.key|IN("currentThemeName","customThemeFile","currentThemeCategory")))' "$dms" > "$data/dms-before.json"
  # Only on the first install, and only if you haven't set any of them yourself
  if (( first )) && jq -e --argjson p "$power" '[has($p | keys[])] | any | not' "$dms" >/dev/null; then
    new=$(jq --argjson p "$power" '. + $p' "$dms"); printf '%s\n' "$new" > "$dms"; touch "$data/power-added"
  fi
  new=$(jq --arg f "$conf/dms/omarchy-lite-theme.json" '.currentThemeName="custom" | .currentThemeCategory="custom" | .customThemeFile=$f' "$dms")
  printf '%s\n' "$new" > "$dms"
fi

# Dock: our pinned apps, only if you haven't changed yours
if [[ ! -s "$session" ]] || jq -e 'has("dockPins") | not' "$session" >/dev/null; then
  mkdir -p "$(dirname "$session")"; [[ -s "$session" ]] || echo '{}' > "$session"
  new=$(jq --argjson p "$(dock_pins)" '.dockPins = {dock: $p}' "$session"); printf '%s\n' "$new" > "$session"
fi

# First wallpaper, for when DMS isn't running yet and nd-theme can't set it
if [[ $(jq -r '.wallpaperPath // ""' "$session") == "" ]]; then
  w=$("$bin/nd-wall" first)
  if [[ -f "$w" ]]; then new=$(jq --arg w "$w" '.wallpaperPath = $w' "$session"); printf '%s\n' "$new" > "$session"; fi
fi

for rc in "$HOME/.zshrc" "$HOME/.bashrc"; do
  if [[ -f "$rc" ]] && ! grep -qF '# omarchy-lite' "$rc"; then printf '\n%s\n' "$src" >> "$rc"; fi
done
# Where nd-git looks for repos: asked once, and only when there is someone to answer
projects="$conf/omarchy-lite/projects-dir"
if [[ ! -e "$projects" && -t 0 ]]; then
  def=$HOME; if [[ -d "$HOME/source" ]]; then def=$HOME/source; fi
  while :; do
    read -erp "Which folder are your git projects in? [$def] " dir || dir=
    dir=${dir:-$def}; dir=${dir/#\~/$HOME}
    if dir=$(cd "$dir" 2>/dev/null && pwd); then break; fi
    echo "That folder doesn't exist. Try again, or press Enter for $def"
  done
  mkdir -p "$conf/omarchy-lite"; printf '%s\n' "$dir" > "$projects"
  echo "Saved in $projects. Edit that file to change it."
fi
echo "Done. Log out, pick Niri on the login screen, and press Super+Shift+/ to see every shortcut."
