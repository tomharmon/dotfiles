#!/usr/bin/env python3
"""Run a command in its own foreground process group on the controlling TTY.

Fish executes `--on-event fish_prompt` handlers without job control, so
commands like `devenv shell` launched from a prompt hook stay in the parent
fish process group. That leaves `tcgetpgrp(tty)` equal to the root fish PID,
which causes terminal supervisors such as herdr-core to believe the root shell
returned to the foreground and clear OSC 7501 agent status.

This wrapper gives the child process its own process group and foreground TTY
ownership for the duration of its run, then restores the original foreground
process group before exiting.
"""

from __future__ import annotations

import errno
import os
import signal
import sys


IGNORED_SIGNALS = (
    signal.SIGINT,
    signal.SIGQUIT,
    signal.SIGTSTP,
    signal.SIGTTIN,
    signal.SIGTTOU,
)


def main(argv: list[str]) -> int:
    if len(argv) < 2:
        sys.stderr.write("Usage: dotfiles-fg-exec <command> [args...]\n")
        return 2

    cmd = argv[1:]
    tty_fd: int | None = None
    orig_pgrp: int | None = None
    if os.isatty(0):
        try:
            orig_pgrp = os.tcgetpgrp(0)
            tty_fd = 0
        except OSError:
            tty_fd = None

    if tty_fd is None or orig_pgrp is None:
        os.execvp(cmd[0], cmd)

    for sig in IGNORED_SIGNALS:
        signal.signal(sig, signal.SIG_IGN)

    pid = os.fork()
    if pid == 0:
        try:
            os.setpgid(0, 0)
            try:
                os.tcsetpgrp(tty_fd, os.getpid())
            except OSError:
                pass
            for sig in IGNORED_SIGNALS:
                signal.signal(sig, signal.SIG_DFL)
            os.execvp(cmd[0], cmd)
        except OSError as exc:
            sys.stderr.write(f"dotfiles-fg-exec: {cmd[0]}: {exc.strerror or exc}\n")
            os._exit(127 if exc.errno == errno.ENOENT else 126)

    # Race-free POSIX handoff: setpgid/tcsetpgrp in both parent and child.
    try:
        os.setpgid(pid, pid)
    except OSError:
        pass
    try:
        os.tcsetpgrp(tty_fd, pid)
    except OSError:
        pass

    try:
        _, status = os.waitpid(pid, 0)
    finally:
        try:
            os.tcsetpgrp(tty_fd, orig_pgrp)
        except OSError:
            pass

    if os.WIFEXITED(status):
        return os.WEXITSTATUS(status)
    if os.WIFSIGNALED(status):
        return 128 + os.WTERMSIG(status)
    return 1


if __name__ == "__main__":
    raise SystemExit(main(sys.argv))
