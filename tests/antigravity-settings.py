import json
import os
from pathlib import Path


path = Path("/tmp/dotfiles-antigravity-test/.gemini/antigravity-cli/settings.json")
assert path.is_file() and not path.is_symlink()
assert path.stat().st_mode & 0o777 == 0o600
before = json.loads((Path(os.environ["TMPDIR"]) / "before.json").read_text())
after = json.loads(path.read_text())
expected = json.loads(os.environ["expected"])

assert after.pop("permissions") == expected
before.pop("permissions")
assert before == after

allow = expected["allow"]
assert len(allow) == len(set(allow))
for command in [
    "git status", "git commit", "git branch", "git checkout", "git switch",
    "git worktree", "git pull", "git push", "git clean",
    "gh pr view", "gh pr create", "gh pr merge", "gh pr edit", "gh pr comment",
    "gh pr ready", "gh pr close", "gh pr review",
    "gh run view", "gh run list", "gh run watch", "gh auth status",
    "cargo test", "just", "nix build", "devenv test", "pnpm test", "docker build",
]:
    assert f"command({command})" in allow
for command in [
    "bash", "python3", "rm", "sudo", "git reset", "git rebase",
    "gh auth token", "gh secret", "pnpm install", "docker system prune",
]:
    assert f"command({command})" not in allow
assert all(rule.startswith("command(") and rule.endswith(")") for rule in allow)
assert "command(*)" not in allow
assert expected["ask"] == []
assert expected["deny"] == [
    "read_file(.env)",
    "read_file(.env.*)",
    "write_file(.env)",
    "write_file(.env.*)",
]
