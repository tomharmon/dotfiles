{ pkgs }:
let
  common = import ../home/common.nix { inherit pkgs; lib = pkgs.lib; };
  earshot = pkgs.callPackage ../home/earshot.nix { };
in
assert builtins.any (package: package.outPath == earshot.outPath) common.home.packages;
pkgs.runCommand "dotfiles-earshot-check" { } ''
  export HOME="$TMPDIR"
  test "$(${earshot}/bin/earshot --version)" = 'earshot ${earshot.version}'
  ${earshot}/bin/earshot make "a soft success sound" -o success.ogg
  ${pkgs.ffmpeg}/bin/ffmpeg -v error -i success.ogg -f null -
  touch "$out"
''
