#!/usr/bin/env bash
# Runs as a normal user in the container: the full ./install.sh, then checks the result
set -uo pipefail
cd ~/repo || exit 1
. tests/lib.sh
if ! python3 tests/container/answer.py ~/log ./install.sh; then
  echo "  FAIL  ./install.sh"; tr '\r' '\n' < ~/log | tail -40; exit 1
fi
echo "  ok    ./install.sh"
grep -a 'Not installed, so' ~/log

for c in niri dms ghostty jq fzf eza zoxide rg starship tmux nvim lazygit delta btop gum fastfetch cava matugen upower zsh curl npm git; do
  check "$c is installed" has "$c"
done
check "bat is installed" eval 'has bat || has batcat'
check "zsh is the default shell" eval '[[ "$(getent passwd tester)" == */zsh ]]'
zsh_ok() { script -qec "TERM=xterm-256color timeout 30 zsh -ic 'whence -w _zsh_autosuggest_start fast-theme zd'" /dev/null </dev/null | tr -d '\r' > ~/zsh.log; cat ~/zsh.log; [[ $(grep -c ': function$' ~/zsh.log) == 3 ]]; }
check "zsh starts with its plugins and our shortcuts" zsh_ok
check "the Neovim plugins download" timeout 600 nvim --headless '+Lazy! restore' +qa
nvim_ok() { timeout 60 nvim --headless '+lua if not pcall(require, "lazyvim") then vim.cmd("cquit") end' +qa; }
check "Neovim starts with LazyVim" nvim_ok

sha256sum ~/.zshrc > ~/zshrc.sum
check "a second ./install.sh works" python3 tests/container/answer.py ~/log2 ./install.sh
check "and leaves .zshrc alone" sha256sum -c ~/zshrc.sum
echo; bash tests/run.sh quick || fails=$((fails + 1))
finish
