{ pkgs }:
let
  common = import ../home/common.nix { inherit pkgs; lib = pkgs.lib; };
  openvector = pkgs.callPackage ../home/openvector.nix { };
in
assert builtins.any (package: package.outPath == openvector.outPath) common.home.packages;
pkgs.runCommand "dotfiles-openvector-check" { } ''
  ${openvector}/bin/openvector --help > /dev/null
  touch "$out"
''
