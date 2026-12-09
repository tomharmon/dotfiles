"""Check policy decisions without executing any of the proposed commands."""

import json
from pathlib import Path
import subprocess
import sys
import tempfile


codex, rules = sys.argv[1:]
allowed = [
    ["ls", "-la"],
    ["git", "status", "--short"],
    ["git", "fetch", "origin"],
    ["cargo", "test"],
    ["cargo", "check", "--workspace"],
    ["just", "test"],
    ["devenv", "build", "machines.omarchy.build.home-manager"],
    ["devenv", "--no-tui", "build", "machines.omarchy.build.home-manager"],
    ["nix", "build", ".#checks"],
    ["pnpm", "run", "test"],
    ["docker", "ps"],
    ["docker", "compose", "up", "-d"],
    ["docker", "buildx", "build", "."],
    ["pnpm", "-r", "build"],
    ["nix", "--extra-experimental-features", "nix-command flakes", "build", "."],
    ["gh", "pr", "view", "123"],
    ["gh", "pr", "create", "--fill"],
    ["gh", "pr", "merge", "123"],
    ["gh", "pr", "edit", "123"],
    ["gh", "pr", "comment", "123", "--body", "ok"],
    ["gh", "pr", "ready", "123"],
    ["gh", "pr", "close", "123"],
    ["gh", "pr", "review", "123", "--approve"],
    ["gh", "run", "list"],
    ["gh", "run", "view", "123"],
    ["gh", "run", "watch", "123"],
    ["gh", "auth", "status"],
    ["git", "push", "origin", "master"],
    ["git", "push", "--force", "origin", "feature"],
    ["git", "clean", "-fd"],
    ["git", "commit", "-m", "change"],
    ["git", "commit", "--amend"],
    ["git", "commit", "-m", "message", "--amend"],
    ["git", "commit", "-m", "message", "--no-verify"],
    ["git", "branch", "-D", "obsolete"],
    ["git", "branch", "--verbose", "--delete", "obsolete"],
    ["git", "branch", "--force", "name", "revision"],
    ["git", "checkout", "main"],
    ["git", "switch", "-c", "feature"],
    ["git", "worktree", "add", "../wt"],
    ["git", "pull", "--ff-only"],
]
reviewed = [
    ["bash", "scripts/setup.bash"],
    ["python3", "-c", "print(1)"],
    ["python3.13", "script.py"],
    ["rm", "-rf", "target"],
    ["rmdir", "empty"],
    ["env", "python3", "script.py"],
    ["xargs", "rm"],
    ["busybox", "rm", "file"],
    ["uv", "run", "python", "script.py"],
    ["npx", "arbitrary-package"],
    ["find", ".", "-delete"],
    ["sudo", "pacman", "-Syu"],
    ["curl", "https://example.com"],
    ["op", "read", "op://vault/item/password"],
    ["git", "reset", "--hard"],
    ["git", "rebase", "main"],
    ["git", "restore", "."],
    ["gh", "auth", "token"],
    ["gh", "secret", "set", "FOO"],
    ["gh", "issue", "create"],
    ["cargo", "publish"],
    ["pnpm", "dlx", "arbitrary-package"],
    ["pnpm", "install"],
    ["pnpm", "install", "--global", "example"],
    ["pnpm", "add", "--global", "example"],
    ["nix", "profile", "install", "nixpkgs#hello"],
    ["devenv", "machines", "deploy", "omarchy"],
    ["devenv", "--no-tui", "machines", "deploy", "omarchy"],
    ["docker", "system", "prune", "--all"],
    ["docker", "volume", "rm", "database"],
    ["docker", "compose", "down", "--volumes"],
]

with tempfile.TemporaryDirectory() as home:
    # Simulate an old remembered broad allow: explicit review still wins.
    remembered = Path(home) / "remembered.rules"
    remembered.write_text('prefix_rule(pattern=["rm"], decision="allow")\n')
    for expected, commands in (("allow", allowed), ("prompt", reviewed)):
        for command in commands:
            result = subprocess.run(
                [codex, "execpolicy", "check", "--resolve-host-executables",
                 "--rules", rules, "--rules", str(remembered), "--", *command],
                check=True, capture_output=True, text=True,
            )
            decision = json.loads(result.stdout).get("decision")
            assert decision == expected, (command, expected, decision)

    for command in (["/bin/rm", "file"], ["/usr/bin/python3", "script.py"]):
        result = subprocess.run(
            [codex, "execpolicy", "check", "--resolve-host-executables",
             "--rules", rules, "--", *command],
            check=True, capture_output=True, text=True,
        )
        assert json.loads(result.stdout).get("decision") == "prompt", command

    result = subprocess.run(
        [codex, "execpolicy", "check", "--rules", rules, "--", "unknown-tool"],
        check=True, capture_output=True, text=True,
    )
    assert "decision" not in json.loads(result.stdout)

    # Trusted builders include later flags and recipes; review is not transitive.
    for command in (
        ["docker", "buildx", "build", "--push", "."],
        ["pnpm", "run", "deploy"],
        ["just", "deploy"],
    ):
        result = subprocess.run(
            [codex, "execpolicy", "check", "--rules", rules, "--", *command],
            check=True, capture_output=True, text=True,
        )
        assert json.loads(result.stdout).get("decision") == "allow", command

    # Global flags must not accidentally inherit a blanket build-tool allow.
    for command in (
        ["docker", "--context", "production", "system", "prune"],
        ["cargo", "--manifest-path", "Cargo.toml", "publish"],
        ["pnpm", "--dir", "package", "publish"],
        ["nix", "--option", "foo", "bar", "store", "delete", "/nix/store/example"],
    ):
        result = subprocess.run(
            [codex, "execpolicy", "check", "--rules", rules, "--", *command],
            check=True, capture_output=True, text=True,
        )
        assert json.loads(result.stdout).get("decision") != "allow", command

print(f"Codex rules: {len(allowed)} allow, {len(reviewed) + 2} review, and fallback checks passed")
