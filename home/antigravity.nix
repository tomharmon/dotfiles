{ config, lib, pkgs, ... }:
let
  settingsDir = "${config.home.homeDirectory}/.gemini/antigravity-cli";
  settingsPath = "${settingsDir}/settings.json";
  permissions = import ../config/antigravity/permissions.nix { inherit lib; };
  permissionsJson = builtins.toJSON permissions;
in
{
  home.packages = [ pkgs.antigravity-cli ];

  # Merge managed permission arrays into the writable Antigravity CLI settings.json
  # while preserving sign-in, model, agentMode, and other machine-local settings.
  home.activation.antigravitySettings = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
    settings_dir=${lib.escapeShellArg settingsDir}
    settings_path=${lib.escapeShellArg settingsPath}
    if [ -z "''${DRY_RUN:-}" ]; then
      mkdir -p "$settings_dir"
      tmp_file="$(mktemp "$settings_dir/.settings.json.XXXXXX")"
      if [ -f "$settings_path" ]; then
        if ${pkgs.jq}/bin/jq -s \
          --argjson perms ${lib.escapeShellArg permissionsJson} \
          'if length != 1 or (.[0] | type) != "object" then error("expected single JSON object") else
             .[0]
             | .permissions = (
                 if (.permissions // {}) | type != "object" then error("expected permissions object") else
                   (.permissions // {}) + $perms
                 end
               )
           end' "$settings_path" > "$tmp_file"; then
          chmod 600 "$tmp_file"
          mv "$tmp_file" "$settings_path"
        else
          rm -f "$tmp_file"
          exit 1
        fi
      elif [ ! -e "$settings_path" ] && [ ! -L "$settings_path" ]; then
        if ${pkgs.jq}/bin/jq -n \
          --argjson perms ${lib.escapeShellArg permissionsJson} \
          '{ permissions: $perms }' > "$tmp_file"; then
          chmod 600 "$tmp_file"
          mv "$tmp_file" "$settings_path"
        else
          rm -f "$tmp_file"
          exit 1
        fi
      else
        rm -f "$tmp_file"
        errorEcho "Expected $settings_path to be a regular file"
        exit 1
      fi
    fi
  '';
}
