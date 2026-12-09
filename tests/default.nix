{ system ? builtins.currentSystem }:
let
  lock = builtins.fromJSON (builtins.readFile ../devenv.lock);
  source = name: (builtins.fetchTree lock.nodes.${name}.locked).outPath;
  pkgs = import (source "nixpkgs") {
    inherit system;
    config.allowUnfree = true;
  };
  homeManager.lib = import "${source "home-manager"}/lib" { inherit (pkgs) lib; };
  args = { inherit pkgs homeManager; };
in
{
  fish = import ./fish-home.nix args;
  ssh = import ./ssh-home.nix args;
  omarchy = import ./omarchy-home.nix args;
  ownership = import ./ownership.nix args;
  docker = import ./docker-home.nix args;
  herdr = import ./herdr-plugins.nix { inherit pkgs; };
  plugins = import ./plugins-home.nix args;
  codex = import ./codex-home.nix args;
  claude = import ./claude-home.nix args;
  antigravity = import ./antigravity-home.nix args;
  mbx = import ./mbx.nix { inherit pkgs; };
  linear = import ./linear-cli.nix { inherit pkgs; };
  earshot = import ./earshot.nix { inherit pkgs; };
  openvector = import ./openvector.nix { inherit pkgs; };
}
