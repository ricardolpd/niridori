# omarchy-lite

Omarchy's shell shortcuts, colour themes and key bindings for niri with
DankMaterialShell (DMS, now packaged as dux-shell). Installs for your user only: no sudo, no updater, and
nothing from Omarchy running in the background.

## Install

1. Packages:

       sudo pacman -Syu --needed niri dux-shell xwayland-satellite \
         xdg-desktop-portal-gnome xdg-desktop-portal-gtk qt6-multimedia-ffmpeg cava \
         matugen starship ttf-jetbrains-mono-nerd ghostty tmux neovim \
         lazygit lazydocker btop wiremix bluetui \
         eza bat fzf zoxide ripgrep fd jq gum tldr fastfetch chromium
       systemctl --user add-wants niri.service dms

2. Run `dms setup` and choose niri and ghostty.
3. In this folder, run `./install.sh`.
4. Log out and pick Niri on the login screen.

For exact Omarchy terminal colours, put `theme = omarchy-lite` in your Ghostty
config, in place of any other `theme` line. Ctrl+Shift+, reloads Ghostty after a
theme change.

Undo everything with `./install.sh --uninstall`.

## Keys (Super+Shift+/ shows them all)

| Keys | Does |
|---|---|
| Super+Return / Space | Terminal / app launcher |
| Super+W, T, F, G | Close, float, full screen, tab a column |
| Super+Alt+F | Full width |
| Super+Shift+B, F, N, M | Browser, files, VS Code, Feishin |
| Super+Alt+G | Steam |
| Super+Shift+A, Y | ChatGPT, YouTube |
| Super+Shift+Alt+G | WhatsApp |
| Super+Shift+T, D, G | btop, lazydocker, lazygit |
| Super+Ctrl+A, B | Sound, Bluetooth |
| Super+Shift+Ctrl+Space | Pick a theme |
| Super+Mute or Shift+Mute | Next audio output |
| Alt+Volume | Volume in 1% steps |

Change them in `~/.config/niri/omarchy-lite.kdl`.

The keyboard is set to US Mac, with right Cmd or right Option as AltGr: +3 is £,
+Shift+2 is €. For another keyboard, change the `input` block in the same file.

## Commands

| Command | Does |
|---|---|
| `ol-theme [name, next, list]` | Switch theme |
| `ol-wall [next, IMAGE, get]` | Change wallpaper; `get` downloads Omarchy 3.8's |
| `ol-webapp add "Name" URL` | Add a web app to the launcher |
| `ol-app NAME` | Jump to an app, or launch it |
| `ff`, `eff` | Find a file, find and edit it |
| `n`, `t`, `lg`, `lzd` | Neovim, tmux, lazygit, lazydocker |
| `lt`, `lta` | Folder tree |
| `cd part-of-name` | Jump to a folder you've visited |
| `compress`, `decompress` | tar.gz |
| `wta`, `wtd` | Add or delete a git worktree (Omarchy's `ga`, `gd`) |
| `fip`, `dip`, `lip` | Start, stop, list SSH port forwards |
| `tdl COMMAND` | tmux layout: editor, command, shell |

To keep your own prompt, put `export OL_PROMPT=0` above the omarchy-lite line in
`~/.zshrc`.

Left out: Omarchy's disk-formatting and ISO-writing functions (they erase
drives, and could not be tested safely).

Themes and shell functions are adapted from Omarchy, MIT licence (see LICENSE).

Sumi Night, colours and artwork, is by Erik Johansson, MIT licence:
https://github.com/erikrjohansson/omarchy-sumi-night-theme. The cheatsheet text is
added.
