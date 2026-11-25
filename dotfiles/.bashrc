# shellcheck shell=bash

# If not running interactively, don't do anything
case $- in
    *i*) ;;
      *) return;;
esac

export OSH="$HOME/.oh-my-bash"

# shellcheck disable=SC2034
OSH_THEME="bira-ascii"

# shellcheck disable=SC2034
DISABLE_AUTO_UPDATE="true"

# shellcheck disable=SC2034
CASE_SENSITIVE="true"

# shellcheck disable=SC2034
HIST_STAMPS="yyyy/mm/dd"

# shellcheck disable=SC2034
plugins=(
    git
    colored-man-pages
)

# shellcheck source=/dev/null
[[ -f "$OSH/oh-my-bash.sh" ]] && source "$OSH/oh-my-bash.sh"

# ── rsync aliases (OMZ plugin equivalent) ─────────────────────────────────────

alias rsync-copy="rsync -avz --progress -h"
alias rsync-move="rsync -avz --progress -h --remove-source-files"
alias rsync-update="rsync -avzu --progress -h"
alias rsync-synchronize="rsync -avzu --delete --progress -h"

# ── environment ───────────────────────────────────────────────────────────────

export LANG=en_US.UTF-8
export EDITOR='micro'

# ── shared config ─────────────────────────────────────────────────────────────

# shellcheck source=/dev/null
[[ -f "$HOME/.posixrc" ]] && source "$HOME/.posixrc"

# ── interactive modules ───────────────────────────────────────────────────────

if [[ -d "$HOME/.bashrc.d" ]]; then
    for bash_config in "$HOME"/.bashrc.d/*.bash; do
        # shellcheck source=/dev/null
        [[ -r "$bash_config" ]] && source "$bash_config"
    done
    unset bash_config
fi
