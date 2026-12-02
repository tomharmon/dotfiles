{ pkgs, homeManager }:
let
  expectedSkills = import ../home/agent-skills.nix { inherit (pkgs) lib; };
  cfg = (homeManager.lib.homeManagerConfiguration {
    inherit pkgs;
    modules = [ ../home/claude.nix {
      home.username = "claude-test";
      home.homeDirectory = "/tmp/dotfiles-claude-test";
      home.stateVersion = "26.05";
    } ];
  }).config;
  settings = cfg.programs.claude-code.settings;
  configDir = cfg.programs.claude-code.configDir;
  hookCommand = "${configDir}/hooks/dotfiles-skills-check";
in
assert builtins.all (entry: entry.assertion) cfg.assertions;
assert cfg.programs.claude-code.enable;
assert cfg.programs.claude-code.mutableSettings;
assert cfg.programs.claude-code.skills == expectedSkills;
assert expectedSkills ? grug && expectedSkills ? verify && expectedSkills ? tdd;
assert cfg.home.file ? "${configDir}/skills/grug" && cfg.home.file ? "${configDir}/skills/tdd";
assert !(cfg.home.file ? "${configDir}/skills") && !(cfg.home.file ? ".claude/skills");
assert cfg.home.file ? "${configDir}/hooks/dotfiles-skills-check";
assert cfg.home.file."${configDir}/hooks/dotfiles-skills-check".executable;
assert cfg.programs.claude-code.plugins == { };
assert cfg.programs.claude-code.marketplaces == { };
assert cfg.programs.claude-code.mcpServers == { };
assert !cfg.programs.claude-code.enableMcpIntegration;
assert settings.permissions.defaultMode == "auto";
assert settings.permissions.ask == [ ];
assert !settings.autoMode.classifyAllShell;
assert settings.autoMode.environment == [ "$defaults" ];
assert !settings.syncClaudeAiSkills && !settings.syncClaudeAiPlugins;
assert !(cfg.home.file ? ".claude/settings.json");
assert cfg.home.activation.claudeCodeSettings.after == [ "linkGeneration" ];
assert cfg.home.activation.claudeCodeSkillDriftHook.after == [ "claudeCodeSettings" ];
pkgs.runCommand "dotfiles-claude-permissions-check" {
  nativeBuildInputs = [ pkgs.bash pkgs.python3 cfg.programs.claude-code.package ];
  merge = cfg.home.activation.claudeCodeSettings.data;
  hookMerge = cfg.home.activation.claudeCodeSkillDriftHook.data;
  expected = builtins.toJSON settings;
  inherit hookCommand;
} ''
  export HOME="$TMPDIR/home"
  export CLAUDE_CONFIG_DIR="$HOME/.claude"
  export DISABLE_AUTOUPDATER=1
  export CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC=1
  mkdir -p "$CLAUDE_CONFIG_DIR" /tmp/dotfiles-claude-test/.claude
  trap 'rm -rf /tmp/dotfiles-claude-test' EXIT
  cat > /tmp/dotfiles-claude-test/.claude/settings.json <<'JSON'
  {
    "model": "keep-local-model", "theme": "keep-local-theme",
    "enabledPlugins": {"keep-local-plugin": true},
    "hooks": {"SessionStart": [{"matcher": "startup", "hooks": [{"type": "command", "command": "echo keep-local-hook"}]}]},
    "permissions": {"allow": ["Bash", "WebFetch", "MCPToolCall"], "ask": ["Bash"], "deny": ["Bash(rm *)"], "additionalDirectories": ["/private/project"], "defaultMode": "bypassPermissions"},
    "autoMode": {"allow": ["$defaults", "keep-local-classifier-rule"]}
  }
  JSON
  chmod 600 /tmp/dotfiles-claude-test/.claude/settings.json
  cp /tmp/dotfiles-claude-test/.claude/settings.json "$TMPDIR/before.json"
  run() { "$@"; }
  errorEcho() { echo "$@" >&2; }
  eval "$merge"
  eval "$hookMerge"
  python3 ${./claude-settings.py}
  cp /tmp/dotfiles-claude-test/.claude/settings.json "$TMPDIR/once.json"
  eval "$merge"
  eval "$hookMerge"
  cmp /tmp/dotfiles-claude-test/.claude/settings.json "$TMPDIR/once.json"

  # Parse the declared config plus managed hook with the actual pinned CLI without a model call.
  cp /tmp/dotfiles-claude-test/.claude/settings.json "$CLAUDE_CONFIG_DIR/settings.json"
  claude --setting-sources user auto-mode config > "$TMPDIR/effective.json"
  claude --setting-sources user doctor > "$TMPDIR/doctor.txt" 2>&1
  if grep -Ei 'invalid settings|settings error|settings warning|invalid permission' "$TMPDIR/doctor.txt"; then
    cat "$TMPDIR/doctor.txt"
    exit 1
  fi

  for invalid in '[invalid' '[]' '{} {}'; do
    printf '%s\n' "$invalid" > /tmp/dotfiles-claude-test/.claude/settings.json
    cp /tmp/dotfiles-claude-test/.claude/settings.json "$TMPDIR/invalid.json"
    if (eval "$merge"); then exit 1; fi
    cmp /tmp/dotfiles-claude-test/.claude/settings.json "$TMPDIR/invalid.json"
    if (eval "$hookMerge"); then exit 1; fi
    cmp /tmp/dotfiles-claude-test/.claude/settings.json "$TMPDIR/invalid.json"
  done
  touch "$out"
''
