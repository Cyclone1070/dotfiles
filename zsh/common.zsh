# Common Aliases & Exports (Cross-Platform)

# Standard emacs keybindings
bindkey -e

# === History ===
HISTFILE="$HOME/.zsh_history"
HISTSIZE=50000
SAVEHIST=10000
setopt extended_history hist_expire_dups_first hist_ignore_dups hist_verify share_history

# === Smart ↑ history search ===
autoload -U up-line-or-beginning-search down-line-or-beginning-search
zle -N up-line-or-beginning-search
zle -N down-line-or-beginning-search
bindkey "^[[A" up-line-or-beginning-search
bindkey "^[[B" down-line-or-beginning-search

# === Completion ===
zmodload -i zsh/complist
unsetopt menu_complete flowcontrol
setopt auto_menu complete_in_word always_to_end
autoload -U compinit bashcompinit && compinit -u && bashcompinit
zstyle ':completion:*' menu select
zstyle ':completion:*' matcher-list 'm:{[:lower:][:upper:]}={[:upper:][:lower:]}' 'r:|=*' 'l:|=* r:|=*'
zstyle ':completion:*' use-cache yes
zstyle ':completion:*' cache-path "$HOME/.cache/zsh/completions"
zstyle ':completion:*' list-colors "${(s.:.)LS_COLORS}"

# bin instead of rm (If trash exists)
if command -v trash >/dev/null 2>&1; then
    alias bi='trash'
fi

# enhanced ls
alias ls='lsd -ltr --group-dirs=first --date=relative --blocks=size,date,git,name'
alias lsa='lsd -a -ltr --group-dirs=first --date=relative --blocks=size,date,name'

# map cd to zoxide
alias cd='z'

# Common Exports
alias grep='grep --color=auto'
export LANG="en_US.UTF-8"
export LC_COLLATE="C"

# Common Paths
export PATH="$HOME/.local/bin:$PATH"

# Keymaps
bindkey -r '^L'
bindkey '^L' autosuggest-accept

# radio/music settings
alias abc='mpv --no-video https://mediaserviceslive.akamaized.net/hls/live/2038311/newsradio/index.m3u8'

# mpv shells out to yt-dlp once per track. The PyInstaller one-file yt-dlp in
# ~/.local/bin takes ~25 s just to unpack itself on every call, which is why
# bgm/music sat silent for a minute, so prefer a fast Homebrew build. The
# default player clients now return 403 URLs for these playlists, so pin the
# android client, which still hands out playable streams.
_ytdl_fast() {
    local p
    for p in /opt/homebrew/opt/yt-dlp/bin/yt-dlp \
             /usr/local/opt/yt-dlp/bin/yt-dlp; do
        [[ -x $p ]] && { print -r -- $p; return 0; }
    done
    command -v yt-dlp
}

_mpv_stream() {
    local volume=$1
    shift
    mpv --volume=$volume --no-video --loop-playlist --shuffle --volume-max=300 \
        --display-tags= --script="$HOME/repos/dotfiles/zsh/scripts/auto-stats.lua" \
        --script-opts="stats-key_page_0=6,ytdl_hook-ytdl_path=$(_ytdl_fast)" \
        --ytdl-raw-options=extractor-args=youtube:player_client=android \
        "$@"
}

alias bgm="_mpv_stream 46 'https://www.youtube.com/playlist?list=PLkVD01XL1G9LNt5iprsJYrqOcqtYNUh3e'"
alias music="_mpv_stream 70 'https://www.youtube.com/playlist?list=PLkVD01XL1G9JAFImX9SrKa_GXQxRuESuU'"

# Opencode settings
export OPENCODE_ENABLE_EXA=1

# Pi settings
alias ai='pi'
export EDITOR='nvim'

# Export languages bin paths
export PATH="$PATH:$HOME/go/bin"
export PATH="$PATH:$HOME/.bun/bin"
