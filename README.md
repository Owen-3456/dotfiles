# dotfiles

Personal dotfiles for [CachyOS](https://cachyos.org/), managed with [GNU Stow](https://www.gnu.org/software/stow/). Each top-level directory is a Stow package that mirrors `$HOME`, so stowing it symlinks its files into place.

## Install

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/Owen-3456/dotfiles/main/install.sh)
```

Or from a clone (it must be at `~/.dotfiles`):

```bash
git clone https://github.com/Owen-3456/dotfiles.git ~/.dotfiles
~/.dotfiles/install.sh
```

`install.sh` asks before each step and is safe to re-run. It:

1. Checks it's running on CachyOS with sudo access and an internet connection
2. Runs a full system upgrade and installs `git`, `base-devel`, `stow` and `zsh`
3. Clones this repo to `~/.dotfiles` (if it isn't there already)
4. Installs `yay` and offers to remove any other AUR helper (paru, pikaur, ...)
5. Installs everything in [`packages.txt`](packages.txt)
6. Stows the packages you pick. If a file is already in the way, you can rename it to `*.old`, delete it, or skip that package
7. Sets up the network shares in [`shares.txt`](shares.txt) (see [Network shares](#network-shares))
8. Enables weekly pacman cache cleanup (`paccache.timer`) and `pkgfile`'s daily file-list update, creates micro's backup folder, links the konsave Plasma profile (and offers to apply it), makes `~/.ssh` private (700), installs TPM for tmux, and sets zsh as your default shell

Afterwards, log out and back in. Zinit installs its plugins on the first shell start. Then run `atuin login` (or `atuin register`) and `atuin sync`, and press `prefix + I` inside tmux to install its plugins.

To stow a single package by hand:

```bash
stow --no-folding -d ~/.dotfiles -t ~ <package>
```

---

## Zsh

`zsh/.zshrc` is the core of this setup.

- **Shell**: typing a command that isn't installed says which package provides it (`pkgfile`); case-insensitive completion with menu select (custom functions complete too: `extract` offers only archives, `y` and `mkcd` folders, `serve` common ports), `**` recursive globbing, spelling correction, flow control disabled (`stty -ixon`).
- **History**: [Atuin](https://atuin.sh/) is the single source of truth. Zsh keeps only a 10,000-entry in-memory buffer (for autosuggestions) and writes no `.zsh_history`. Commands starting with a space aren't recorded, and neither are commands containing passwords or tokens (see Atuin below).
- **fzf**: every picker opens top-down with a border and inline counts. When `fd` is installed it lists files for Ctrl+t / Alt+c (hidden files included, `.git` excluded), and both show previews.
- **Environment**: `EDITOR=micro` (and `nano` is aliased to it), `VISUAL=code -w`, XDG base directories. PATH adds `~/.local/bin`, `~/.cargo/bin` and the Flatpak export dirs.

### Plugins

Managed by [zinit](https://github.com/zdharma-continuum/zinit), which installs itself on first run.

| Plugin                     | Purpose                                |
| -------------------------- | -------------------------------------- |
| `zsh-completions`          | Extra completion definitions           |
| `zsh-autosuggestions`      | Fish-like suggestions from history     |
| `fzf-tab`                  | FZF tab completion with file previews  |
| `zsh-autopair`             | Auto-close brackets, quotes, parens    |
| `zsh-you-should-use`       | Reminds you of existing aliases        |
| `zsh-auto-notify`          | Desktop notification for long commands |
| `fast-syntax-highlighting` | Real-time command syntax highlighting  |

### Aliases

Each replacement only applies if the tool is installed.

| Alias  | Replacement                    |
| ------ | ------------------------------ |
| `ls`   | `eza` (icons, dirs first, git) |
| `cat`  | `bat` (plain, no pager)        |
| `less` | `bat` (full style, paged)      |
| `top`  | `btop`                         |
| `rm`   | `trash -v` (recoverable)       |
| `cd`   | `j` (zoxide, frecency-based)   |

Also: `cp -i` / `mv -i` (confirm overwrite), `mkdir -p`, `reload` (`exec zsh`), `copy` (xclip), `openports` (`ss -tulnp`), `checkcommand` (`whence -w`), `myip` (`whatsmyip`), `reboot` (`systemctl reboot`, no sudo needed), and the `ls` variants `ll`, `la`, `lt`, `lk`, `lx`, `lr`, `lw`, `lf`, `ldir`, `ltree`.

### Functions

| Function          | Description                                                                                                                                                          |
| ----------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `installpkg`      | `fzf` picker over repos + AUR, installs the selection (**Alt+i**)                                                                                                    |
| `removepkg`       | `fzf` picker over installed packages, removed with unneeded deps; preview shows reverse deps                                                                         |
| `updatepkg`       | Pick pending updates in `fzf` (TAB for several); AUR ones upgrade alone, official ones only all at once                                                              |
| `fzfkill`         | `fzf` process picker sorted by CPU, with signal choice                                                                                                               |
| `fzfdel`          | `fzf` file picker with eza / bat previews, moves selection to trash (**Alt+x**)                                                                                      |
| `extract <file>`  | Universal archive extractor (tar.*, zip, rar, 7z, gz, xz, zst, iso, deb, ...), falls back to bsdtar / 7z                                                             |
| `topdf`           | Convert `.docx` / `.pptx` in the current directory to PDF, then trash the originals                                                                                  |
| `serve [port]`    | HTTP server in the current directory. With the firewall on, asks whether to let other devices in (Tailscale only by default) and closes the port again when it stops |
| `whatsmyip`       | Show internal and external IP addresses                                                                                                                              |
| `weather [city]`  | Terminal weather forecast via `wttr.in`                                                                                                                              |
| `hb <file>`       | Upload a file to Hastebin and copy the URL (plain HTTP)                                                                                                              |
| `openremote`      | Open the current repo's `origin` URL in the browser                                                                                                                  |
| `portscan <host>` | Full TCP port scan via `nmap`                                                                                                                                        |
| `linutil`         | Run Chris Titus' Linux utility script (asks first)                                                                                                                   |
| `mkcd <dir>`      | Create a directory and `cd` into it                                                                                                                                  |
| `y [dir]`         | Open the `yazi` file manager; quitting with `q` leaves the shell in its folder (`Q` doesn't)                                                                         |
| `plasma-save`     | Save the KDE Plasma desktop into the konsave profile in this repo, then show which settings changed                                                                  |
| `cpg` / `mvg`     | Copy / move a file, then `cd` into the destination if it's a dir                                                                                                     |
| `up <n>`          | Go up N directory levels                                                                                                                                             |
| `gl` / `gs`       | Pretty git log (graph, all branches) / short git status                                                                                                              |
| `keybinds`        | Print the custom keybinding table below                                                                                                                              |

### Keybindings

| Key        | Action                                          |
| ---------- | ----------------------------------------------- |
| **Ctrl+f** | Zoxide interactive: fuzzy directory jump        |
| **Alt+i**  | `installpkg`: fuzzy package installer           |
| **Ctrl+r** | Atuin history search                            |
| **Ctrl+t** | Fuzzy file search (inserts path at cursor)      |
| **Ctrl+g** | Fuzzy directory search (inserts path at cursor) |
| **Alt+x**  | `fzfdel`: fuzzy file deletion                   |

---

## Other configs

- **Atuin** (`atuin/.config/atuin/config.toml`): syncs to a self-hosted server (edoras, over Tailscale at `http://100.85.9.75:8899`) every 5 minutes through a background daemon that starts itself, compact inline search UI, Enter runs the selected command (Tab to edit it first), and the up arrow only cycles through commands run in the current directory. A `history_filter` keeps commands with inline passwords, tokens or API keys (`curl -u user:pass`, `API_KEY=...`, `https://user:pass@host`, ...) out of the history entirely, on top of Atuin's built-in secrets filter.
- **Starship** (`starship/.config/starship.toml`): plain single-line prompt in mid-brightness contrasting colours, with extra context pushed to the right edge. Left: `user@host:` (󰣀 over SSH, red user as root), path with the repo root in bold, git branch / state / status / `+-` line counts, Python venv, a sudo-cached icon and a `❯` that turns red on failure. Right: exit code, duration of commands over 2s, background jobs, language versions (inside projects only), Docker/Kubernetes context, RAM and battery warnings, and the time.
- **Yazi** (`yazi/.config/yazi/`): terminal file manager, opened with `y`. Folders first, natural sort (file2 before file10), sizes on the right, hidden files shown (`.` toggles them). Files open in `$EDITOR` (micro). Extra shortcuts: `g m` movies, `g v` TV, `g s` network shares, `g .` dotfiles (on top of yazi's `g d` Downloads etc.). The theme uses the terminal palette; `theme.toml` recolours yazi's file-type icons to the nearest Alacritty colour so they match.
- **Yay** (`yay/.config/yay/config.json`): only the settings that differ from yay's defaults. No clean-build or diff menus when installing from the AUR, build files and build-only dependencies removed afterwards, and sudo kept alive during long builds. Note that `yay --save` rewrites this file with every setting.
- **yt-dlp** (`yt-dlp/.config/yt-dlp/config`): up to 1080p, preferring H.264 + AAC, merged to mp4 so it plays everywhere. Saves to `~/Downloads`, with playlist videos in a folder named after the playlist. Embeds metadata, chapters, the thumbnail (as jpg) and English subtitles; never overwrites, and downloads 4 fragments at once. Command-line options override it (e.g. `-f bestaudio`, `-P <dir>`).
- **Alacritty** (`alacritty/.config/alacritty/alacritty.toml`): JetBrainsMono Nerd Font 12, opacity 0.9, non-blinking beam cursor, starts maximized, 10,000-line scrollback, runs zsh. **Ctrl+Shift+Enter** opens a new window in the current folder. Colour scheme uses the same palette as the Starship prompt.
- **Tealdeer** (`tealdeer/.config/tealdeer/config.toml`): the `tldr` command. Page cache refreshes itself weekly; colours use the terminal's ANSI palette.
- **Tmux** (`tmux/.config/tmux/`): dark minimal theme with a centred window list. **`prefix + ?` opens a cheat sheet** of the common keys (`cheatsheet.txt`; tmux's full list moves to `prefix + F1`), and the status bar shows `PREFIX` while tmux waits for a key after Ctrl+b. Mouse support, windows and panes numbered from 1, 50,000-line scrollback, `prefix + r` reloads. Plugins via [TPM](https://github.com/tmux-plugins/tpm): `tmux-sensible`, `tmux-resurrect` + `tmux-continuum` (sessions saved and auto-restored) and `tmux-yank`.
- **Micro** (`micro/.config/micro/`): replaces nano. `terminal` colour scheme built from the 16 ANSI colours, so it follows the Alacritty palette like bat does. 4-space soft tabs (real tabs for Makefiles and Go, 2 spaces for YAML), auto-indent, soft wrap, trailing whitespace highlighted and trimmed on save (except Markdown), git change markers in the gutter, remembers cursor position and undo history, permanent backups in `~/.local/state/micro/backups`, and saving root-owned files asks for sudo. Copy uses the terminal clipboard (OSC 52), which works in Alacritty and through tmux. Keys are micro's defaults (Ctrl+S/Q/C/V/X/Z/Y/F) plus Ctrl+R replace, Ctrl+G go to line, F1 help, and Ctrl+Backspace / Ctrl+Delete delete a word like in zsh.
- **mpv** (`mpv/.config/mpv/`): [uosc](https://github.com/tomasklaen/uosc) controls and menus with [thumbfast](https://github.com/po5/thumbfast) seek previews (both from the AUR; thumbnails decode on the GPU), replacing mpv's built-in on-screen controller. Plays the rest of the folder automatically (next episode), and media keys, the Plasma media widget and KDE Connect control it via `mpv-mpris`. Vulkan `gpu-next` renderer on Wayland with Intel hardware decoding and the `high-quality` profile. HDR (HDR10, HLG, Dolby Vision) is handed straight to KWin, so it plays as real HDR when HDR is on in Display Settings and is tone-mapped otherwise; subtitles render at desktop white instead of full HDR brightness. Prefers English audio. Subtitles are set up (English, Noto Sans with an outline, matching `.srt` files load automatically) but off by default: only forced subtitles are picked, `j` cycles tracks and `v` shows or hides them. Resumes where you left off, stays on the last frame, uses a large cache for network shares, caps streams at 1080p, and saves PNG screenshots to `~/Pictures/Screenshots`. F5 / Shift+F5 switch the battery-saving profile, F6 / Shift+F6 motion interpolation.
- **Bat** (`bat/.config/bat/config`): `ansi` theme so it follows the terminal colours, line numbers + git changes + header by default, 4-space tabs.
- **Fastfetch** (`fastfetch/.config/fastfetch/config.jsonc`): boxed layout covering hardware, OS, software and uptime, plus an "OS Age" field from the root filesystem's creation date.
- **Konsave** (`konsave/.config/konsave/conf.yaml`): saves the KDE Plasma desktop (theme, panels and widgets, KWin, shortcuts, input, lock screen, power, GTK theme, wallpaper) as the `plasma` profile in `konsave/.config/konsave/profiles/plasma`. `install.sh` links that folder into `~/.config/konsave/profiles` and offers to apply it. After changing desktop settings, run `konsave -s plasma -f` to save them into the repo; `konsave -a plasma` applies it (then log out and back in). Sessions and monitor layout are left out on purpose.
- **SSH** (`ssh/.ssh/config`): client defaults only, no hosts or keys. Keepalives, connection reuse (`ControlMaster`, 10 min persist), `accept-new` host keys, hashed `known_hosts`, keys added to the agent on first use, no agent/X11 forwarding. Machine-specific hosts go in `~/.ssh/config.d/` (untracked), which takes priority.

---

## Network shares

The SMB shares in [`shares.txt`](shares.txt) are mounted from the home server's Tailscale address, so they work from anywhere. `install.sh`:

- Enables `tailscaled` and offers to run `tailscale up` if this machine isn't logged in yet
- Creates `/etc/samba/credentials` (readable by root only) by asking for the SMB username and password, if it doesn't exist. Login details never go in the repo
- Writes the shares into `/etc/fstab` between `# BEGIN dotfiles shares` and `# END dotfiles shares`. Only that block is ever replaced, so the machine's own disks are left alone. Lines for the same mount points that were added by hand are taken over. The old `fstab` is backed up and the new one is checked with `findmnt --verify` first

Shares mount the first time something opens them (not at boot), unmount after 10 idle minutes, and give up after 10 seconds instead of hanging when the server can't be reached. To add or remove a share, edit `shares.txt` and re-run `install.sh`.

---

## Repository structure

```text
~/.dotfiles/
├── .github/        # CI: shellcheck, zsh/tmux/ssh/config checks, keybinding sync, stow dry run
├── install.sh      # Setup script
├── packages.txt    # Packages installed by install.sh
├── shares.txt      # SMB shares mounted by install.sh
├── alacritty/      # Terminal emulator
├── atuin/          # Shell history sync
├── bat/            # cat replacement
├── fastfetch/      # System info display
├── konsave/        # KDE Plasma desktop profile
├── micro/          # Text editor
├── mpv/            # Video player
├── ssh/            # SSH client
├── starship/       # Shell prompt
├── tealdeer/       # tldr pages
├── tmux/           # Terminal multiplexer
├── yay/            # AUR helper
├── yazi/           # File manager
├── yt-dlp/         # Video downloader
└── zsh/            # Zsh shell
```

---

*Disclaimer: This README was mostly generated by AI because I hate making READMEs.*
