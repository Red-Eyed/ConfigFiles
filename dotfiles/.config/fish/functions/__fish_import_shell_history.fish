# Keep parsing and disk writes off the interactive startup path.
function __fish_import_shell_history
    status is-interactive; or return
    set -q fish_private_mode; and return
    if set -q fish_history; and not contains -- "$fish_history" fish default
        return
    end
    if set -q fish_import_history; and test "$fish_import_history" = 0
        return
    end
    command -q stat; or return

    set -l zsh_file "$HOME/.zsh_history"
    set -l bash_file "$HOME/.bash_history"
    set -q fish_import_zsh_history; and set zsh_file "$fish_import_zsh_history"
    set -q fish_import_bash_history; and set bash_file "$fish_import_bash_history"
    set zsh_file (path resolve -- "$zsh_file")
    set bash_file (path resolve -- "$bash_file")
    test -f "$zsh_file"; and test -r "$zsh_file"; or set zsh_file /dev/null
    test -f "$bash_file"; and test -r "$bash_file"; or set bash_file /dev/null
    test "$zsh_file" = /dev/null; and test "$bash_file" = /dev/null; and return

    set -l destination "$__fish_user_data_dir/fish_history"
    test -L "$destination"; and return
    test -e "$destination"; and not test -f "$destination"; and return
    test "$zsh_file" -ef "$destination"; and return
    test "$bash_file" -ef "$destination"; and return
    set -l state "$__fish_user_data_dir/.shell-history-import-state"
    set -l fingerprint (__fish_shell_history_fingerprint "$zsh_file" "$bash_file" | string collect)
    test -n "$fingerprint"; or return
    if test -f "$destination"; and test -r "$state"
        test "$fingerprint" = (string collect < "$state"); and return
    end

    command mkdir -p -- "$__fish_user_data_dir"; or return
    set -l script (status filename)
    set -l fish_executable (status fish-path)
    command "$fish_executable" --no-config -c '
        source "$argv[1]"
        __fish_import_history_worker $argv[2..]
    ' -- "$script" "$state" "$fingerprint" "$zsh_file" "$bash_file" \
        "$__fish_user_data_dir" >/dev/null 2>"$state.log" &
    set -l worker $last_pid
    function __fish_import_history_done_$worker --on-process-exit $worker
        builtin history merge
        functions -e (status function)
    end
    disown $worker
end

function __fish_shell_history_fingerprint
    # Include size, identity and subsecond times without reading history contents.
    command stat -L --printf='%n:%i:%s:%y:%z\n' -- $argv 2>/dev/null
    or command stat -L -f '%N:%i:%z:%.9Fm:%.9Fc' -- $argv 2>/dev/null
end

# Fish has no associative arrays; escaped command names form a worker-local index.
function __fish_import_history_index --argument-names value
    while read --null --local entry
        set -l key __fish_import_seen_(string escape --style=var -- "$entry")
        set -g "$key" "$value"
    end
end

function __fish_import_history_append --argument-names entry
    test -n "$entry"; or return 0
    set -l key __fish_import_seen_(string escape --style=var -- "$entry")
    set -q "$key"; and return 0
    # Fish owns locking, merging, permissions and crash-safe history persistence.
    builtin history append -- "$entry"; or return
    set -g "$key" pending
end

function __fish_import_zsh_decode --argument-names entry
    set -l meta (printf '\x83')
    if string match -q -- "*$meta*" "$entry"
        # Decode Zsh metafied bytes without evaluating any command text.
        set -l encoded (string escape --style=url -- "$entry")
        set -l decoded ''
        set -l parts (string match -r '^(.*?)%83(%[0-9A-Fa-f]{2}|.)(.*)$' -- "$encoded")
        while test (count $parts) -eq 4
            set -l byte
            if string match -q '%*' -- "$parts[3]"
                set byte (printf '%d' 0x(string sub -s 2 -- "$parts[3]"))
            else
                set byte (printf '%d' "'$parts[3]")
            end
            if test (math "$byte % 64") -lt 32
                set byte (math "$byte + 32")
            else
                set byte (math "$byte - 32")
            end
            set decoded "$decoded$parts[2]"(printf '%%%02X' "$byte")
            set encoded "$parts[4]"
            set parts (string match -r '^(.*?)%83(%[0-9A-Fa-f]{2}|.)(.*)$' -- "$encoded")
        end
        set -l output (string unescape --style=url -- "$decoded$encoded" | string split0)
        set -l lines (string split --right --max 1 -- \n "$output")
        printf '%s\0' "$lines[1]"
    else
        printf '%s\0' "$entry"
    end
end

function __fish_import_history_read --argument-names kind source_file
    set -l pending ''
    set -l continuation 0
    set -l timed 0
    set -l active 0
    set -l newline \n
    while read --local line; or test -n "$line"
        if test "$kind" = zsh
            if test $continuation -eq 0
                set line (string replace -r '^: [0-9]+:[0-9]+;' '' -- "$line" | string collect --allow-empty)
                set line (string replace -r '^\\\\:' ':' -- "$line" | string collect --allow-empty)
            end
            if string match -rq '\\\\$' -- "$line"
                set line (string replace -r '\\\\$' '' -- "$line" | string collect --allow-empty)
                set pending "$pending$line$newline"
                set continuation 1
                continue
            end
            set line (string replace -r '(\\\\) $' '$1' -- "$line" | string collect --allow-empty)
            set -l entry (__fish_import_zsh_decode "$pending$line" | string split0)
            __fish_import_history_append "$entry"; or return
            set pending ''
            set continuation 0
        else if string match -rq '^#[0-9]+$' -- "$line"
            if test $active -eq 1
                __fish_import_history_append "$pending"; or return
            end
            set timed 1
            set active 0
            set pending ''
        else if test $timed -eq 1
            if test $active -eq 1
                set pending "$pending$newline$line"
            else
                set pending "$line"
            end
            set active 1
        else
            __fish_import_history_append "$line"; or return
        end
    end <"$source_file"
    if test $continuation -eq 1
        printf 'Incomplete Zsh history entry; retrying next startup.\n' >&2
        return 1
    end
    if test "$kind" = bash; and test $active -eq 1
        __fish_import_history_append "$pending"; or return
    end
    return 0
end

function __fish_import_history_worker --argument-names state fingerprint zsh_file bash_file data_dir
    set -gx XDG_DATA_HOME (path dirname -- "$data_dir")
    set -gx fish_history fish
    set -l destination "$data_dir/fish_history"
    test -L "$destination"; and return 1
    test -e "$destination"; and not test -f "$destination"; and return 1
    test "$zsh_file" -ef "$destination"; and return 1
    test "$bash_file" -ef "$destination"; and return 1
    if test -f "$destination"; and not test -e "$destination.before-shell-import"
        command cp -p -n -- "$destination" "$destination.before-shell-import"; or return
    end

    builtin history search --null | __fish_import_history_index saved
    __fish_import_history_read zsh "$zsh_file"; or return
    __fish_import_history_read bash "$bash_file"; or return
    builtin history save; or return

    # Reopen history in a fresh process: native save does not report all I/O errors.
    # Fish hides entries from the current second; this wait is in the worker only.
    command sleep 1
    set -l fish_executable (status fish-path)
    command "$fish_executable" --no-config -c 'set -gx fish_history fish; builtin history search --null' \
        | __fish_import_history_index saved
    test $pipestatus[1] -eq 0; or return 1
    for key in (set --names --global | string match '__fish_import_seen_*')
        test "$$key" = saved; or return 1
    end
    test "$fingerprint" = (__fish_shell_history_fingerprint "$zsh_file" "$bash_file" | string collect); or return 1

    set -l temporary_state (command mktemp "$state.XXXXXX"); or return
    printf '%s\n' "$fingerprint" >"$temporary_state"
    and command mv -f -- "$temporary_state" "$state"
    set -l result $status
    command rm -f -- "$temporary_state"
    return $result
end
