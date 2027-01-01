#!/usr/bin/env bash
# Checks the files themselves, without running anything
set -uo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.." || exit 1
. tests/lib.sh
echo "== Files"

scripts=(install.sh config.sh tests/*.sh tests/container/*.sh)
for f in bin/*; do if [[ "$(head -1 "$f")" == *bash ]]; then scripts+=("$f"); fi; done
for f in "${scripts[@]}" shell/omarchy-lite.sh; do check "bash syntax: $f" bash -n "$f"; done
if has zsh; then for f in shell/omarchy-lite.sh shell/completions.zsh; do check "zsh syntax: $f" zsh -n "$f"; done; else skip "zsh syntax (no zsh)"; fi
# SC2336: cp -r is fine with the cp on Linux
if has shellcheck; then check "shellcheck" shellcheck -S warning -e SC2336 -s bash "${scripts[@]}"; else skip "shellcheck (not installed)"; fi

python_ok() { python3 -c 'import ast,sys; [ast.parse(open(f).read(), f) for f in sys.argv[1:]]' "$@"; }
check "python syntax" python_ok bin/nd-zen tools/*.py tests/*.py tests/container/*.py
json_ok() { local f; for f in "$@"; do jq empty "$f" || { echo "$f"; return 1; }; done; }
check "all JSON is valid" json_ok themes/*.json config/dms/cheatsheets/*.json config/zen/*.json

theme_ok() {
  local f bad=0 want
  want=$(jq -c '.[.mode] | keys' themes/tokyo-night.json)
  for f in themes/*.json; do
    jq -e --argjson want "$want" '(.mode == "dark" or .mode == "light") and (.[.mode] | keys == $want and (.terminalColors | length == 16))' "$f" >/dev/null || { echo "$f"; bad=1; }
    # nd-theme always writes exactly 4096 bytes
    if (( $(wc -c < "$f") > 4096 )); then echo "$f is over 4096 bytes"; bad=1; fi
  done
  return $bad
}
check "every theme has the same colours, 16 terminal colours, and fits in 4096 bytes" theme_ok
walls_ok() { local f n; for f in themes/*.json; do n=$(basename "$f" .json); compgen -G "wallpapers/$n/*-cheatsheet.*" >/dev/null || { echo "$n"; return 1; }; done; }
check "every theme has a cheatsheet wallpaper" walls_ok
finish
