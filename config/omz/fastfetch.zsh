# System summary in each new terminal, but not inside tmux, Neovim or VS Code. Delete this file to stop it
if [[ -o interactive && -t 1 && -z "$TMUX$NVIM" && "$TERM_PROGRAM" != vscode ]] && command -v fastfetch >/dev/null; then
  fastfetch
fi
