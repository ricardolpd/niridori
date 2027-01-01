#!/usr/bin/env bash
# ./install.sh   install the packages (Arch or Ubuntu, asks for sudo), Oh My Zsh and a Neovim config if missing, then run ./config.sh
# Any option goes straight to config.sh without installing packages: --replace-config, --cheatsheets, --zen-setup, --vscode-setup, --uninstall
set -euo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
if [[ "${1:-}" == -h || "${1:-}" == --help ]]; then sed -n '2,3s/^# //p' "$0"; exit; fi
if [[ $# -gt 0 ]]; then exec "$here/config.sh" "$@"; fi
if (( EUID == 0 )); then echo "Run this as your normal user, it calls sudo itself" >&2; exit 1; fi

# In both distros' own repos, under the same name
common=(niri ghostty git jq fzf bat eza zoxide ripgrep starship tmux neovim lazygit git-delta btop gum
  fastfetch cava matugen upower imagemagick xdg-desktop-portal-gnome xdg-desktop-portal-gtk
  zsh curl unzip npm tree-sitter-cli) # the last four are for Neovim's language tools
extra=()

. /etc/os-release
case " ${ID:-} ${ID_LIKE:-} " in
  *" arch "*)
    sudo pacman -Syu --needed "${common[@]}" dux-shell xwayland-satellite qt6-multimedia-ffmpeg \
      ttf-jetbrains-mono-nerd python gcc diffutils fd tldr chromium lazydocker wiremix bluetui ;;
  *" ubuntu "*)
    if [[ "$ID" == ubuntu && "$(printf '%s\n' 26.04 "$VERSION_ID" | sort -V | head -1)" != 26.04 ]]; then
      echo "This needs Ubuntu 26.04 or later, you have $VERSION_ID" >&2; exit 1
    fi
    sudo apt-get update
    sudo apt-get install -y software-properties-common
    # niri and DMS come from the DMS project's own PPA
    sudo add-apt-repository -y ppa:duxlabs/dux-repo
    sudo add-apt-repository -y ppa:duxlabs/dms
    sudo apt-get update
    sudo apt-get install "${common[@]}" dms build-essential python3-venv fonts-jetbrains-mono fd-find tealdeer chromium-browser
    extra=(lazydocker wiremix bluetui) ;;
  *)
    echo "I only know Arch and Ubuntu, not ${PRETTY_NAME:-this system}." >&2
    echo "Install the packages listed in this script yourself, then run ./config.sh" >&2; exit 1 ;;
esac

systemctl --user add-wants niri.service dms ||
  echo "Couldn't make DMS start with niri. Later, run: systemctl --user add-wants niri.service dms" >&2

if [[ ! -f "${XDG_CONFIG_HOME:-$HOME/.config}/niri/config.kdl" ]]; then
  echo "Next, DMS creates your niri config. Choose niri and ghostty."
  dms setup
fi

# Oh My Zsh with its plugins, only if there is none yet. Built aside, so a failed download leaves nothing half done
omz="$HOME/.oh-my-zsh"; rc="$HOME/.zshrc"
# Only one syntax highlighter: zsh-syntax-highlighting and the fast one get in each other's way
plugins=(zsh-users/zsh-autosuggestions zdharma-continuum/fast-syntax-highlighting marlonrichert/zsh-autocomplete)
if [[ ! -e "$omz" ]]; then
  echo "Installing Oh My Zsh"
  tmp=$(mktemp -d "$HOME/.oh-my-zsh.XXXXXX"); trap 'rm -rf "$tmp"' EXIT
  git clone -q --depth 1 https://github.com/ohmyzsh/ohmyzsh.git "$tmp/omz"
  for p in "${plugins[@]}"; do git clone -q --depth 1 "https://github.com/$p.git" "$tmp/omz/custom/plugins/${p#*/}"; done
  cp "$here/config/omz/fastfetch.zsh" "$tmp/omz/custom/"
  mv "$tmp/omz" "$omz"
  # The first four come with Oh My Zsh, and do nothing if their tool isn't installed
  line="plugins=(git podman kubectl docker ${plugins[*]#*/})"
  if [[ ! -e "$rc" ]]; then
    sed "s/^plugins=(git)$/$line/" "$omz/templates/zshrc.zsh-template" > "$rc"
    # Ubuntu's own completion setup gets in the way of zsh-autocomplete
    if grep -qs skip_global_compinit /etc/zsh/zshrc; then echo 'skip_global_compinit=1' >> "$HOME/.zshenv"; fi
  elif ! grep -q 'oh-my-zsh.sh' "$rc"; then
    echo "You already have a .zshrc, so I left it alone. To use Oh My Zsh, add these to it:"
    printf '  %s\n' 'export ZSH="$HOME/.oh-my-zsh"' 'ZSH_THEME="robbyrussell"' "$line" 'source $ZSH/oh-my-zsh.sh'
  fi
fi
if [[ "$(getent passwd "$USER" | cut -d: -f7)" != */zsh && -t 0 ]]; then
  read -rp "Make zsh your default shell? [Y/n] " yn || yn=n
  if [[ "$yn" != [nN]* ]]; then sudo chsh -s "$(command -v zsh)" "$USER"; fi
fi

# Neovim: my LazyVim config, only if there is none yet. Plugins download the first time nvim opens
nvim="${XDG_CONFIG_HOME:-$HOME/.config}/nvim"
if [[ ! -e "$nvim" ]]; then
  echo "Installing the Neovim config"
  git clone -q https://github.com/ricardolpd/nvim-config.git "$nvim"
fi

"$here/config.sh"

for c in "${extra[@]}" k9s code feishin steam; do
  command -v "$c" >/dev/null || missing+=("$c")
done
if [[ -n "${missing[*]:-}" ]]; then
  echo "Not installed, so their shortcuts won't work yet: ${missing[*]}"
fi
