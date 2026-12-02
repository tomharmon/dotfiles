function pbcopy --description 'Copy stdin to the connecting terminal or local clipboard'
    if test (count $argv) -ne 0
        printf 'Usage: command | pbcopy\n' >&2
        return 2
    end

    if set -q SSH_CONNECTION; or set -q SSH_TTY
        printf '\033]52;c;'
        command base64 | command tr -d '\r\n'
        set -l result $pipestatus[1]
        printf '\007'
        return $result
    else if command -q pbcopy
        command pbcopy
    else if set -q WAYLAND_DISPLAY; and command -q wl-copy
        command wl-copy
    else if set -q DISPLAY; and command -q xclip
        command xclip -selection clipboard
    else
        printf 'pbcopy: no local clipboard provider; connect over SSH or use a graphical session\n' >&2
        return 1
    end
end
