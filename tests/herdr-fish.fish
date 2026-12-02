set -l init (status dirname)/../config/fish/omarchy.fish
if set -q argv[1]
    set init $argv[1]
end

set -e HC_TERMINAL_ID HERDR_ENV
source "$init"
if set -q HERDR_ENV
    echo 'Ordinary shells must not set HERDR_ENV' >&2
    exit 1
end

set -gx HC_TERMINAL_ID ''
source "$init"
if set -q HERDR_ENV
    echo 'An empty terminal ID must not set HERDR_ENV' >&2
    exit 1
end

set -gx HC_TERMINAL_ID t1
source "$init"
if not test "$(command printenv HERDR_ENV)" = 1
    echo 'Herdr panes must export HERDR_ENV=1 to child processes' >&2
    exit 1
end

set -gx HERDR_ENV custom
source "$init"
if not test "$HERDR_ENV" = custom
    echo 'An existing HERDR_ENV value must be preserved' >&2
    exit 1
end
