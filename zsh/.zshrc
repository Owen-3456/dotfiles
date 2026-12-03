#!/usr/bin/env zsh

# =========================
# Core: environment & shell
# =========================

# History configuration
# Atuin is the single source of truth for shell history (recording, search,
# cross-machine sync). Keep only a small in-memory buffer for things that
# read zsh's own history array (e.g. autosuggestions) — don't persist a
# separate .zsh_history file, since that would just duplicate Atuin's DB.
unset HISTFILE
export HISTSIZE=10000
export SAVEHIST=0
setopt HIST_IGNORE_SPACE     # ignore commands starting with space (Atuin honours this too)

# Interactive shell options
if [[ -o interactive ]]; then
    setopt CORRECT             # spelling correction for commands (like cdspell)
    setopt GLOBSTAR_SHORT      # ** for recursive globbing (like bash globstar)
    setopt INTERACTIVE_COMMENTS # allow comments in interactive shell
    setopt NO_BEEP             # visible bell equivalent — just disable beep
    stty -ixon                 # disable Ctrl+S/Ctrl+Q flow control
fi

# XDG Base Directories
export XDG_DATA_HOME="$HOME/.local/share"
export XDG_CONFIG_HOME="$HOME/.config"
export XDG_STATE_HOME="$HOME/.local/state"
export XDG_CACHE_HOME="$HOME/.cache"

# Misc environment
export EDITOR=micro
export VISUAL="code -w"

# Path setup (idempotent additions)
typeset -U path  # unique entries only
path+=(
    "$HOME/.local/bin"
    "$HOME/.cargo/bin"
    /var/lib/flatpak/exports/bin
    "$HOME/.local/share/flatpak/exports/bin"
)
export PATH

# =========================
# Zinit plugin manager
# =========================
ZINIT_HOME="${XDG_DATA_HOME:-$HOME/.local/share}/zinit/zinit.git"
if [[ ! -d "$ZINIT_HOME" ]]; then
    echo "Installing zinit..."
    mkdir -p "$(dirname "$ZINIT_HOME")"
    git clone https://github.com/zdharma-continuum/zinit.git "$ZINIT_HOME" 2>/dev/null
fi
source "${ZINIT_HOME}/zinit.zsh"

# =========================
# Completion
# =========================
autoload -Uz compinit
[[ -d "${XDG_CACHE_HOME:-$HOME/.cache}/zsh" ]] || mkdir -p "${XDG_CACHE_HOME:-$HOME/.cache}/zsh"
compinit -d "${XDG_CACHE_HOME:-$HOME/.cache}/zsh/zcompdump-$ZSH_VERSION"

# Case-insensitive completion (like bash set completion-ignore-case on)
zstyle ':completion:*' matcher-list 'm:{a-zA-Z}={A-Za-z}'
# Show all completions immediately (like bash show-all-if-ambiguous)
setopt NO_LIST_AMBIGUOUS
# Group completions by type
zstyle ':completion:*' group-name ''
zstyle ':completion:*:descriptions' format '%B%d%b'
# Use menu selection
zstyle ':completion:*' menu select

# Zinit plugins
# Order matters: fzf-tab must load after compinit but before plugins that wrap
# widgets (autosuggestions, autopair, syntax highlighting).
zinit light zsh-users/zsh-completions               # extra completion definitions
zinit light Aloxaf/fzf-tab                           # fzf-based tab completion
zinit light zsh-users/zsh-autosuggestions            # fish-like autosuggestions
zinit light hlissner/zsh-autopair                    # auto-close brackets, quotes, parens
zinit light MichaelAquilina/zsh-you-should-use       # reminds you of existing aliases
zinit light MichaelAquilina/zsh-auto-notify          # desktop notifications for long commands
zinit light zdharma-continuum/fast-syntax-highlighting   # fast command syntax highlighting (must be last)
# Note: history-search-multi-word was removed — Atuin's own search (Ctrl+R) replaces it

# zsh-autosuggestions configuration
# (`atuin init zsh` below prepends its own "atuin" strategy to this list)
export ZSH_AUTOSUGGEST_STRATEGY=(history completion)
export ZSH_AUTOSUGGEST_BUFFER_MAX_SIZE=20

# zsh-auto-notify configuration - ignore interactive/long-running commands
export AUTO_NOTIFY_IGNORE=(
    "npm" "yarn" "pnpm" "bun" "deno"                    # Node package managers (interactive dev servers)
    "tmux" "screen" "byobu"                             # Terminal multiplexers
    "ssh" "mosh" "telnet"                               # Remote connections
    "vi" "vim" "nvim" "nano" "micro" "emacs" "code" "opencode"  # Editors
    "less" "more" "man" "tldr" "bat"                    # Pagers/viewers
    "htop" "btop" "top" "watch"                         # System monitors
    "python" "python3" "node" "irb" "ruby"              # REPLs
    "tig" "lazygit"                                     # Git interactive tools (git itself removed)
    "fzf" "ranger" "mc" "nnn" "lf" "yazi" "y"           # File managers
    "music" "mpv" "vlc" "ffplay"                        # Media players
    "serve"                                             # Custom interactive functions
    "installpkg" "updatepkg" "removepkg"                # Interactive custom functions
)

# fzf-tab configuration
zstyle ':fzf-tab:*' fzf-command fzf
zstyle ':fzf-tab:*' switch-group ',' '.'
zstyle ':fzf-tab:complete:cd:*' fzf-preview 'eza -1 --color=always $realpath 2>/dev/null || ls -1 --color=always $realpath'
zstyle ':fzf-tab:complete:*:*' fzf-preview 'if [[ -d $realpath ]]; then eza -1 --color=always $realpath 2>/dev/null || ls -1 --color=always $realpath; elif [[ -f $realpath ]]; then bat --color=always --style=numbers --line-range=:500 $realpath 2>/dev/null || cat $realpath; fi'

# FZF defaults: shared look for every picker, and fd for file/dir listing
export FZF_DEFAULT_OPTS="--layout=reverse --border --info=inline --cycle"
if (( $+commands[fd] )); then
    export FZF_DEFAULT_COMMAND="fd --type f --hidden --exclude .git"
    export FZF_CTRL_T_COMMAND="fd --hidden --exclude .git"
    export FZF_ALT_C_COMMAND="fd --type d --hidden --exclude .git"
fi
export FZF_CTRL_T_OPTS="--preview 'bat --color=always --style=numbers --line-range=:500 {} 2>/dev/null || eza -1 --color=always {} 2>/dev/null'"
export FZF_ALT_C_OPTS="--preview 'eza -1 --color=always {} 2>/dev/null || ls -1 {}'"

# FZF shell integration (provides Ctrl+R, Ctrl+T, Alt+C keybindings)
if (( $+commands[fzf] )); then
    eval "$(fzf --zsh)"
fi

# =========================
# Colors and pager settings
# =========================
export CLICOLOR=1
export LS_COLORS='no=00:fi=00:di=00;34:ln=01;36:pi=40;33:so=01;35:do=01;35:bd=40;33;01:cd=40;33;01:or=40;31;01:ex=01;32:*.tar=01;31:*.tgz=01;31:*.arj=01;31:*.taz=01;31:*.lzh=01;31:*.zip=01;31:*.z=01;31:*.Z=01;31:*.gz=01;31:*.bz2=01;31:*.deb=01;31:*.rpm=01;31:*.jar=01;31:*.jpg=01;35:*.jpeg=01;35:*.gif=01;35:*.bmp=01;35:*.pbm=01;35:*.pgm=01;35:*.ppm=01;35:*.tga=01;35:*.xbm=01;35:*.xpm=01;35:*.tif=01;35:*.tiff=01;35:*.png=01;35:*.mov=01;35:*.mpg=01;35:*.mpeg=01;35:*.avi=01;35:*.fli=01;35:*.gl=01;35:*.dl=01;35:*.xcf=01;35:*.xwd=01;35:*.ogg=01;35:*.mp3=01;35:*.wav=01;35:*.xml=00;31:'
zstyle ':completion:*' list-colors "${(s.:.)LS_COLORS}"

# =========================
# Aliases
# =========================
# Core aliases
alias cp='cp -i'
alias mv='mv -i'
(( $+commands[trash] )) && alias rm='trash -v'
alias mkdir='mkdir -p'
(( $+commands[micro] )) && alias nano='micro'  # muscle memory

# Enhanced ls variants using eza (with fallback to ls)
if (( $+commands[eza] )); then
    alias ls='eza --group-directories-first --icons --git'                          # compact, no hidden
    alias ll='eza -l --group-directories-first --icons --git'                       # long listing, no hidden
    alias la='eza -la --group-directories-first --icons --git'                      # long listing + hidden
    alias lt='eza -la --sort=modified --group-directories-first --icons --git'      # sort by modified time
    alias lk='eza -la --sort=size --group-directories-first --icons --git'          # sort by size
    alias lx='eza -la --sort=ext --group-directories-first --icons --git'           # sort by extension
    alias lr='eza -la --recurse --group-directories-first --icons --git'            # recursive
    alias lw='eza -a --group-directories-first --icons --git'                       # compact + hidden
    alias lf='eza -la --icons --git -f'                                             # files only
    alias ldir='eza -la --icons --git -D'                                           # directories only
    alias ltree='eza -la --tree --group-directories-first --icons --git'            # tree view
else
    alias ls='command ls --color=auto'                                        # compact, no hidden
    alias ll='command ls -lh --color=auto'                                    # long listing, no hidden
    alias la='command ls -lAh --color=auto'                                   # long listing + hidden
    alias lt='command ls -lAht --color=auto'                                  # sort by modified time
    alias lk='command ls -lAhS --color=auto'                                 # sort by size
    alias lx='command ls -lAhXB --color=auto'                                # sort by extension
    alias lr='command ls -lAhR --color=auto'                                 # recursive
    alias lw='command ls -xA --color=auto'                                   # compact + hidden
    alias lf="command ls -lAh --color=auto | command grep -v '^d'"           # files only
    alias ldir="command ls -la --color=auto | command grep '^d'"             # directories only
fi
(( $+commands[btop] )) && alias top='btop'
alias wget='wget --show-progress --progress=bar:force:noscroll'

# Bat aliases for syntax highlighting
if (( $+commands[bat] )); then
    alias cat='bat --style=plain --paging=never'
    alias less='bat --style=full --paging=always'
    export MANPAGER="sh -c 'col -bx | bat -l man -p'"
fi

# Grep: always use color (ripgrep available as 'rg')
alias grep='/usr/bin/grep --color=auto'

# System aliases
alias reboot='systemctl reboot'  # no sudo needed for the logged-in user
alias reload='exec zsh'

# Git functions (more flexible than aliases)
gl() {
    git log --oneline --graph --decorate --all --color=always "$@" | command less -R  # real less: the less alias is bat, which has no -R
}

gs() {
    git -c color.status=always status --short --branch "$@"
}

# Utility aliases
linutil() {
    echo "This will download and run a remote script from https://christitus.com/linux"
    read "ans?Continue? (y/N): "
    if [[ $ans =~ ^[Yy]$ ]]; then
        curl -fsSL https://christitus.com/linux | sh
    else
        echo "Cancelled."
    fi
}
alias checkcommand="whence -w"
alias openports='ss -tulnp'
alias myip="whatsmyip"
(( $+commands[xclip] )) && alias copy='xclip -selection clipboard'

# =========================
# Package helpers
# =========================

# AUR helper: yay if installed, otherwise plain pacman.
# Resolved once at startup so it can also be interpolated into fzf preview strings.
if (( $+commands[yay] )); then
    _AUR_HELPER=yay
else
    _AUR_HELPER=""
fi

# Install one or more packages via the AUR helper, falling back to pacman.
# Usage: _pkg_install pkg1 [pkg2 ...]
_pkg_install() {
    if [[ -n "$_AUR_HELPER" ]]; then
        $_AUR_HELPER -S --noconfirm "$@"
    else
        sudo pacman -S --noconfirm "$@"
    fi
}

# Check that a command is available, printing an error if not.
# Usage: _require_cmd cmd_name || return 1
_require_cmd() {
    if ! (( $+commands[$1] )); then
        echo "Error: $1 is required but not installed. Please install $1 first."
        return 1
    fi
}

# =========================
# UI helpers (spinner, status messages)
# =========================
# Symbols
_TICK='\033[0;32m\033[1m\u2713\033[0m'
_CROSS='\033[0;31m\033[1m\u2717\033[0m'
_ARROW='\033[0;36m\033[1m\u203a\033[0m'
_WARN_SYM='\033[1;33m\033[1m!\033[0m'
_DIM='\033[2m'
_BOLD='\033[1m'
_CYAN='\033[0;36m'
_GREEN='\033[0;32m'
_RED='\033[0;31m'
_YELLOW='\033[1;33m'
_RC='\033[0m'

_ui_ok()   { echo -e "       ${_TICK} $*"; }
_ui_fail() { echo -e "       ${_CROSS} $*"; }
_ui_info() { echo -e "       ${_ARROW} $*"; }
_ui_warn() { echo -e "       ${_WARN_SYM} ${_YELLOW}$*${_RC}"; }

_UI_STEP=0
_UI_TOTAL=0
_ui_step() {
    ((_UI_STEP++)) || true
    echo ""
    echo -e "  ${_BOLD}${_CYAN}[${_UI_STEP}/${_UI_TOTAL}]${_RC} ${_BOLD}$*${_RC}"
}

# Spinner: rotating line animation running in background
__spinner_pid=""
_start_spinner() {
    local msg="$1"
    # Disable job control monitoring to prevent "terminated" messages
    setopt local_options no_monitor
    {
        local frames=('|' '/' '-' '\')
        local i=0
        while true; do
            printf "\r       \033[0;36m%s\033[0m \033[2m%s\033[0m" "${frames[$((i + 1))]}" "$msg"
            i=$(( (i + 1) % ${#frames[@]} ))
            sleep 0.08
        done
    } &
    __spinner_pid=$!
    disown
}

_stop_spinner() {
    if [[ -n "$__spinner_pid" ]]; then
        kill "$__spinner_pid" 2>/dev/null || true
        wait "$__spinner_pid" 2>/dev/null || true
        __spinner_pid=""
    fi
    printf "\r\033[K"
}

# =========================
# Functions
# =========================
# Extract: unpack archives into the current directory.
# Single-file compressors keep the original (-k). Anything unrecognised falls
# back to bsdtar (part of libarchive, which pacman depends on) and then 7z.
extract() {
    if (( $# == 0 )); then
        echo "Usage: extract <archive> [archive ...]"
        return 1
    fi

    local archive rc=0
    for archive in "$@"; do
        if [[ ! -f "$archive" ]]; then
            echo "'$archive' is not a valid file!"
            rc=1
            continue
        fi

        # Match on the lowercased name so FILE.ZIP etc. work too
        case "${archive:l}" in
        *.tar|*.tar.gz|*.tgz|*.tar.bz2|*.tbz|*.tbz2|*.tar.xz|*.txz|*.tar.zst|*.tzst|*.tar.lz|*.tar.lzma|*.tar.lz4)
            tar -xvf "$archive" ;;  # GNU tar detects the compression itself
        *.gz)   gunzip -k "$archive" ;;
        *.bz2)  bunzip2 -k "$archive" ;;
        *.xz)   unxz -k "$archive" ;;
        *.lzma) unlzma -k "$archive" ;;
        *.zst)  unzstd "$archive" ;;
        *.lz4)  unlz4 "$archive" ;;
        *.z)    uncompress -c "$archive" > "${archive%.[Zz]}" ;;
        *.zip|*.jar|*.apk|*.whl) unzip "$archive" ;;
        *.rar)  unrar x "$archive" ;;
        *.7z)   7z x "$archive" ;;
        *.deb|*.iso|*.cpio|*.xar|*.cab) bsdtar -xvf "$archive" ;;
        *)
            if (( $+commands[bsdtar] )) && bsdtar -tf "$archive" &>/dev/null; then
                bsdtar -xvf "$archive"
            elif (( $+commands[7z] )); then
                7z x "$archive"
            else
                echo "don't know how to extract '$archive'..."
                false
            fi
            ;;
        esac || rc=1
    done
    return $rc
}

# Cpg: copy a file then cd into the destination if it's a directory
cpg() {
    if [[ -d "$2" ]]; then
        command cp "$1" "$2" && builtin cd "$2"
    else
        command cp "$1" "$2"
    fi
}

# Mvg: move a file then cd into the destination if it's a directory
mvg() {
    if [[ -d "$2" ]]; then
        command mv "$1" "$2" && builtin cd "$2"
    else
        command mv "$1" "$2"
    fi
}

# Mkcd: create a directory (parents) then cd into it
mkcd() {
    command mkdir -p "$1" && builtin cd "$1"
}

# Up: go up N directory levels (e.g., up 3)
up() {
    local levels=${1:-1}
    local dir_path=""
    for ((i = 0; i < levels; i++)); do
        dir_path="../$dir_path"
    done
    builtin cd "${dir_path%/}" || return 1
}

# Whatsmyip: show internal (active interface) and external IPv4
whatsmyip() {
    echo -n "Internal IP: "
    if (( $+commands[ip] )); then
        ip -4 route get 1 2>/dev/null | awk '{print $7; exit}'
    elif (( $+commands[hostname] )) && hostname -I >/dev/null 2>&1; then
        hostname -I | awk '{print $1}'
    else
        echo "Unknown"
    fi
    echo -n "External IP: "
    curl -4 -s --connect-timeout 5 --max-time 10 ifconfig.me || echo "Unknown"
}

# Portscan: quick TCP port scan on a target using nmap
portscan() {
    _require_cmd nmap || return 1
    if [[ -z "$1" ]]; then
        echo "Usage: portscan <host>"
        return 1
    fi
    nmap -p- "$1" 2>/dev/null
}

# Hb: upload a file to hastebin-like service and print URL
# Hastebin instance hosted by Chris Titus (https://christitus.com/)
# NOTE: This endpoint only supports HTTP. HTTPS is not available for this service.
hb() {
    _require_cmd jq || return 1
    _require_cmd curl || return 1
    if [[ $# -eq 0 ]]; then
        echo "No file path specified."
        return
    elif [[ ! -f "$1" ]]; then
        echo "File path does not exist."
        return
    fi
    local uri="http://bin.christitus.com/documents"
    local response
    response=$(curl -s --connect-timeout 5 --max-time 30 -X POST -d @"$1" "$uri")
    if [[ $? -eq 0 ]] && [[ -n "$response" ]]; then
        local hasteKey
        hasteKey=$(echo "$response" | jq -r '.key' 2>/dev/null)
        if [[ -z "$hasteKey" ]] || [[ "$hasteKey" = "null" ]]; then
            echo "Failed to parse response from server."
            return 1
        fi
        local url="http://bin.christitus.com/$hasteKey"
        if (( $+commands[xclip] )); then
            echo "$url" | xclip -selection clipboard
            echo "$url - Copied to clipboard."
        else
            echo "$url"
        fi
    else
        echo "Failed to upload the document."
    fi
}

# Serve: start a temporary HTTP server in the current directory. When the ufw
# firewall is on, asks whether to let other devices in (Tailscale only by
# default) and closes the port again when the server stops, even on Ctrl+C.
serve() {
    local port="${1:-8000}" lan_ip ts_ip fw rule
    local -a fw_rules

    if (( $+commands[ip] )); then
        lan_ip=$(ip -4 route get 1 2>/dev/null | awk '{print $7; exit}')
    elif (( $+commands[hostname] )); then
        lan_ip=$(hostname -I 2>/dev/null | awk '{print $1}')
    fi
    (( $+commands[tailscale] )) && ts_ip=$(tailscale ip -4 2>/dev/null | head -1)

    # Which addresses other devices can actually reach
    local lan_open=1 ts_open=1
    if systemctl is-active --quiet ufw 2>/dev/null; then
        lan_open=0 ts_open=0
        echo "The firewall (ufw) blocks other devices from reaching port $port."
        read "fw?Allow it while the server runs? [t]ailscale only (default) / [a]ll networks / [n]o: "
        case "$fw" in
        a|A) fw_rules=("$port/tcp") ;;
        n|N) ;;
        *)
            if [[ -n "$ts_ip" ]]; then
                fw_rules=("in on tailscale0 to any port $port proto tcp")
            else
                echo "Tailscale isn't connected, so the port stays closed."
            fi
            ;;
        esac
        for rule in "${fw_rules[@]}"; do
            if sudo ufw allow ${=rule} >/dev/null; then
                [[ "$rule" == in\ on\ tailscale0* ]] && ts_open=1 || { lan_open=1; ts_open=1; }
            else
                echo "Couldn't open the port in ufw."
                fw_rules=()
            fi
        done
    fi

    local -a lines=("  Local:     http://localhost:${port}")
    (( lan_open )) && [[ -n "$lan_ip" ]] && lines+=("  Network:   http://${lan_ip}:${port}")
    (( ts_open )) && [[ -n "$ts_ip" ]] && lines+=("  Tailscale: http://${ts_ip}:${port}")
    lines+=("  Dir:       $(pwd)")
    local title="  HTTP Server" line

    # Size the box to the longest line
    local max_len=${#title}
    for line in "${lines[@]}"; do
        (( ${#line} > max_len )) && max_len=${#line}
    done
    max_len=$((max_len + 2))
    local border=$(printf '%.0s─' {1..$max_len})
    echo ""
    printf '┌%s┐\n' "$border"
    printf '│%-*s│\n' "$max_len" "$title"
    printf '├%s┤\n' "$border"
    for line in "${lines[@]}"; do printf '│%-*s│\n' "$max_len" "$line"; done
    printf '└%s┘\n' "$border"

    # Copy the most useful reachable link: Tailscale if that's all that's open
    local url="http://localhost:${port}"
    (( lan_open )) && [[ -n "$lan_ip" ]] && url="http://${lan_ip}:${port}"
    (( ts_open && ! lan_open )) && [[ -n "$ts_ip" ]] && url="http://${ts_ip}:${port}"
    if (( $+commands[xclip] )); then
        echo -n "$url" | xclip -selection clipboard
        echo "Copied $url to clipboard"
    fi

    echo ""
    echo "Press Ctrl+C to stop the server"
    echo ""
    echo "Logs:"
    echo ""

    # Start the server (python3, then python, then php); always close the port after
    {
        if (( $+commands[python3] )); then
            python3 -m http.server "$port"
        elif (( $+commands[python] )); then
            python -m SimpleHTTPServer "$port"
        elif (( $+commands[php] )); then
            php -S "0.0.0.0:${port}"
        else
            echo "Error: No suitable HTTP server found (python3, python, or php required)"
            return 1
        fi
    } always {
        for rule in "${fw_rules[@]}"; do
            sudo ufw delete allow ${=rule} >/dev/null && echo "Closed port $port in the firewall"
        done
    }
}

# Installpkg: pick packages with fzf, then install them directly.
# Runs the package manager in the foreground so its output and any prompts are visible.
installpkg() {
    _require_cmd fzf || return 1

    local list_cmd preview_cmd header
    if [[ -n "$_AUR_HELPER" ]]; then
        list_cmd=("$_AUR_HELPER" -Slq)
        preview_cmd="$_AUR_HELPER -Si {1} 2>/dev/null | head -40"
        header="Select packages to install from repos + AUR (TAB to multi-select, ENTER to confirm)"
    else
        list_cmd=(pacman -Slq)
        preview_cmd='pacman -Si {1} 2>/dev/null | head -40'
        header="Select packages to install from repos (TAB to multi-select, ENTER to confirm)"
    fi

    local selected
    selected=$("${list_cmd[@]}" 2>/dev/null | fzf --multi \
        --header="$header" \
        --preview "$preview_cmd" \
        --preview-window=right:60%:wrap)

    if [[ -z "$selected" ]]; then
        echo "No packages selected."
        return 0
    fi

    local -a pkgs
    pkgs=("${(f)selected}")

    echo "Installing: ${pkgs[*]}"
    _pkg_install "${pkgs[@]}"
}

# Removepkg: pick installed packages with fzf, then remove them directly.
# Runs pacman in the foreground so its output and any prompts are visible.
removepkg() {
    _require_cmd fzf || return 1

    local selected
    selected=$(pacman -Qq 2>/dev/null | fzf --multi \
        --header="Select packages to remove (TAB to multi-select, ENTER to confirm)" \
        --preview 'pacman -Qi {1} 2>/dev/null | head -20; echo "\n--- Reverse deps ---"; pactree -r {1} 2>/dev/null | head -10' \
        --preview-window=right:60%:wrap)

    if [[ -z "$selected" ]]; then
        echo "No packages selected."
        return 0
    fi

    local -a pkgs
    pkgs=("${(f)selected}")

    echo "Removing: ${pkgs[*]}"
    sudo pacman -Rns --noconfirm "${pkgs[@]}"
}

# Updatepkg: pick pending updates in fzf (TAB for several) and upgrade them.
# The list is checked against a freshly synced temporary copy of the package
# database (checkupdates), so it's current without touching the real one.
# Arch doesn't support upgrading only some official packages (a partial
# upgrade can break shared libraries), so picking any official package offers
# upgrading all of them. AUR packages can be upgraded one by one, but only once
# the official packages are up to date, so that's done first when needed.
updatepkg() {
    _require_cmd fzf || return 1
    _require_cmd checkupdates || return 1

    echo "Checking for updates..."
    local -a repo aur
    repo=("${(@f)$(checkupdates 2>/dev/null)}")
    [[ -n "$_AUR_HELPER" ]] && aur=("${(@f)$($_AUR_HELPER -Qua 2>/dev/null)}")
    repo=(${repo:#}) aur=(${aur:#})  # drop empty lines

    if (( ${#repo} + ${#aur} == 0 )); then
        echo "System already up to date."
        return 0
    fi

    # One line per update, tagged with where it comes from: "repo  name  1.0 -> 1.1"
    local -a lines
    local l
    for l in "${repo[@]}"; do lines+=("repo  $l"); done
    for l in "${aur[@]}"; do lines+=("aur   $l"); done

    local preview="pacman -Si {2} 2>/dev/null | head -40"
    [[ -n "$_AUR_HELPER" ]] && preview="if [[ {1} == aur ]]; then $_AUR_HELPER -Si {2}; else pacman -Si {2}; fi 2>/dev/null | head -40"

    local selected
    selected=$(printf '%s\n' "${lines[@]}" | fzf --multi \
        --header="${#repo} official + ${#aur} AUR update(s). TAB to select, Ctrl+A for all, ENTER to upgrade" \
        --bind 'ctrl-a:select-all' \
        --preview "$preview" \
        --preview-window=right:60%:wrap)
    if [[ -z "$selected" ]]; then
        echo "No packages selected."
        return 0
    fi

    local -a picked_repo picked_aur
    local src name
    while read -r src name _; do
        [[ $src == repo ]] && picked_repo+=("$name") || picked_aur+=("$name")
    done <<< "$selected"

    # Official packages are all-or-nothing, and AUR builds need them current first
    if (( ${#repo} )); then
        local why ans
        if (( ${#picked_repo} )); then
            why="Official packages can only be upgraded together (upgrading some can break others)."
        else
            why="The AUR packages need the ${#repo} pending official update(s) installed first."
        fi
        echo "$why"
        read "ans?Upgrade all ${#repo} official package(s) now? [Y/n] "
        if [[ -n "$ans" && "$ans" != [Yy]* ]]; then
            echo "Cancelled; nothing was upgraded."
            return 0
        fi
        sudo pacman -Syu || return 1
    elif (( ${#picked_aur} )); then
        # Nothing official was pending; -Syu (not -Sy) still syncs the database
        # without risking a partial upgrade if an update landed just now
        sudo pacman -Syu || return 1
    fi

    if (( ${#picked_aur} )); then
        echo "Upgrading from the AUR: ${picked_aur[*]}"
        $_AUR_HELPER -S --needed "${picked_aur[@]/#/aur/}"
    fi
}

# Fzfkill: interactively search and kill processes with fzf
fzfkill() {
    _require_cmd fzf || return 1

    local pids
    pids=$(ps -eo pid,user,%cpu,%mem,comm --sort=-%cpu | sed 1d |
        fzf --multi --header="Select processes to kill (TAB for multi-select, ENTER to confirm)" \
            --preview 'ps -fp {1} 2>/dev/null' \
            --preview-window=right:50%:wrap | awk '{print $1}')

    if [[ -n "$pids" ]]; then
        echo "Selected PIDs: $pids"
        read "sig?Signal? [t]erm (default) / [k]ill / [number]: "
        local signal
        case "$sig" in
        k|K)       signal="-9" ;;
        [0-9]*)    signal="-$sig" ;;
        *)         signal="-15" ;;
        esac
        read "confirm?Send signal $signal to these processes? (y/N): "
        if [[ $confirm =~ ^[Yy]$ ]]; then
            echo "$pids" | xargs -r kill "$signal" && echo "Signal sent successfully" || echo "Failed to signal some processes"
        else
            echo "Operation cancelled"
        fi
    else
        echo "No processes selected"
    fi
}

# Y: open yazi, and cd to wherever it was when you quit with q (Q quits without
# changing directory). command rm / builtin cd skip the trash and zoxide aliases.
y() {
    _require_cmd yazi || return 1
    local tmp cwd
    tmp=$(mktemp -t yazi-cwd.XXXXXX)
    yazi "$@" --cwd-file="$tmp"
    IFS= read -r -d '' cwd < "$tmp"
    [[ -n "$cwd" && "$cwd" != "$PWD" ]] && builtin cd -- "$cwd"
    command rm -f -- "$tmp"
}

# Plasma-save: save the current KDE Plasma desktop into the dotfiles' konsave
# profile, then show which settings changed (commit them as usual)
plasma-save() {
    _require_cmd konsave || return 1
    konsave -s plasma -f || return 1
    git -C ~/.dotfiles status --short -- konsave
}

# Openremote: open the current git origin remote URL in default browser
openremote() {
    local url
    url=$(git remote get-url origin 2>/dev/null) || {
        echo "No remote found"
        return 1
    }
    # Convert SSH URLs to HTTPS so the browser can open them
    url=$(echo "$url" | sed -e 's|^git@\(.*\):\(.*\)$|https://\1/\2|' -e 's|\.git$||')
    xdg-open "$url"
}

# Weather: get weather for a city (default: auto-detect location)
weather() {
    curl -s --connect-timeout 5 --max-time 15 "wttr.in/${1:-}"
}

# Topdf: convert docx/pptx files to PDF in current directory
topdf() {
    _require_cmd libreoffice || return 1
    _require_cmd fzf || return 1

    local log_file
    log_file=$(mktemp /tmp/topdf-XXXXXX.log)
    trap '_stop_spinner; trap - INT; trap - EXIT; return 130' INT
    trap '_stop_spinner; trap - INT; trap - EXIT' EXIT

    # Find all convertible files
    local files=()
    local f
    for f in ./*.docx(N) ./*.pptx(N); do
        files+=("$f")
    done

    if [[ ${#files[@]} -eq 0 ]]; then
        echo ""
        _ui_info "No .docx or .pptx files found in current directory"
        echo ""
        return 0
    fi

    # Header
    echo ""
    echo -e "  ${_BOLD}Convert to PDF${_RC} ${_DIM}| ${#files[@]} file(s) found | log: ${log_file}${_RC}"
    echo -e "  ${_DIM}──────────────────────────────────────${_RC}"

    # List files
    echo ""
    local i=1
    for f in "${files[@]}"; do
        echo -e "    ${_DIM}$i.${_RC} ${f:t}"
        ((i++))
    done

    # Show options based on number of files
    echo ""
    local to_convert=()

    if [[ ${#files[@]} -eq 1 ]]; then
        # Only one file - show simplified options
        echo -e "  ${_CYAN}Options:${_RC}"
        echo -e "    ${_DIM}[a]${_RC} Convert file"
        echo -e "    ${_DIM}[c]${_RC} Cancel"
        echo ""
        read "choice?  Choose option: "

        case "$choice" in
            a|A|"")
                to_convert=("${files[@]}")
                ;;
            c|C|*)
                echo ""
                _ui_info "Cancelled"
                echo ""
                return 0
                ;;
        esac
    else
        # Multiple files - show all options
        echo -e "  ${_CYAN}Options:${_RC}"
        echo -e "    ${_DIM}[a]${_RC} Convert all"
        echo -e "    ${_DIM}[s]${_RC} Select specific files (fzf)"
        echo -e "    ${_DIM}[c]${_RC} Cancel"
        echo ""
        read "choice?  Choose option: "

        case "$choice" in
            a|A|"")
                to_convert=("${files[@]}")
                ;;
            s|S)
                # Use fzf for file selection
                local selected
                selected=$(printf '%s\n' "${files[@]}" | sed 's|^\./||' | fzf --multi \
                    --header="Select files to convert (TAB for multi-select, ENTER to confirm)" \
                    --preview 'file {}' \
                    --preview-window=right:40%:wrap)

                if [[ -z "$selected" ]]; then
                    echo ""
                    _ui_info "No files selected"
                    echo ""
                    return 0
                fi

                # Convert selected basenames back to full paths
                local line
                for line in "${(f)selected}"; do
                    to_convert+=("./$line")
                done
                ;;
            c|C|*)
                echo ""
                _ui_info "Cancelled"
                echo ""
                return 0
                ;;
        esac
    fi

    # Set up UI
    _UI_STEP=0
    _UI_TOTAL=${#to_convert[@]}

    # Convert files
    echo ""
    local converted=0
    local failed=0

    for f in "${to_convert[@]}"; do
        _ui_step "Converting ${f:t}"
        local dirname="${f:h}"

        _start_spinner "Converting to PDF"
        echo "=== $(date '+%H:%M:%S') :: ${f:t} ===" >> "$log_file"
        if libreoffice --headless --convert-to pdf "$f" --outdir "$dirname" >> "$log_file" 2>&1; then
            _stop_spinner
            if { (( $+commands[trash] )) && command trash "$f" 2>/dev/null; } || command rm "$f" 2>/dev/null; then
                _ui_ok "Converted and moved original to trash"
                ((converted++))
            else
                _ui_warn "Converted but failed to remove original"
                ((converted++))
            fi
        else
            _stop_spinner
            _ui_fail "Conversion failed"
            ((failed++))
        fi
    done

    # Summary
    echo ""
    echo -e "  ${_GREEN}${_BOLD}──────────────────────────────────────${_RC}"
    echo -e "  ${_GREEN}${_BOLD}  Done!${_RC}"
    echo -e "  ${_GREEN}${_BOLD}──────────────────────────────────────${_RC}"
    echo ""
    if [[ "$converted" -gt 0 ]]; then
        echo -e "    ${_TICK} ${_DIM}Converted: ${converted}${_RC}"
    fi
    if [[ "$failed" -gt 0 ]]; then
        echo -e "    ${_CROSS} ${_DIM}Failed: ${failed}${_RC}"
    fi
    echo -e "    ${_DIM}Full log: ${log_file}${_RC}"
    echo ""
}

# =========================
# Completions for the functions above
# =========================
# extract: only archives extract() knows how to unpack
compdef '_files -g "*.(#i)(tar|tar.gz|tgz|tar.bz2|tbz|tbz2|tar.xz|txz|tar.zst|tzst|tar.lz|tar.lzma|tar.lz4|gz|bz2|xz|lzma|zst|lz4|z|zip|jar|apk|whl|rar|7z|deb|iso|cpio|xar|cab)(-.)"' extract
# y, mkcd, up: folders (up takes a number, so suggest none)
compdef _directories y mkcd
compdef '_message "number of levels to go up"' up
# serve: a port, with common ones offered
compdef '_arguments "1:port:(8000 8080 3000 5000 5173)"' serve
# cpg / mvg: like cp / mv
compdef _cp cpg
compdef _mv mvg
# portscan: hosts (from ~/.ssh/config and known_hosts)
compdef _hosts portscan
# weather: a free-form city name
compdef '_message "city (blank for your location)"' weather

# =========================
# Keybindings and init
# =========================

# Custom keybindings shown by `keybinds`, as "key|description".
# Keep in sync with the bindkey calls below (and the README table).
_KEYBINDS=(
    "Ctrl+f|Zoxide interactive (ji)"
    "Alt+i|Install package (installpkg)"
    "Ctrl+r|Atuin history search"
    "Ctrl+t|Fuzzy file search"
    "Ctrl+g|Fuzzy directory search"
    "Alt+x|Fuzzy delete (fzfdel)"
)

# Show custom keybindings in a box sized to fit
keybinds() {
    local title="Custom Keybindings" entry line
    local -a lines
    for entry in "${_KEYBINDS[@]}"; do
        lines+=("$(printf '%-10s %s' "${entry%%|*}" "${entry#*|}")")
    done

    local width=${#title}
    for line in "${lines[@]}"; do
        (( ${#line} > width )) && width=${#line}
    done
    width=$((width + 4))  # 2 spaces padding each side
    local border=${(pl:$width::\u2500:)}

    echo ""
    echo -e "${_CYAN}\u250c${border}\u2510${_RC}"
    printf "${_CYAN}\u2502${_RC}${_YELLOW}  %-*s${_RC}${_CYAN}\u2502${_RC}\n" $((width - 2)) "$title"
    echo -e "${_CYAN}\u251c${border}\u2524${_RC}"
    for line in "${lines[@]}"; do
        printf "${_CYAN}\u2502${_RC}${_GREEN}  %-*s${_RC}${_CYAN}\u2502${_RC}\n" $((width - 2)) "$line"
    done
    echo -e "${_CYAN}\u2514${border}\u2518${_RC}"
    echo ""
}

# Fuzzy delete: select multiple files/dirs to trash
fzfdel() {
    _require_cmd fzf || return 1
    _require_cmd trash || return 1

    # Same previews as the other pickers: eza for folders, bat for files
    local preview='if [[ -d {} ]]; then eza -la --color=always --icons {} 2>/dev/null || ls -la {}; else bat --color=always --style=numbers --line-range=:100 {} 2>/dev/null || head -100 {}; fi'

    local selected
    if (( $+commands[fd] )); then
        selected=$(fd --hidden --exclude .git --exclude .Trash --exclude .local/share/Trash |
            fzf --multi --height 60% --prompt="Delete > " \
                --header="TAB to select multiple, ENTER to confirm" \
                --preview "$preview" \
                --preview-window=right:50%:wrap)
    else
        selected=$(find . -not -path '*/.git/*' -not -path '*/.Trash/*' -not -path '*/.local/share/Trash/*' 2>/dev/null |
            fzf --multi --height 60% --prompt="Delete > " \
                --header="TAB to select multiple, ENTER to confirm" \
                --preview "$preview" \
                --preview-window=right:50%:wrap)
    fi

    if [[ -n "$selected" ]]; then
        local count=$(echo "$selected" | wc -l)
        echo "Selected $count item(s) for deletion:"
        echo "$selected"
        echo ""
        read "confirm?Move these to trash? (y/N): "
        if [[ $confirm =~ ^[Yy]$ ]]; then
            local f
            for f in "${(f)selected}"; do
                trash -v "$f"
            done
            echo "Done. Use 'trash-list' to view or 'trash-restore' to recover."
        else
            echo "Cancelled."
        fi
    else
        echo "No files selected."
    fi
}

# Zsh keybindings (zle widgets)
if [[ -o interactive ]]; then
    # Fix common key bindings (Home, End, Delete, etc.)
    bindkey '^[[H'    beginning-of-line     # Home
    bindkey '^[[F'    end-of-line           # End
    bindkey '^[[3~'   delete-char           # Delete
    bindkey '^[[1~'   beginning-of-line     # Home (alternate)
    bindkey '^[[4~'   end-of-line           # End (alternate)
    bindkey '^?'      backward-delete-char  # Backspace
    bindkey '^[[3;5~' delete-word           # Ctrl+Delete
    bindkey '^H'      backward-delete-word  # Ctrl+Backspace

    # Widgets that run a command. push-line stashes whatever was typed and
    # restores it at the next prompt, so the half-typed command isn't lost.
    _zsh_run_widget() {
        zle push-line
        BUFFER="$1"
        zle accept-line
    }

    # Ctrl+f: zoxide interactive
    __zsh_ji_widget() { _zsh_run_widget ji }
    zle -N __zsh_ji_widget
    bindkey '^f' __zsh_ji_widget

    # Alt+i: installpkg (not Ctrl+y, which is zsh's paste-from-kill-ring)
    __zsh_installpkg_widget() { _zsh_run_widget installpkg }
    zle -N __zsh_installpkg_widget
    bindkey '^[i' __zsh_installpkg_widget

    # Alt+x: fzfdel (not Ctrl+x, the prefix for zsh's Ctrl+x <key> bindings)
    __zsh_fzfdel_widget() { _zsh_run_widget fzfdel }
    zle -N __zsh_fzfdel_widget
    bindkey '^[x' __zsh_fzfdel_widget

    # Ctrl+g: fuzzy directory search (insert selected dir at cursor)
    # Note: FZF's built-in Alt+C changes directory; this inserts path at cursor instead
    if (( $+commands[fzf] )); then
        __fzf_insert_dir__() {
            local dir
            if (( $+commands[fd] )); then
                dir=$(fd --type d --hidden --exclude .git | fzf --height 40% --prompt="Dirs > " --preview 'eza -1 --color=always {} 2>/dev/null || ls -la {}' --preview-window=right:50%:wrap)
            else
                dir=$(find . -type d -not -path '*/.git/*' 2>/dev/null | fzf --height 40% --prompt="Dirs > " --preview 'ls -la {}' --preview-window=right:50%:wrap)
            fi
            if [[ -n "$dir" ]]; then
                local quoted_dir="${(q)dir}"
                BUFFER="${BUFFER[1,$CURSOR]}${quoted_dir}${BUFFER[$((CURSOR+1)),-1]}"
                CURSOR=$((CURSOR + ${#quoted_dir}))
            fi
            zle reset-prompt
        }
        zle -N __fzf_insert_dir__
        bindkey '^g' __fzf_insert_dir__
    fi
fi

# Unknown command: say which package provides it (pkgfile, kept up to date by
# pkgfile-update.timer, which install.sh enables)
[[ -r /usr/share/doc/pkgfile/command-not-found.zsh ]] && source /usr/share/doc/pkgfile/command-not-found.zsh

# Initialize starship prompt
eval "$(starship init zsh)"

# Initialize zoxide (use 'j' and 'ji' to avoid conflict with zinit's 'zi' alias)
if (( $+commands[zoxide] )); then
    eval "$(zoxide init zsh --cmd j)"
    alias cd='j'
fi

# Initialize Atuin (shell history: recording, search, cross-machine sync).
# Must load after fzf's `eval "$(fzf --zsh)"` above — Atuin rebinds Ctrl+R to
# its own search UI, and whichever init runs last wins that binding.
if (( $+commands[atuin] )); then
    eval "$(atuin init zsh)"
fi
