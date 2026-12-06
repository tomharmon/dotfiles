{ pkgs }:
let
  kache = (import ../home/cargo-packages.nix { inherit pkgs; }).kache;
  common = import ../home/common.nix { inherit pkgs; lib = pkgs.lib; };
  cacheConfig = builtins.fromTOML common.xdg.configFile."kache/config.toml".text;
  cargoConfig = builtins.fromTOML (builtins.readFile common.home.file.".cargo/config.toml".source);
in
assert kache.version == "2.5.0";
assert common.home.sessionVariables.KACHE_MAX_SIZE == "150GB";
assert cacheConfig.cache.local_max_size == "150GB";
assert cargoConfig.build.rustc-wrapper == "kache";
pkgs.runCommand "dotfiles-kache-check" { } ''
  test "$(${kache}/bin/kache --version)" = 'kache 2.5.0'
  ${kache}/bin/kache-engine --version | ${pkgs.gnugrep}/bin/grep -F '2.5.0'
  test -s ${kache}/share/fish/vendor_completions.d/kache.fish
  test -s ${kache}/share/bash-completion/completions/kache.bash
  test -s ${kache}/share/zsh/site-functions/_kache
  test -f ${kache.shims}/bin/.kache-shims
  for name in cc c++ gcc g++ clang clang++ cargo rustdoc; do
    test "$(readlink ${kache.shims}/bin/$name)" = '${kache}/bin/kache'
  done
  touch "$out"
''
