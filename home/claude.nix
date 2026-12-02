{ config, lib, pkgs, ... }:
let
  configDir = config.programs.claude-code.configDir;
  settingsPath = "${configDir}/settings.json";
  hookCommand = "${configDir}/hooks/dotfiles-skills-check";
  hookEntry = builtins.toJSON {
    matcher = "startup";
    hooks = [
      {
        type = "command";
        command = hookCommand;
      }
    ];
  };
in
{
  programs.claude-code = {
    enable = true;
    package = import ./claude-code.nix { inherit pkgs; };
    mutableSettings = true;
    settings = {
      permissions = import ../config/claude/permissions.nix { inherit lib; };
      autoMode = {
        classifyAllShell = false;
        environment = [ "$defaults" ];
      };
      # Dotfiles skills are installed globally below; keep claude.ai sync disabled.
      syncClaudeAiSkills = false;
      syncClaudeAiPlugins = false;
    };
    skills = import ./agent-skills.nix { inherit lib; };
    hooks.dotfiles-skills-check = ''
      #!${pkgs.bash}/bin/bash
      exec ${pkgs.python3}/bin/python3 ${../scripts/agent-skills-check.py} --claude-hook
    '';
  };

  # Register the skill drift SessionStart hook without clobbering machine-local hooks.
  home.activation.claudeCodeSkillDriftHook = lib.hm.dag.entryAfter [ "claudeCodeSettings" ] ''
    settings_path=${lib.escapeShellArg settingsPath}
    if [ -z "''${DRY_RUN:-}" ] && [ -f "$settings_path" ]; then
      tmp_file="$(mktemp "$(dirname "$settings_path")/.settings.json.XXXXXX")"
      if ${pkgs.jq}/bin/jq -s \
        --arg cmd ${lib.escapeShellArg hookCommand} \
        --argjson entry ${lib.escapeShellArg hookEntry} \
        'if length != 1 or (.[0] | type) != "object" then error("expected single JSON object") else
           .[0]
           | .hooks = (.hooks // {})
           | if (.hooks | type) != "object" then error("expected hooks object") else . end
           | .hooks.SessionStart = (
               if (.hooks.SessionStart // []) | type != "array" then error("expected SessionStart array") else
                 [ (.hooks.SessionStart // [])[]
                   | select(((.hooks // []) | any(.command? == $cmd)) | not)
                 ] + [$entry]
               end
             )
         end' "$settings_path" > "$tmp_file"; then
        chmod 600 "$tmp_file"
        mv "$tmp_file" "$settings_path"
      else
        rm -f "$tmp_file"
        exit 1
      fi
    fi
  '';
}
