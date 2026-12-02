#!/usr/bin/env python3
"""Tests for scripts/fg-exec.py foreground process group handoff."""

from __future__ import annotations

import fcntl
import os
import pty
import select
import subprocess
import sys
import tempfile
import termios
import time
from pathlib import Path


def run_fish_prompt_pty(fish_bin: str, python_bin: str, fg_exec: Path) -> str:
    master, slave = pty.openpty()

    def setup_tty() -> None:
        os.setsid()
        fcntl.ioctl(slave, termios.TIOCSCTTY, 0)

    probe = (
        'import os; '
        'print(f"CHILD pid={os.getpid()} pgid={os.getpgrp()} tpgid={os.tcgetpgrp(0)}")'
    )
    after = (
        'import os; '
        'print(f"AFTER pid={os.getpid()} pgid={os.getpgrp()} tpgid={os.tcgetpgrp(0)}")'
    )
    init_cmd = (
        "function _fg_test --on-event fish_prompt; "
        "echo FISH pid=$fish_pid; "
        f"{python_bin} {fg_exec} {python_bin} -c '{probe}'; "
        "set -l rc $status; "
        "echo CHILD_RC=$rc; "
        f"{python_bin} -c '{after}'; "
        "exit; "
        "end"
    )

    with tempfile.TemporaryDirectory() as tmpdir:
        env = {
            **os.environ,
            "HOME": tmpdir,
            "XDG_CONFIG_HOME": tmpdir,
            "XDG_DATA_HOME": tmpdir,
            "TERM": "dumb",
        }
        proc = subprocess.Popen(
            [fish_bin, "--no-config", "-i", "-C", init_cmd],
            stdin=slave,
            stdout=slave,
            stderr=slave,
            env=env,
            close_fds=True,
            preexec_fn=setup_tty,
        )
        os.close(slave)

        chunks: list[bytes] = []
        deadline = time.time() + 10.0
        try:
            while time.time() < deadline:
                ready, _, _ = select.select([master], [], [], 0.2)
                if ready:
                    try:
                        data = os.read(master, 4096)
                    except OSError:
                        break
                    if not data:
                        break
                    chunks.append(data)
                elif proc.poll() is not None:
                    break
        finally:
            os.close(master)
            if proc.poll() is None:
                proc.terminate()
            proc.wait(timeout=5)

    return b"".join(chunks).decode("utf-8", errors="replace")


def parse_kv(output: str, prefix: str) -> dict[str, int]:
    for raw in output.splitlines():
        line = raw.strip()
        if line.startswith(prefix):
            fields: dict[str, int] = {}
            for token in line[len(prefix) :].strip().split():
                if "=" in token:
                    k, v = token.split("=", 1)
                    fields[k] = int(v)
            return fields
    raise AssertionError(f"Missing {prefix!r} in output:\n{output}")


def main(argv: list[str]) -> int:
    if len(argv) < 3:
        sys.stderr.write("Usage: fg-exec.py <fish-bin> <scripts/fg-exec.py>\n")
        return 2

    fish_bin = argv[1]
    fg_exec = Path(argv[2]).resolve()
    python_bin = sys.executable

    # 1. Non-TTY execution passes through stdout and exit status.
    res = subprocess.run(
        [python_bin, str(fg_exec), python_bin, "-c", "import sys; print('ok'); sys.exit(7)"],
        stdin=subprocess.DEVNULL,
        capture_output=True,
        text=True,
        check=False,
    )
    assert res.returncode == 7, f"expected rc=7, got {res.returncode}: {res.stderr}"
    assert res.stdout.strip() == "ok", f"unexpected stdout: {res.stdout!r}"

    # 2. PTY execution inside fish_prompt moves TPGID to the child and restores fish.
    try:
        output = run_fish_prompt_pty(fish_bin, python_bin, fg_exec)
    except OSError as exc:
        # Some hermetic build sandboxes disallow /dev/ptmx.
        sys.stderr.write(f"Skipping PTY assertion (PTY unavailable): {exc}\n")
        return 0

    fish_info = parse_kv(output, "FISH ")
    child_info = parse_kv(output, "CHILD ")
    after_info = parse_kv(output, "AFTER ")

    fish_pid = fish_info["pid"]
    assert child_info["pgid"] == child_info["pid"], f"child did not get own pgid: {child_info}"
    assert child_info["tpgid"] == child_info["pid"], f"child did not get tty foreground: {child_info}"
    assert child_info["tpgid"] != fish_pid, f"tpgid stayed on fish pid {fish_pid}: {child_info}"
    assert after_info["tpgid"] == fish_pid, f"tpgid was not restored to fish {fish_pid}: {after_info}"
    assert "CHILD_RC=0" in output, f"expected CHILD_RC=0 in output:\n{output}"
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv))
