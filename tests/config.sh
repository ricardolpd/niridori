#!/usr/bin/env bash
# Runs ./config.sh and the ol- commands in a throwaway home folder.
# dms and systemctl are fakes, and nothing from your session is passed in, so your desktop isn't touched.
set -uo pipefail
repo=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
. "$repo/tests/lib.sh"
T=$(mktemp -d "${TMPDIR:-/tmp}/ol-test.XXXXXX"); trap 'rm -rf -- "${T:?}"' EXIT
H=$T/home; C=$H/.config; fake=$T/fake
mkdir -p "$fake" "$C/niri" "$C/dms" "$C/ghostty" "$H/Pictures"

for c in dms systemctl code; do printf '#!/bin/sh\necho "%s $*" >> "%s/calls"\n' "$c" "$T" > "$fake/$c"; done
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
S=$H/.local/state/dms/session.json
check "the dock pins the apps that are installed" jq -e '.dockPins.dock == ["com.mitchellh.ghostty","zen","dms_sysmon"]' "$S"
check "commands are installed" test -x "$H/.local/bin/ol-theme" -a -x "$H/.local/bin/ol-zen"
check "shell files load ours" grep -q '# omarchy-lite' "$H/.zshrc" "$H/.bashrc"
gen=/usr/lib/systemd/user-environment-generators/30-systemd-environment-d-generator
if [[ -x $gen ]]; then
  terminal() { [[ "$(run env "${@:2}" "$gen" | sed -n 's/^TERMINAL=//p')" == "$1" ]]; }
  check "launcher terminal is Ghostty" terminal ghostty
  check "a TERMINAL you set yourself is kept" terminal kitty TERMINAL=kitty
else skip "launcher terminal (no systemd)"; fi

pager() { # pager SHELL EXPECTED [VAR=VALUE]: what MANPAGER is once our shell file is loaded
  local got; got=$(run env "${@:3}" OL_PROMPT=0 "$1" -ic ". '$repo/shell/omarchy-lite.sh'; printf '\nMP=%s\n' \"\$MANPAGER\"" 2>/dev/null | grep -a '^MP=')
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

snapshot > "$T/first"
check "installs again" run ./config.sh
snapshot > "$T/second"
check "a second install changes nothing" diff "$T/first" "$T/second"

echo '// my edit' >> "$C/niri/omarchy-lite.kdl"; echo '// my edit' >> "$C/niri/omarchy-lite-personal.kdl"
run ./config.sh >/dev/null 2>&1
check "keeps your edits" grep -q 'my edit' "$C/niri/omarchy-lite.kdl"
check "--replace-config runs" run ./config.sh --replace-config
check "--replace-config puts ours back" cmp "$repo/config/niri/omarchy-lite.kdl" "$C/niri/omarchy-lite.kdl"
check "--replace-config saves yours as .bak" grep -q 'my edit' "$C/niri/omarchy-lite.kdl.bak"
check "--replace-config leaves your own shortcuts alone" grep -q 'my edit' "$C/niri/omarchy-lite-personal.kdl"

each_theme() {
  local f n
  for f in "$repo"/themes/*.json; do
    n=$(basename "$f" .json)
    run "$H/.local/bin/ol-theme" "$n" || return 1
    [[ "$(run "$H/.local/bin/ol-theme" current)" == "$n" ]] || { echo "$n isn't current"; return 1; }
    jq -e . "$C/dms/omarchy-lite-theme.json" >/dev/null || { echo "$n: bad DMS theme"; return 1; }
    [[ $(grep -c '^palette = ' "$C/ghostty/themes/omarchy-lite") == 16 ]] || { echo "$n: bad Ghostty theme"; return 1; }
  done
}
check "every theme can be applied" each_theme
# Pins you chose yourself, next to another DMS setting
cp "$S" "$T/session"; echo '{"dockPins":{"dock":["mine"]},"wallpaperPath":"/x.jpg"}' > "$S"; cp "$S" "$T/mine"
run ./config.sh >/dev/null 2>&1
check "your own dock pins are kept" cmp "$T/mine" "$S"
echo '{"wallpaperPath":"/x.jpg"}' > "$S"; run ./config.sh >/dev/null 2>&1
check "adding the dock keeps other DMS settings" jq -e '.wallpaperPath == "/x.jpg" and (.dockPins.dock | length == 3)' "$S"
cp "$T/session" "$S"
check "an unknown theme is refused" not run "$H/.local/bin/ol-theme" no-such-theme
check "an unknown option is refused" not run ./config.sh --nonsense

check "--uninstall runs" run ./config.sh --uninstall
same() { diff "$T/before/$1" "$H/$1"; }
for f in .zshrc .bashrc .config/niri/config.kdl .config/ghostty/config; do check "--uninstall restores $f" same "$f"; done
check "--uninstall restores the DMS settings" diff <(jq -S . "$T/before/.config/dms/settings.json") <(jq -S . "$C/dms/settings.json")
leftovers() {
  local left
  left=$(cd "$H" && find . -type f ! -path './Pictures/*' | while read -r f; do [[ -e "$T/before/$f" ]] || echo "$f"; done |
    grep -vE '^\./\.config/(niri/(omarchy-lite-personal\.kdl|omarchy-lite\.kdl\.bak|config\.kdl\.before-omarchy-lite)|omarchy-lite/.*)$')
  [[ -z "$left" ]] || { echo "$left"; return 1; }
}
check "--uninstall leaves only your own files and backups" leftovers

# niri says no: the include has to come out again
printf '#!/bin/sh\nexit 1\n' > "$fake/niri"; chmod +x "$fake/niri"
check "stops if niri rejects the config" not run ./config.sh
check "and leaves the niri config as it was" same .config/niri/config.kdl
finish
