# Niri with Omarchy themes

Omarchy's shell shortcuts, colour themes and key bindings for niri with
DankMaterialShell (DMS, now packaged as dux-shell). Installs for your user only: no sudo, no updater, and
nothing from Omarchy running in the background.
This script assumes cachy OS installed with gnome :).

## Install

1. Packages:

       sudo pacman -Syu --needed niri dux-shell xwayland-satellite \
         xdg-desktop-portal-gnome xdg-desktop-portal-gtk qt6-multimedia-ffmpeg cava \
         matugen starship ttf-jetbrains-mono-nerd ghostty tmux neovim \
         lazygit lazydocker btop wiremix bluetui \
         eza bat fzf zoxide ripgrep fd jq gum tldr fastfetch chromium wtype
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
| Super+/ | Neovim (LazyVim) cheatsheet |
| Super+Alt+/ | Desktop cheatsheet, the same list as on the wallpapers |
| Super+Return / Space | Terminal / app launcher |
| Super+Left, Right | Next window, carrying on to the next screen |
| Super+W, T, F, G | Close, float, full screen, tab a column |
| Super+Alt+F | Full width |
| Super+Shift+B, F, N, M | Browser, files, VS Code, Feishin |
| Super+Alt+G | Steam |
| Super+Shift+J | VS Code in `~/source/personal/jars` |
| Super+Shift+A, Y | Claude, YouTube (new tab in Zen) |
| Super+Shift+Alt+G | WhatsApp (finds the open tab in Zen) |
| Super+Shift+T, D, G | btop, lazydocker, lazygit |
| Super+Ctrl+A, B | Sound, Bluetooth |
| Super+Shift+Ctrl+Space | Pick a theme |
| Super+Mute or Shift+Mute | Next audio output |
| Alt+Volume | Volume in 1% steps |

To change them, edit `config/niri/omarchy-lite.kdl` in this folder, then run
`./install.sh --replace-config`. Your previous file is saved next to the live one
as `omarchy-lite.kdl.bak`. Plain `./install.sh` never overwrites the live file.

Pop-up cheatsheets are the JSON files in `config/dms/cheatsheets/`. Add another
there, install it the same way, and open it with
`dms ipc call keybinds toggle NAME`.

The cheatsheet wallpapers are drawn from `desktop.json` in that folder. After
editing it, run `python3 tools/cheatsheets.py`, then
`./install.sh --replace-config`.

The Claude, YouTube and WhatsApp keys need Zen (`zen-browser`), which is not in
the package list above.

The keyboard is set to US Mac, with right Cmd or right Option as AltGr: +3 is £,
+Shift+2 is €. For another keyboard, change the `input` block in
`config/niri/omarchy-lite.kdl`.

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
