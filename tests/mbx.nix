{ pkgs }:
let
  mbx = pkgs.callPackage ../home/mbx.nix { };
  common = import ../home/common.nix { inherit pkgs; lib = pkgs.lib; };
  mbxConfig = builtins.fromTOML common.xdg.configFile."mbx/config.toml".text;
  cargoConfig = builtins.fromTOML (builtins.readFile common.home.file.".cargo/config.toml".source);
  cargoShim = common.xdg.dataFile."mbx/bin/cargo";
in
assert mbx.version == "2.0.1";
assert mbxConfig.incremental == true;
assert mbxConfig.gc.max_total_size == "150GiB";
assert !(cargoConfig ? build && cargoConfig.build ? rustc-wrapper);
assert cargoConfig.target."x86_64-unknown-linux-gnu".linker == "clang";
assert cargoShim.executable == true;
pkgs.runCommand "dotfiles-mbx-check" { } ''
  test "$(${mbx}/bin/mbx --version)" = 'mbx 2.0.1'
  test -s ${mbx}/share/fish/vendor_completions.d/mbx.fish
  test -s ${mbx}/share/bash-completion/completions/mbx.bash
  test -s ${mbx}/share/zsh/site-functions/_mbx
  ${pkgs.lib.optionalString pkgs.stdenv.hostPlatform.isLinux ''
    test -x ${pkgs.mold}/bin/mold
    test -x ${pkgs.clang}/bin/clang
  ''}
  touch "$out"
''
