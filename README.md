# niridori

A niri desktop with DankMaterialShell (DMS, now packaged as dux-shell). Its colour
themes, key bindings and shell shortcuts are adapted from Omarchy. It isn't
affiliated with Omarchy, and nothing from Omarchy runs in the background.
Made on CachyOS installed with GNOME, and works on Ubuntu too.

## Install

For Arch (CachyOS) and Ubuntu 26.04 or later:

    git clone https://github.com/ricardolpd/niridori.git
    cd niridori
    ./install.sh

It installs the packages (this part asks for sudo), then sets everything up. If
DMS asks, choose niri and ghostty. Then log out and pick Niri on the login screen.

Every merge to `main` is a [release](https://github.com/ricardolpd/niridori/releases), with
what changed. To update, run `git pull` and `./config.sh`. If something breaks, go back
with `git switch --detach v0.1.0` (the version you want) and `./config.sh`.

On Ubuntu, niri and DMS come from the DMS project's own PPA. lazydocker, wiremix
and bluetui aren't in Ubuntu's repos, so install them from their own sites if you
want them; Super+A has sound and Bluetooth without them. On both systems, k9s,
VS Code, Feishin and Steam are up to you.

This project used to be called omarchy-lite. The files and folders it installs still
use that name. Its commands start with `nd-`. They used to start with `ol-`, and
`./config.sh` moves an older install to the new names, including in your own shortcuts.

### Zsh and Neovim

`install.sh` also adds these, each only if you don't have it yet:

- **Oh My Zsh** (no `~/.oh-my-zsh`), with zsh-autosuggestions,
  fast-syntax-highlighting, zsh-autocomplete, and its own git, podman, kubectl and docker
  plugins. An existing `.zshrc` is left alone, and
  you get the lines to add. New terminals open with fastfetch; delete
  `~/.oh-my-zsh/custom/fastfetch.zsh` to stop that. It then asks whether to make zsh
  your default shell.
- **Neovim config** (no `~/.config/nvim`): my
  [LazyVim setup](https://github.com/ricardolpd/nvim-config). The first time you open
  `nvim`, give it a minute to download its plugins.
- **tmux config** (`~/.config/tmux/tmux.conf`): mouse scrolling, splits that open in
  the same folder, colours from your theme, and Ctrl+h j k l to move between tmux panes
  and Neovim splits alike. `nd-keys tmux` shows the keys.
- **lazygit config** (`~/.config/lazygit/config.yml`), if you have none: diffs show
  the whole file, with colours and line numbers from delta.

`./config.sh --uninstall` leaves Oh My Zsh and the Neovim config in place.

### config.sh

`install.sh` installs the packages and then runs `config.sh`, which sets everything up
for your user, without sudo. After changing something here, `config.sh` is the one to run.

| Command | Does |
|---|---|
| `./config.sh` | Sets everything up. Keeps your live niri shortcuts and cheatsheets if they differ from this folder's |
| `./config.sh --replace-config` | The same, but replaces those with this folder's. Each old file is saved next to it as `.bak` |
| `./config.sh --cheatsheets` | Only updates the cheatsheets, and the wallpapers that show them. Each old cheatsheet is saved as `.bak` |
| `./config.sh --zen-setup` | Only adds spaces, containers and link rules to Zen (see below) |
| `./config.sh --zen-setup --dry-run` | Shows what that would add, without changing Zen |
| `./config.sh --zen-setup --profile DIR` | Uses that Zen profile instead of the default one |
| `./config.sh --vscode-setup` | Lets VS Code follow the theme (see below) |
| `./config.sh --uninstall` | Takes the setup out again. Keeps the packages, your own shortcuts, your wallpapers, the VS Code extension and anything added to Zen |

The first run also asks where your git projects are, for `nd-git`. None of them touch
your own shortcuts file once it exists.

### Zen browser (optional)

Zen can keep Google and WhatsApp in their own spaces, each with its own logins, and
open their links there. Open Zen once, close it, then:

    ./config.sh --zen-setup --dry-run   # only show what it would add
    ./config.sh --zen-setup

It only adds what's missing and backs up the files it touches. The first run creates
`~/.config/omarchy-lite/zen.json`; edit that for your own spaces and links, and run it
again. Zen has no official way to do this, so a Zen update could break it. Tested
with Zen 1.28.

### VS Code (optional)

VS Code can change colours along with everything else. With VS Code installed, and
logged in to niri:

    ./config.sh --vscode-setup

Then press Ctrl+K Ctrl+T in VS Code and choose **Dynamic Base16 DankShell**, just this
once. DMS sets the colours through its own extension, `DankLinux.dms-theme`. The
background and text match the theme exactly, the other colours are close.

### Terminal colours

For exact Omarchy terminal colours, put `theme = omarchy-lite` in your Ghostty
config, in place of any other `theme` line. Ctrl+Shift+, reloads Ghostty after a
theme change.

### Launcher terminal

Terminal apps you open from the launcher, like Neovim, use Ghostty. To use another
terminal, choose it in DMS Settings.

### Wallpapers

Every theme has its own folder in `Pictures/omarchy-wallpapers`, with at least one
wallpaper that shows the main shortcuts. Switching theme switches wallpaper too, and
brings back the last one you used with that theme. Add your own images to a theme's
folder to see them in `nd-wall`.

`nd-wall get` downloads Omarchy's own wallpapers, which cover every theme but Sumi Night
(it has its own). Pictures with a calm enough spot also get a copy with the shortcuts
on, and themes then use that one first. Pictures with Omarchy's name on them are left
out, and removed if you have them from an older version. The rest come straight from
https://github.com/omacom/omarchy-themes-backgrounds and aren't part of this repo: that
project doesn't say who made each picture, and some belong to others.

Super+Y shows the same folder, along with any folders you added in DMS Settings.

### Dock

The dock starts with Files, Ghostty, Zen, VS Code and DMS's system monitor, leaving out
any app you don't have. If you've already changed your pinned apps, yours are kept.
Right-click an app in the dock to pin or unpin it.

### Power

When plugged in, the screen turns off after 1 minute, the computer locks after 5 and
suspends after 10. It also locks whenever it suspends. This is only set on the first
install, and not if you've already changed any of these. On battery, DMS's own settings
apply. Change them all in DMS Settings.

## Tests

    tests/run.sh          # quick tests in a throwaway home folder, takes seconds
    tests/run.sh ubuntu   # the full install in a clean Ubuntu container, slow
    tests/run.sh arch     # the same on Arch
    tests/run.sh all

None of them touch your own setup. The container tests need Docker or Podman and
download a lot, so run those when `install.sh` changes. Logging in to niri, DMS's
own setup questions and how things look still need trying by hand.

## Contributing

Contributions are welcome:

1. Fork the repo and make a branch.
2. Make your change and run `tests/run.sh`. If you changed `install.sh`, run
   `tests/run.sh all` too.
3. Open a pull request saying what it changes and why.
   The title has to be a [conventional commit](https://www.conventionalcommits.org), like
   `feat: add a theme` or `fix(tmux): keep the colours`, and at most 100 characters,
   because it becomes the commit on `main`. A check enforces this.

Contributions are under the same MIT licence as the project. Only add themes or
wallpapers whose licence allows it, and credit the author.

## Keys (Super+Shift+/ shows them all)

| Keys | Does |
|---|---|
| Super+/ | Pick a cheatsheet: desktop, kubectl, Neovim (LazyVim), Neovim + TypeScript, Neovim + DiffBandit, all niri keys |
| Super+Alt+/ | Desktop cheatsheet, the same list as on the wallpapers |
| Super+Return / Space | Terminal / app launcher |
| Super+Left, Right | Next window, carrying on to the next screen |
| Super+W, T, F, G | Close, float, full screen, tab a column |
| Super+Alt+F | Full width |
| Super+Shift+B, F, N, M | Browser, files, VS Code, Feishin |
| Super+Alt+G | Steam |
| Super+Shift+A, Y | Claude, YouTube |
| Super+Shift+Alt+G | WhatsApp |
| Super+Shift+T, D, G, K | btop, lazydocker, lazygit, k9s |
| Super+Ctrl+A, B | Sound, Bluetooth |
| Super+Shift+Ctrl+Space | Pick a theme |
| Super+Mute or Shift+Mute | Next audio output |
| Alt+Volume | Volume in 1% steps |

**Your own shortcuts** go in `~/.config/niri/omarchy-lite-personal.kdl`. The first
install creates it with examples and nothing changes it after that. It wins over
the keys above and isn't part of this repo, so keep your own backup.

To change the shared keys, edit `config/niri/omarchy-lite.kdl` in this folder, then run
`./config.sh --replace-config`. Your previous file is saved next to the live one
as `omarchy-lite.kdl.bak`. Plain `./config.sh` never overwrites the live file.

Pop-up cheatsheets are the JSON files in `config/dms/cheatsheets/`. Add another
there, run `./config.sh --cheatsheets`, and Super+/ lists it. For one of your own, put it
straight in `~/.config/dms/cheatsheets/`.

The cheatsheet wallpapers are drawn from `desktop.json` in that folder. After
editing it, run `python3 tools/cheatsheets.py`, then
`./config.sh --cheatsheets`.

For a US Mac keyboard, or another layout, use the `input` block in your personal
file.

## Commands

| Command | Does |
|---|---|
| `nd-theme [name, next, list]` | Switch theme |
| `nd-wall [next, all, IMAGE, get]` | Pick one of this theme's wallpapers, or from `all` themes; `get` downloads Omarchy's |
| `nd-git [DIR]` | Pick a repo and open lazygit. The installer asks for your projects folder and saves it in `~/.config/omarchy-lite/projects-dir` |
| `nd-keys [NAME, list]` | Pick or open a cheatsheet |
| `nd-webapp add "Name" URL` | Add a web app to the launcher |
| `nd-app NAME` | Jump to an app, or launch it |
| `ff`, `eff` | Find a file, find and edit it |
| `man COMMAND` | Manual pages, in colour |
| `n`, `t`, `lg`, `lzd` | Neovim, tmux, lazygit, lazydocker |
| `lt`, `lta` | Folder tree |
| `cd part-of-name` | Jump to a folder you've visited |
| `compress`, `decompress` | tar.gz |
| `wta`, `wtd` | Add or delete a git worktree (Omarchy's `ga`, `gd`) |
| `fip`, `dip`, `lip` | Start, stop, list SSH port forwards |
| `tdl COMMAND` | tmux layout: editor, command, shell |
| `nd-project [DIR]` | Pick a repo and open its tmux session: nvim in window 1, a shell in 2. Also Ctrl+b f inside tmux |

In zsh, Tab completes the options of `config.sh` and the `nd-` commands: themes,
cheatsheets, apps and so on.

To keep your own prompt, put `export ND_PROMPT=0` above the omarchy-lite line in
`~/.zshrc`.

Left out: Omarchy's disk-formatting and ISO-writing functions (they erase
drives, and could not be tested safely).

Themes and shell functions are adapted from Omarchy, MIT licence (see LICENSE).

Sumi Night, colours and artwork, is by Erik Johansson, MIT licence:
https://github.com/erikrjohansson/omarchy-sumi-night-theme. The cheatsheet text is
added.
