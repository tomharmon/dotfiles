import json
import os
from pathlib import Path


path = Path("/tmp/dotfiles-claude-test/.claude/settings.json")
assert path.is_file() and not path.is_symlink()
assert path.stat().st_mode & 0o777 == 0o600
before = json.loads((Path(os.environ["TMPDIR"]) / "before.json").read_text())
after = json.loads(path.read_text())
expected = json.loads(os.environ["expected"])
hook_command = os.environ["hookCommand"]

# Managed SessionStart drift hook is appended while preserving local SessionStart hooks.
expected_hook_entry = {
    "matcher": "startup",
    "hooks": [{"type": "command", "command": hook_command}],
}
session_start = after["hooks"]["SessionStart"]
assert expected_hook_entry in session_start, session_start
session_start.remove(expected_hook_entry)
assert any(
    h.get("command") == "echo keep-local-hook"
    for entry in session_start
    for h in entry.get("hooks", [])
), session_start

for key, value in expected.items():
    if isinstance(value, dict):
        for nested_key, nested_value in value.items():
            assert after[key].pop(nested_key) == nested_value
            before.get(key, {}).pop(nested_key, None)
        if not after[key]:
            after.pop(key)
        if key in before and not before[key]:
            before.pop(key)
    else:
        assert after.pop(key) == value
        before.pop(key, None)
after.pop("$schema")
assert before == after

rules = expected["permissions"]
allow = rules["allow"]
assert len(allow) == len(set(allow))
for command in [
    "git status", "git commit", "git branch", "git checkout", "git switch",
    "git worktree", "git pull", "git push", "git clean",
    "gh pr view", "gh pr create", "gh pr merge", "gh pr edit", "gh pr comment",
    "gh pr ready", "gh pr close", "gh pr review",
    "gh run view", "gh run list", "gh run watch", "gh auth status",
    "cargo test", "just", "nix build", "devenv test", "pnpm test", "docker build",
]:
    assert f"Bash({command} *)" in allow
for command in [
    "bash", "python3", "rm", "sudo", "git reset", "git rebase",
    "gh auth token", "gh secret", "pnpm install", "docker system prune",
]:
    assert f"Bash({command} *)" not in allow
assert all(rule.startswith("Bash(") and rule.endswith(" *)") for rule in allow)
assert "Bash(*)" not in allow and "Bash" not in allow
assert rules["ask"] == []
assert rules["deny"] == ["Read(./.env)", "Read(./.env.*)", "Edit(./.env)", "Edit(./.env.*)"]
