#!/usr/bin/env bash
# Runs ./config.sh and the nd- commands in a throwaway home folder.
# dms and systemctl are fakes, and nothing from your session is passed in, so your desktop isn't touched.
set -uo pipefail
repo=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
. "$repo/tests/lib.sh"
T=$(mktemp -d "${TMPDIR:-/tmp}/nd-test.XXXXXX"); trap 'rm -rf -- "${T:?}"' EXIT
H=$T/home; C=$H/.config; fake=$T/fake
mkdir -p "$fake" "$C/niri" "$C/dms" "$C/ghostty" "$H/Pictures"

for c in dms systemctl code; do printf '#!/bin/sh\necho "%s $*" >> "%s/calls"\n' "$c" "$T" > "$fake/$c"; done
# This one also remembers its wallpaper, once there is a file to keep it in
cat >> "$fake/dms" <<EOF
[ -e "$T/dms-wall" ] || exit 0
case "\$3 \$4" in "wallpaper get") cat "$T/dms-wall" ;; "wallpaper set") echo "\$5" > "$T/dms-wall" ;;
  "wallpaper folders") cat "$T/dms-folders" 2>/dev/null ;; "wallpaper folderAdd") echo "\$5" >> "$T/dms-folders" ;;
  "wallpaper folderRemove") grep -vxF -- "\$5" "$T/dms-folders" > "$T/f"; mv "$T/f" "$T/dms-folders" ;; esac
EOF
# config.sh only needs these to exist
for c in ghostty fzf; do has "$c" || printf '#!/bin/sh\n' > "$fake/$c"; done
echo "== config.sh in a throwaway home"
has niri || { skip "real niri validation (not installed)"; printf '#!/bin/sh\n' > "$fake/niri"; }
chmod +x "$fake"/*

run() { (cd "$repo" && env -i HOME="$H" XDG_DATA_DIRS="$T/share" USER=tester LANG=C.UTF-8 TERM=dumb PATH="$fake:/usr/local/bin:/usr/bin:/bin" "$@" </dev/null); }
snapshot() { (cd "$H" && find . -type f ! -path './Pictures/*' -exec sha256sum {} + | sort -k2); }

# Two of the dock's apps are installed
mkdir -p "$T/share/applications"; touch "$T/share/applications/"{com.mitchellh.ghostty,zen}.desktop

# A home that is already in use
echo 'XDG_PICTURES_DIR="$HOME/Pictures"' > "$C/user-dirs.dirs"
echo 'binds {}' > "$C/niri/config.kdl"
echo '{"currentThemeName":"blue","fontScale":1.25}' > "$C/dms/settings.json"
echo 'font-size = 12' > "$C/ghostty/config"
echo 'alias mine=true' > "$H/.zshrc"; echo 'alias mine=true' > "$H/.bashrc"
cp -r "$H" "$T/before"

check "installs" run ./config.sh
check "niri config includes ours" grep -qF 'include "omarchy-lite.kdl"' "$C/niri/config.kdl"
check "DMS uses our theme" jq -e '.currentThemeName == "custom" and .fontScale == 1.25' "$C/dms/settings.json"
check "power settings are set" jq -e '.acMonitorTimeout == 60 and .acLockTimeout == 300 and .acSuspendTimeout == 600 and .lockBeforeSuspend' "$C/dms/settings.json"
S=$H/.local/state/dms/session.json
check "the dock pins the apps that are installed" jq -e '.dockPins.dock == ["com.mitchellh.ghostty","zen","dms_sysmon"]' "$S"
check "DMS starts with the theme's wallpaper" jq -e '.wallpaperPath | endswith("/tokyo-night/1-plain-cheatsheet.png")' "$S"
check "commands are installed" test -x "$H/.local/bin/nd-theme" -a -x "$H/.local/bin/nd-zen"
check "shell files load ours" grep -q '# omarchy-lite' "$H/.zshrc" "$H/.bashrc"
gen=/usr/lib/systemd/user-environment-generators/30-systemd-environment-d-generator
if [[ -x $gen ]]; then
  terminal() { [[ "$(run env "${@:2}" "$gen" | sed -n 's/^TERMINAL=//p')" == "$1" ]]; }
  check "launcher terminal is Ghostty" terminal ghostty
  check "a TERMINAL you set yourself is kept" terminal kitty TERMINAL=kitty
else skip "launcher terminal (no systemd)"; fi

pager() { # pager SHELL EXPECTED [VAR=VALUE]: what MANPAGER is once our shell file is loaded
  # Without the system's own startup files: Ubuntu's zsh one leaves a cache in the home folder
  local got norc=--norc; if [[ "$1" == zsh ]]; then norc=-f; fi
  got=$(run env "${@:3}" ND_PROMPT=0 "$1" "$norc" -ic ". '$repo/shell/omarchy-lite.sh'; printf '\nMP=%s\n' \"\$MANPAGER\"" 2>/dev/null | grep -a '^MP=')
  [[ "$got" == "MP="$2 ]] || { echo "got: $got"; return 1; }
}
has bat || has batcat || printf '#!/bin/sh\n' > "$fake/bat"
has col || printf '#!/bin/sh\n' > "$fake/col"
chmod +x "$fake"/*
for s in bash zsh; do
  if ! has $s; then skip "man colours in $s (not installed)"; continue; fi
  check "man pages use bat in $s" pager $s '*bat*-l man*'
  check "your own MANPAGER is kept in $s" pager $s 'less' MANPAGER=less
done

if has zsh; then
  completes() { # the flags zsh offers are the ones in config.sh's help
    local got want
    want=$(grep -oE '^# \./config\.sh --[a-z-]+' "$repo/config.sh" | cut -d' ' -f3)
    got=$(run env ND_PROMPT=0 zsh -fic 'autoload -Uz compinit; compinit -u -D; . ~/.local/share/omarchy-lite/shell/omarchy-lite.sh
      [[ $_comps[config.sh] == _nd_config && $_comps[nd-theme] == _nd_theme ]] || exit 1
      _nd_config_flags ./config.sh; for f in $flags; do echo "FLAG ${f%%:*}"; done' 2>/dev/null | sed -n 's/^FLAG //p')
    [[ -n "$want" && "$got" == "$want" ]] || { echo "got: $got"; return 1; }
  }
  check "zsh completes the flags of config.sh" completes
else skip "zsh completions (not installed)"; fi

snapshot > "$T/first"
check "installs again" run ./config.sh
snapshot > "$T/second"
check "a second install changes nothing" diff "$T/first" "$T/second"

echo '// my edit' >> "$C/niri/omarchy-lite.kdl"; echo '// my edit' >> "$C/niri/omarchy-lite-personal.kdl"
run ./config.sh >/dev/null 2>&1
check "keeps your edits" grep -q 'my edit' "$C/niri/omarchy-lite.kdl"
K=$C/dms/cheatsheets; W1=$H/Pictures/omarchy-wallpapers/nord/1-plain-cheatsheet.png
echo '{"title":"my edit"}' > "$K/nvim.json"; echo '{"title":"mine"}' > "$K/mine.json"; rm "$K/tmux.json"; echo old > "$W1"
cp "$C/niri/omarchy-lite.kdl" "$T/kdl"; cp "$C/tmux/tmux.conf" "$T/tmux"; echo '# my edit' >> "$C/tmux/tmux.conf"
check "--cheatsheets runs" run ./config.sh --cheatsheets
check "--cheatsheets updates yours" cmp "$repo/config/dms/cheatsheets/nvim.json" "$K/nvim.json"
check "--cheatsheets adds new ones" test -f "$K/tmux.json"
check "--cheatsheets saves yours as .bak" grep -q 'my edit' "$K/nvim.json.bak"
check "--cheatsheets keeps the ones you made" grep -q mine "$K/mine.json"
check "--cheatsheets updates the wallpapers that show them" cmp "$repo/wallpapers/nord/1-plain-cheatsheet.png" "$W1"
check "--cheatsheets leaves niri alone" cmp "$T/kdl" "$C/niri/omarchy-lite.kdl"
check "--cheatsheets leaves tmux alone" grep -q 'my edit' "$C/tmux/tmux.conf"
mv "$T/tmux" "$C/tmux/tmux.conf"; rm "$K/mine.json" "$K/nvim.json.bak"
check "--replace-config runs" run ./config.sh --replace-config
check "--replace-config puts ours back" cmp "$repo/config/niri/omarchy-lite.kdl" "$C/niri/omarchy-lite.kdl"
check "--replace-config saves yours as .bak" grep -q 'my edit' "$C/niri/omarchy-lite.kdl.bak"
check "--replace-config leaves your own shortcuts alone" grep -q 'my edit' "$C/niri/omarchy-lite-personal.kdl"

each_theme() {
  local f n
  for f in "$repo"/themes/*.json; do
    n=$(basename "$f" .json)
    run "$H/.local/bin/nd-theme" "$n" || return 1
    [[ "$(run "$H/.local/bin/nd-theme" current)" == "$n" ]] || { echo "$n isn't current"; return 1; }
    jq -e . "$C/dms/omarchy-lite-theme.json" >/dev/null || { echo "$n: bad DMS theme"; return 1; }
    [[ $(grep -c '^palette = ' "$C/ghostty/themes/omarchy-lite") == 16 ]] || { echo "$n: bad Ghostty theme"; return 1; }
  done
}
check "every theme can be applied" each_theme
W=$H/Pictures/omarchy-wallpapers; : > "$T/dms-wall"
theme() { run "$H/.local/bin/nd-theme" "$1" >/dev/null; }
wall_is() { [[ "$(cat "$T/dms-wall")" == "$1" ]] || { cat "$T/dms-wall"; return 1; }; }
each_wall() {
  local f n
  for f in "$repo"/themes/*.json; do
    n=$(basename "$f" .json); theme "$n"
    [[ "$(cat "$T/dms-wall")" == "$W/$n/"* ]] || { echo "$n got $(cat "$T/dms-wall")"; return 1; }
  done
}
check "every theme brings its own wallpaper" each_wall
theme sumi-night; run "$H/.local/bin/nd-wall" "$W/sumi-night/4-koi.jpg" >/dev/null; theme nord; theme sumi-night
check "a theme brings back the wallpaper you picked" wall_is "$W/sumi-night/4-koi.jpg"
echo "$W/sumi-night/2-enso.jpg" > "$T/dms-wall"; theme nord; theme sumi-night
check "also if you picked it in DMS" wall_is "$W/sumi-night/2-enso.jpg"
touch "$H/Pictures/mine.jpg"; echo "$H/Pictures/mine.jpg" > "$T/dms-wall"; run ./config.sh >/dev/null 2>&1
check "installing again keeps your wallpaper" wall_is "$H/Pictures/mine.jpg"
echo "$W/sumi-night/4-koi.jpg" > "$T/dms-wall"; theme nord; echo "$W/gruvbox/1-plain-cheatsheet.png" > "$T/dms-wall"; theme gruvbox; theme nord
check "another theme's wallpaper isn't remembered" wall_is "$W/nord/1-plain-cheatsheet.png"
check "DMS's folder list is left alone if it's empty" not test -s "$T/dms-folders"
echo /my/own > "$T/dms-folders"; theme gruvbox; theme gruvbox; theme nord
check "DMS lists this theme's folder next to your own" diff "$T/dms-folders" <(printf '%s\n' /my/own "$W/nord")
printf '#!/bin/sh\ncat > "%s/picker"; exit 130\n' "$T" > "$fake/fzf"; chmod +x "$fake/fzf"
run "$H/.local/bin/nd-wall"
check "nd-wall lists only this theme's wallpapers" diff "$T/picker" <(cd "$W/nord" && ls)
run "$H/.local/bin/nd-wall" all
check "nd-wall all lists every theme's" grep -q '^sumi-night/' "$T/picker"

# nd-wall get, from a small stand-in for Omarchy's repo: a calm picture, a busy one, and a theme we don't have
if has magick && has fc-match; then
  G=$T/pictures; mkdir -p "$G"/{nord,gruvbox,not-ours}
  magick -size 960x540 xc:'#20242c' "$G/nord/1-calm.webp"
  magick -size 960x540 -seed 1 xc:gray +noise Random "$G/gruvbox/1-busy.jpg"; cp "$G/gruvbox/1-busy.jpg" "$G/not-ours/"
  g() { git -C "$G" -c user.name=t -c user.email=t@example.com -c commit.gpgsign=false -c tag.gpgsign=false "$@"; }
  { g init && g add . && g commit -m pictures && g tag "$(grep -oE 'v20[0-9.]+' bin/nd-wall)"; } >/dev/null 2>&1
  printf '[url "file://%s"]\n\tinsteadOf = https://github.com/omacom/omarchy-themes-backgrounds\n' "$G" > "$H/.gitconfig"
  cp "$G/gruvbox/1-busy.jpg" "$G/nord/3-omarchy.jpg"; g add . >/dev/null; g commit -qm logo; g tag -f "$(grep -oE 'v20[0-9.]+' bin/nd-wall)" >/dev/null
  touch "$W/nord/omarchy.png" "$W/nord/my-omarchy.png"
  theme gruvbox; theme nord; echo "$W/nord/1-plain-cheatsheet.png" > "$T/dms-wall"
  check "nd-wall get downloads pictures" run "$H/.local/bin/nd-wall" get
  check "a calm picture gets a version with the shortcuts" test -f "$W/nord/1-calm.jpg" -a -f "$W/nord/1-calm-cheatsheet.jpg"
  check "a busy one doesn't" test -f "$W/gruvbox/1-busy.jpg" -a ! -e "$W/gruvbox/1-busy-cheatsheet.jpg"
  check "pictures with Omarchy's name are left out" test ! -e "$W/nord/3-omarchy.jpg" -a ! -e "$W/nord/omarchy.png"
  check "your own pictures are kept" test -f "$W/nord/my-omarchy.png"; rm -f "$W/nord/my-omarchy.png"
  check "themes we don't have are left out" test ! -e "$W/not-ours"
  check "the current theme moves off its plain cheatsheet" wall_is "$W/nord/1-calm-cheatsheet.jpg"
  theme gruvbox; check "other themes use their picture too" wall_is "$W/gruvbox/1-busy.jpg"
  run "$H/.local/bin/nd-wall" "$W/gruvbox/1-plain-cheatsheet.png" >/dev/null; theme nord; theme gruvbox
  check "you can still pick the plain cheatsheet" wall_is "$W/gruvbox/1-plain-cheatsheet.png"
  rm -f "$H/.gitconfig"
else skip "nd-wall get (needs magick and fc-match)"; fi

# An install from when the commands started with ol-
L=$H/.local; mkdir -p "$L/share/applications"; touch "$L/bin/ol-app" "$L/bin/ol-mine"
echo 'Exec=/x/ol-webapp open https://a.b' > "$L/share/applications/ol-webapp-mail.desktop"
echo 'binds { Mod+F9 { spawn-sh "~/.local/bin/ol-app zen"; }; }' > "$C/niri/omarchy-lite-personal.kdl"
check "updates an install with the old ol- names" run ./config.sh
check "your own shortcuts use the new names" grep -q 'bin/nd-app zen' "$C/niri/omarchy-lite-personal.kdl"
check "so do your web apps" grep -q '/nd-webapp open' "$L/share/applications/nd-webapp-mail.desktop"
check "the old commands are gone, and nothing else" test ! -e "$L/bin/ol-app" -a ! -e "$L/share/applications/ol-webapp-mail.desktop" -a -e "$L/bin/ol-mine"
rm "$L/bin/ol-mine"

# Pins you chose yourself, next to another DMS setting
cp "$S" "$T/session"; echo '{"dockPins":{"dock":["mine"]},"wallpaperPath":"/x.jpg"}' > "$S"; cp "$S" "$T/mine"
run ./config.sh >/dev/null 2>&1
check "your own dock pins are kept" cmp "$T/mine" "$S"
echo '{"wallpaperPath":"/x.jpg"}' > "$S"; run ./config.sh >/dev/null 2>&1
check "adding the dock keeps other DMS settings" jq -e '.wallpaperPath == "/x.jpg" and (.dockPins.dock | length == 3)' "$S"
cp "$T/session" "$S"
check "an unknown theme is refused" not run "$H/.local/bin/nd-theme" no-such-theme
check "an unknown option is refused" not run ./config.sh --nonsense

check "--uninstall runs" run ./config.sh --uninstall
same() { diff "$T/before/$1" "$H/$1"; }
for f in .zshrc .bashrc .config/niri/config.kdl .config/ghostty/config; do check "--uninstall restores $f" same "$f"; done
check "--uninstall restores the DMS settings" diff <(jq -S . "$T/before/.config/dms/settings.json") <(jq -S . "$C/dms/settings.json")
leftovers() {
  local left
  jq -e 'keys == ["wallpaperPath"]' "$S" >/dev/null && rm -f "$S" # wallpapers are kept
  left=$(cd "$H" && find . -type f ! -path './Pictures/*' | while read -r f; do [[ -e "$T/before/$f" ]] || echo "$f"; done |
    grep -vE '^\./\.config/(niri/(omarchy-lite-personal\.kdl|omarchy-lite\.kdl\.bak|config\.kdl\.before-omarchy-lite)|omarchy-lite/.*)$')
  [[ -z "$left" ]] || { echo "$left"; return 1; }
}
check "--uninstall leaves only your own files and backups" leftovers

# Power settings that aren't ours to change
echo '{"acLockTimeout":900}' > "$C/dms/settings.json"; run ./config.sh >/dev/null 2>&1
check "power settings you chose are kept" jq -e '.acLockTimeout == 900 and (has("acSuspendTimeout") | not)' "$C/dms/settings.json"
run ./config.sh --uninstall >/dev/null; echo '{}' > "$C/dms/settings.json"; run ./config.sh >/dev/null 2>&1
new=$(jq 'del(.acSuspendTimeout, .acLockTimeout, .acMonitorTimeout, .lockBeforeSuspend) | .customThemeFile = "/other.json"' "$C/dms/settings.json"); echo "$new" > "$C/dms/settings.json"
run ./config.sh >/dev/null 2>&1
check "power settings you turn off stay off" jq -e 'has("acSuspendTimeout") | not' "$C/dms/settings.json"
run ./config.sh --uninstall >/dev/null

# niri says no: the include has to come out again
printf '#!/bin/sh\nexit 1\n' > "$fake/niri"; chmod +x "$fake/niri"
check "stops if niri rejects the config" not run ./config.sh
check "and leaves the niri config as it was" same .config/niri/config.kdl
finish
