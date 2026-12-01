# /etc/environment belongs to the login environment, not shell evaluation.
[[ -f "$HOME/.posixrc" ]] && source "$HOME/.posixrc"

export ZSH="$HOME/.oh-my-zsh"
ZSH_THEME="bira-ascii"
CASE_SENSITIVE="true"
DISABLE_AUTO_UPDATE="true"
HIST_STAMPS="yyyy/mm/dd"
plugins=(
    ssh
    uv
    git
    just
    colorize
    colored-man-pages
    rsync
    copypath
    copyfile
)

[[ -f "$ZSH/oh-my-zsh.sh" ]] && source "$ZSH/oh-my-zsh.sh"

# Preserve system man directories when MANPATH is otherwise unset.
export MANPATH="/usr/local/man:$MANPATH"
export LANG=en_US.UTF-8
# Minimal machines may not have the preferred editor installed.
if (( $+commands[micro] )); then
    export EDITOR=micro
else
    export EDITOR=vi
fi

# Leave memory headroom for duplicate expiration before trimming saved history.
HISTSIZE=200000
SAVEHIST=100000
# Also support shells without Oh My Zsh's history defaults.
HISTFILE="${HISTFILE:-$HOME/.zsh_history}"

bindkey '^R' history-incremental-pattern-search-backward
setopt BANG_HIST
setopt EXTENDED_HISTORY
# SHARE_HISTORY already appends; do not combine it with incremental modes.
unsetopt INC_APPEND_HISTORY INC_APPEND_HISTORY_TIME
setopt SHARE_HISTORY
setopt HIST_EXPIRE_DUPS_FIRST
setopt HIST_IGNORE_ALL_DUPS
setopt HIST_FIND_NO_DUPS
# Prefix commands with a space to omit them from persistent history.
setopt HIST_IGNORE_SPACE
setopt HIST_SAVE_NO_DUPS
setopt HIST_REDUCE_BLANKS
setopt HIST_VERIFY
setopt HIST_BEEP

# Keep rm/rmdir semantics intact; trashing is an explicit command.
if (( $+commands[trashy] )); then
    alias trash='trashy'
fi

# Load optional integrations after defaults so their key bindings take priority.
if [[ -d "$HOME/.zshrc.d" ]]; then
    for zsh_config in "$HOME"/.zshrc.d/*.zsh(N); do
        [[ -r "$zsh_config" ]] && source "$zsh_config"
    done
    unset zsh_config
fi

# Preserve the first occurrence and its PATH precedence.
typeset -aU path
