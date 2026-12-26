#!/usr/bin/env bash
# ./install.sh   install the packages (Arch or Ubuntu, asks for sudo), then run ./config.sh
# Any option goes straight to config.sh without installing packages: --replace-config, --zen-setup, --uninstall
set -euo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
if [[ "${1:-}" == -h || "${1:-}" == --help ]]; then sed -n '2,3s/^# //p' "$0"; exit; fi
if [[ $# -gt 0 ]]; then exec "$here/config.sh" "$@"; fi
if (( EUID == 0 )); then echo "Run this as your normal user, it calls sudo itself" >&2; exit 1; fi

# In both distros' own repos, under the same name
common=(niri ghostty git jq fzf bat eza zoxide ripgrep starship tmux neovim lazygit btop gum
  fastfetch cava matugen xdg-desktop-portal-gnome xdg-desktop-portal-gtk)
extra=()

. /etc/os-release
case " ${ID:-} ${ID_LIKE:-} " in
  *" arch "*)
    sudo pacman -Syu --needed "${common[@]}" dux-shell xwayland-satellite qt6-multimedia-ffmpeg \
      ttf-jetbrains-mono-nerd python fd tldr chromium lazydocker wiremix bluetui ;;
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
    sudo apt-get install "${common[@]}" dms fd-find tealdeer chromium-browser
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
"$here/config.sh"

for c in "${extra[@]}" k9s code feishin steam; do
  command -v "$c" >/dev/null || missing+=("$c")
done
if [[ -n "${missing[*]:-}" ]]; then
  echo "Not installed, so their shortcuts won't work yet: ${missing[*]}"
fi
