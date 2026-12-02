#!/usr/bin/env python3
"""Tests for scripts/agent-skills-check.py."""

from __future__ import annotations

import json
import os
import subprocess
import sys
import tempfile
from pathlib import Path

SCRIPT = Path(sys.argv[1]).resolve()


def run_check(
    args: list[str],
    *,
    env: dict[str, str],
    cwd: Path,
    stdin_data: str | None = None,
) -> subprocess.CompletedProcess[str]:
    cmd = [sys.executable, str(SCRIPT), *args] if SCRIPT.suffix == ".py" else [str(SCRIPT), *args]
    return subprocess.run(
        cmd,
        cwd=cwd,
        env=env,
        input=stdin_data,
        text=True,
        capture_output=True,
        check=False,
    )


def write_skill(base: Path, name: str, body: str, extra: dict[str, str] | None = None) -> Path:
    skill_dir = base / name
    skill_dir.mkdir(parents=True, exist_ok=True)
    (skill_dir / "SKILL.md").write_text(body)
    for rel, content in (extra or {}).items():
        target = skill_dir / rel
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_text(content)
    return skill_dir


def main() -> None:
    with tempfile.TemporaryDirectory() as tmp:
        root = Path(tmp)
        home = root / "home"
        global_claude = home / ".claude" / "skills"
        global_codex = home / ".codex" / "skills"
        write_skill(global_claude, "grug", "# Grug v2\n")
        write_skill(global_claude, "verify", "# Verify v1\n", {"refs/a.txt": "alpha\n"})
        write_skill(global_codex, "grug", "# Grug v2\n")
        write_skill(global_codex, ".system", "# System hidden\n")

        env = {
            **os.environ,
            "HOME": str(home),
            "CLAUDE_CONFIG_DIR": str(home / ".claude"),
            "CODEX_HOME": str(home / ".codex"),
        }

        # 1. Solo repo with no project skills.
        solo = root / "solo"
        (solo / ".git").mkdir(parents=True)
        res = run_check([], env=env, cwd=solo)
        assert res.returncode == 0, res
        hook = run_check(
            ["--claude-hook"],
            env=env,
            cwd=solo,
            stdin_data=json.dumps({"cwd": str(solo)}),
        )
        assert hook.returncode == 0 and hook.stdout == "", hook

        # 2. Repo with only repo-specific skills (no overlap with global).
        repo_only = root / "repo-only"
        (repo_only / ".git").mkdir(parents=True)
        write_skill(repo_only / ".claude" / "skills", "deploy-prod", "# Deploy\n")
        res = run_check([], env=env, cwd=repo_only)
        assert res.returncode == 0, res
        hook = run_check(["--claude-hook"], env=env, cwd=repo_only)
        assert hook.returncode == 0 and hook.stdout == "", hook

        # 3. Shared repo with identical skills (via .agents/skills symlink + ignored files).
        shared = root / "shared"
        (shared / ".git").mkdir(parents=True)
        write_skill(shared / ".agents" / "skills", "grug", "# Grug v2\n", {".DS_Store": "junk"})
        write_skill(shared / ".agents" / "skills", "verify", "# Verify v1\n", {"refs/a.txt": "alpha\n"})
        (shared / ".claude" / "skills").mkdir(parents=True)
        (shared / ".codex" / "skills").mkdir(parents=True)
        for name in ("grug", "verify"):
            os.symlink(f"../../.agents/skills/{name}", shared / ".claude" / "skills" / name)
            os.symlink(f"../../.agents/skills/{name}", shared / ".codex" / "skills" / name)

        res = run_check([], env=env, cwd=shared)
        assert res.returncode == 0, res
        hook = run_check(["--claude-hook"], env=env, cwd=shared)
        assert hook.returncode == 0 and hook.stdout == "", hook

        # 4. Drift in a shared repo (both CLI and --claude-hook from a nested subdirectory).
        (shared / ".agents" / "skills" / "grug" / "SKILL.md").write_text("# Grug v1 (stale)\n")
        nested = shared / "apps" / "web"
        nested.mkdir(parents=True)

        cli = run_check(["--json"], env=env, cwd=nested)
        assert cli.returncode == 1, cli
        report = json.loads(cli.stdout)
        drifted_pairs = {(d["agent"], d["skill"]) for d in report["drifted"]}
        assert drifted_pairs == {("claude", "grug"), ("codex", "grug")}, report
        assert report["matched"]["claude"] == ["verify"], report

        hook = run_check(
            ["--claude-hook"],
            env=env,
            cwd=root,  # Hook should honor cwd from stdin JSON over process cwd.
            stdin_data=json.dumps({"cwd": str(nested)}),
        )
        assert hook.returncode == 0, hook
        payload = json.loads(hook.stdout)
        assert "grug" in payload["systemMessage"], payload
        assert "verify" not in payload["systemMessage"], payload
        assert payload["hookSpecificOutput"]["hookEventName"] == "SessionStart", payload
        assert "grug" in payload["hookSpecificOutput"]["additionalContext"], payload

        # 5. Running from $HOME itself must never self-compare ~/.claude/skills.
        home_check = run_check([], env=env, cwd=home)
        assert home_check.returncode == 0, home_check

        # 6. Codex-only drift via .codex/skills.
        codex_repo = root / "codex-repo"
        (codex_repo / ".git").mkdir(parents=True)
        write_skill(codex_repo / ".codex" / "skills", "grug", "# Grug different\n")
        codex_res = run_check(["--agent", "codex"], env=env, cwd=codex_repo)
        assert codex_res.returncode == 1 and "grug" in codex_res.stderr, codex_res

    print("Skill drift checker tests passed")


if __name__ == "__main__":
    main()
