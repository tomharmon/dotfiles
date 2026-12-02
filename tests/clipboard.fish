#!/usr/bin/env fish

source (status dirname)/../config/fish/functions/pbcopy.fish

set -gx SSH_CONNECTION 'test ssh connection'
set -e SSH_TTY
function expect_copy --argument-names payload expected
    set -l escape (printf '\033')
    set -l bell (printf '\007')
    set -l actual (printf '%s' "$payload" | pbcopy)
    test "$actual" = "$escape]52;c;$expected$bell"
    or exit 1
end

expect_copy hello aGVsbG8=
expect_copy (printf 'first\nsecond\n\n' | string collect --no-trim-newlines) Zmlyc3QKc2Vjb25kCgo=
expect_copy '' ''
expect_copy (printf '\303\251\360\237\231\202') w6nwn5mC

set -l payload (string repeat -n 200 x)
expect_copy "$payload" (printf '%s' "$payload" | base64 | string join '')

set -e SSH_CONNECTION
set -gx SSH_TTY /dev/test
expect_copy hello aGVsbG8=

pbcopy unexpected 2>/dev/null
test $status -eq 2
or exit 1

printf 'PASS: SSH clipboard encoding, multiline/empty/long input, SSH_TTY, and argument validation\n'
