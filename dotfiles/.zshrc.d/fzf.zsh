(( $+commands[fzf] )) || return 0

if (( $+commands[fd] )); then
    export FZF_DEFAULT_COMMAND='fd --type f --hidden --follow --exclude .git'
    export FZF_CTRL_T_COMMAND="$FZF_DEFAULT_COMMAND"
    export FZF_ALT_C_COMMAND='fd --type d --hidden --follow --exclude .git'
fi

if (( $+commands[bat] )); then
    export FZF_CTRL_T_OPTS="--preview 'bat --color=always --style=numbers --line-range=:200 {}'"
elif (( $+commands[sed] )); then
    export FZF_CTRL_T_OPTS="--preview 'sed -n \"1,200p\" {}'"
fi

# Newer fzf bundles its integration independently of installation paths.
# Scope temporary variables and load only one integration source.
() {
    local fzf_init fzf_dir fzf_file
    if fzf_init=$(fzf --zsh 2>/dev/null); then
        eval "$fzf_init"
        return
    fi

    # Older installations use a generated loader or distribution scripts.
    if [[ -r "$HOME/.fzf.zsh" ]]; then
        source "$HOME/.fzf.zsh"
        return
    fi

    for fzf_dir in /usr/share/doc/fzf/examples /usr/share/fzf; do
        [[ -r "$fzf_dir/key-bindings.zsh" ]] || continue
        for fzf_file in key-bindings.zsh completion.zsh; do
            [[ -r "$fzf_dir/$fzf_file" ]] && source "$fzf_dir/$fzf_file"
        done
        return 0
    done
}
