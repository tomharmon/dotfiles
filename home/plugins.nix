{ lib, pkgs, ... }:
let
  fish = builtins.fromJSON (builtins.readFile ../plugins/fish.json);
  agentsync = pkgs.callPackage ./agentsync.nix { };
  herdrPlugins = pkgs.writeShellApplication {
    name = "dotfiles-herdr-plugins";
    runtimeInputs = [ pkgs.herdr pkgs.jq pkgs.git pkgs.curl pkgs.gawk ];
    text = ''
      export DOTFILES_HERDR_LOCK="''${DOTFILES_HERDR_LOCK:-${../plugins/herdr.lock.json}}"
    '' + builtins.readFile ../scripts/herdr-plugins.bash;
  };
  neovimPlugins = pkgs.writeShellApplication {
    name = "dotfiles-nvim-plugins";
    runtimeInputs = [ pkgs.neovim pkgs.git ];
    text = ''
      export DOTFILES_NVIM_CONTROLLER=${../scripts/neovim-plugins.lua}
    '' + builtins.readFile ../scripts/neovim-plugins.bash;
  };
  skillsCheck = pkgs.writeShellApplication {
    name = "dotfiles-skills-check";
    runtimeInputs = [ pkgs.python3 ];
    text = ''
      exec python3 ${../scripts/agent-skills-check.py} "$@"
    '';
  };
in
{
  assertions = [ {
    assertion = builtins.match "[a-f0-9]{40}" fish.fisher.revision != null
      && builtins.all (plugin: builtins.match "[a-f0-9]{40}" plugin.rev != null) fish.plugins;
    message = "Fish manager and plugin sources must use full commit pins.";
  } ];

  xdg.configFile."fish/functions/fisher.fish".source = pkgs.fetchurl {
    url = "https://raw.githubusercontent.com/jorgebucaran/fisher/${fish.fisher.revision}/functions/fisher.fish";
    inherit (fish.fisher) hash;
  };

  # Nix installs Fish plugin code; Fisher must not rewrite Home Manager's files.
  programs.fish.plugins = map (plugin: {
    inherit (plugin) name;
    src = pkgs.fetchFromGitHub {
      inherit (plugin) owner repo rev hash;
    };
  }) fish.plugins;

  # Install AgentSync for shared project repos plus the skill drift checker.
  home.packages = [ agentsync herdrPlugins neovimPlugins skillsCheck ];
}
