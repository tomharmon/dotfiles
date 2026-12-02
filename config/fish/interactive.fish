if command -q devenv; and not functions -q _devenv_hook
    devenv hook fish | source
    # Fish runs --on-event fish_prompt handlers without job control, so the
    # upstream hook spawns `devenv shell` in the parent fish process group.
    # That leaves tcgetpgrp(tty) on the root fish PID, causing herdr-core to
    # think the shell returned to the foreground and clear OSC 7501 agent
    # status. Launching via dotfiles-fg-exec gives `devenv shell` its own
    # foreground process group and restores fish on exit.
    if command -q dotfiles-fg-exec; and functions -q _devenv_hook_activate
        function _devenv_hook_activate
            set -l project_dir $argv[1]
            if test -n "$DEVENV_ROOT"
                return
            end
            dotfiles-fg-exec env -C $project_dir _DEVENV_HOOK_DIR=$project_dir _DEVENV_CALLER=hook _DEVENV_SHELL_HINT=fish devenv shell
            set -l exit_dir_file "$project_dir/.devenv/exit-dir"
            if test -f "$exit_dir_file"
                set -l target_dir (cat "$exit_dir_file")
                rm -f "$exit_dir_file"
                if test -d "$target_dir"
                    _devenv_builtin_cd_with_history "$target_dir"
                    set -g _DEVENV_HOOK_ACTIVATED ""
                end
            end
        end
    end
end

if command -q pbpaste; and command -q pbcopy
    alias fmtj="pbpaste | jq . | pbcopy"
end

if command -q pbcopy
    function gh_lines_mac_copy
        echo $argv | pbcopy
    end
end
