{ pkgs }:
let
  common = import ../home/common.nix { inherit pkgs; lib = pkgs.lib; };
  linear = pkgs.callPackage ../home/linear-cli.nix { };
in
assert builtins.any (package: package.outPath == linear.outPath) common.home.packages;
pkgs.runCommand "dotfiles-linear-cli-check" { } ''
  ${linear}/bin/linear --version | ${pkgs.gnugrep}/bin/grep -F '4.0.0'
  ${linear}/bin/linear auth --help > /dev/null
  ${linear}/bin/linear issue --help > /dev/null
  touch "$out"
''
