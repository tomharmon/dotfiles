#!/usr/bin/env bash
set -euo pipefail
agentsync=${1:-agentsync}
root=${2:-$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)}
scratch=$(mktemp -d)
trap 'rm -rf -- "$scratch"' EXIT
export HOME="$scratch/home" XDG_CACHE_HOME="$scratch/cache" AGENTSYNC_NO_UPDATE_CHECK=1
mkdir -p "$HOME/.claude/skills" "$HOME/.codex/skills"
printf 'untouched\n' > "$HOME/.claude/skills/local"
printf 'untouched\n' > "$HOME/.codex/skills/local"

project="$scratch/project"
mkdir -p "$project/.agents" "$project/marketplace" "$project/.claude/skills/local-skill" "$project/.codex"
cp -R "$root/agent-skills" "$root/.claude-plugin" "$project/marketplace/"
chmod -R u+w "$project/marketplace"
printf '{"env":{"LOCAL_SETTING":"preserved"}}\n' > "$project/.claude/settings.json"
cp "$project/.claude/settings.json" "$scratch/settings.before"
printf 'model = "local-model"\n' > "$project/.codex/config.toml"
printf 'private local skill\n' > "$project/.claude/skills/local-skill/SKILL.md"
cat > "$project/.agents/agentsync.toml" <<'TOML'
source_dir = "."
default_agents = ["claude", "codex"]
[gitignore]
enabled = false
[plugins]
enabled = true
allowed_mcp = []
[plugins.marketplaces.harmonious]
source = "../marketplace"
[agents.claude.targets.skills]
source = "skills"
destination = ".claude/skills"
type = "symlink-contents"
[agents.codex.targets.skills]
source = "skills"
destination = ".codex/skills"
type = "symlink-contents"
[mcp]
enabled = false
TOML
cd "$project"
"$agentsync" plugin add harmonious/shared --json
"$agentsync" plugin add harmonious/mattpocock --json
cp .agents/plugins.lock.toml "$scratch/lock.before"
"$agentsync" apply --offline >/dev/null
"$agentsync" plugin status >/dev/null
"$agentsync" status >/dev/null
cmp .agents/plugins.lock.toml "$scratch/lock.before"
"$agentsync" plugin list --json > "$scratch/inventory.json"
jq -e '.plugins | keys == ["harmonious/mattpocock", "harmonious/shared"]' "$scratch/inventory.json"
jq -e '.plugins["harmonious/shared"].provenance.plugin_path == "agent-skills" and
  .plugins["harmonious/mattpocock"].provenance.plugin_path == "agent-skills/vendor/mattpocock"' "$scratch/inventory.json"
while IFS= read -r name; do
  test -L ".claude/skills/$name"
  test -L ".codex/skills/$name"
  test -f ".codex/skills/$name/SKILL.md"
done < <(jq -r '.plugins[].skills[].id' "$scratch/inventory.json")
cmp .claude/settings.json "$scratch/settings.before"
grep -q local-model .codex/config.toml
grep -q 'private local skill' .claude/skills/local-skill/SKILL.md
test ! -e .mcp.json
test ! -L .claude/skills
test ! -L .codex/skills

# Applying a lock must not silently accept changed marketplace content.
cp marketplace/agent-skills/skills/grug/SKILL.md "$scratch/grug.before"
printf '\nChanged fixture content\n' >> marketplace/agent-skills/skills/grug/SKILL.md
if "$agentsync" apply --offline >/dev/null 2>&1; then exit 1; fi
cmp .agents/skills/grug/SKILL.md "$scratch/grug.before"
cmp .agents/plugins.lock.toml "$scratch/lock.before"
cp "$scratch/grug.before" marketplace/agent-skills/skills/grug/SKILL.md

# The same lock restores the nested collections in a fresh project.
fresh="$scratch/fresh"
mkdir -p "$fresh/.agents"
cp .agents/agentsync.toml .agents/plugins.lock.toml "$fresh/.agents/"
cp -R marketplace "$fresh/marketplace"
cd "$fresh"
"$agentsync" apply --offline >/dev/null
"$agentsync" plugin status >/dev/null
cmp .codex/skills/grug/SKILL.md "$scratch/grug.before"
test -f .claude/skills/tdd/SKILL.md

# An unrelated project-local skill with a selected name must not be replaced.
mkdir -p "$scratch/collision/.agents/skills/grug"
cp .agents/agentsync.toml .agents/plugins.lock.toml "$scratch/collision/.agents/"
cp -R marketplace "$scratch/collision/marketplace"
cd "$scratch/collision"
printf 'private local edit\n' > .agents/skills/grug/SKILL.md
if "$agentsync" apply --offline >/dev/null 2>&1; then exit 1; fi
grep -q 'private local edit' .agents/skills/grug/SKILL.md

# All installation is project-local, including when both agents are enabled.
test "$(ls -A "$HOME/.claude/skills")" = local
test "$(ls -A "$HOME/.codex/skills")" = local
grep -qx untouched "$HOME/.claude/skills/local"
grep -qx untouched "$HOME/.codex/skills/local"
printf 'Nested AgentSync collections, pinned restore, local settings, and no global installs passed\n'
