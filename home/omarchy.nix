{ config, lib, pkgs, ... }:
{
  imports = [ ./linux.nix ./docker-linux.nix ./omarchy-fish.nix ];

  # Keep Omarchy's mise package, but not its copies of our tools.
  programs.mise = {
    enable = true;
    package = null;
    mutableSettings = true;
    enableBashIntegration = false;
    enableFishIntegration = false;
    enableZshIntegration = false;
    enableNushellIntegration = false;
    globalConfig.settings.disable_tools = [
      "antigravity-cli"
      "bun"
      "claude"
      "codex"
      "cursor-agent"
      "deno"
      "gh"
      "node"
      "npm:cf"
      "pnpm"
      "rust"
      "uv"
    ];
  };

  # Omarchy's font/setup commands need a writable root config. Own only an include.
  xdg.configFile."ghostty/config".enable = false;
  xdg.configFile."ghostty/dotfiles.conf".text = builtins.readFile ../config/ghostty.conf + ''
    command = ${config.home.profileDirectory}/bin/fish --login
  '';

  home.activation.omarchyGhostty = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
    if [ -d /usr/share/omarchy ]; then
      XDG_CONFIG_HOME=${lib.escapeShellArg config.xdg.configHome} run ${pkgs.bash}/bin/bash ${../scripts/setup-omarchy-ghostty.bash}
    fi
  '';
}
