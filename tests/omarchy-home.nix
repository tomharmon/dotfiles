{ pkgs, homeManager }:
let
  home = homeManager.lib.homeManagerConfiguration {
    inherit pkgs;
    modules = [
      ../home/fish.nix
      ../home/omarchy-fish.nix
      {
        home.username = "fish-test";
        home.homeDirectory = "/tmp/dotfiles-fish-test";
        home.stateVersion = "26.05";
        programs.fish.generateCompletions = false;
      }
    ];
  };
  cfg = home.config;
  init = cfg.xdg.configFile."fish/conf.d/init.fish".source;
in
assert pkgs.lib.hasInfix "env-bootstrap" cfg.programs.fish.shellInit;
assert pkgs.lib.hasInfix "setup-omarchy-fish.bash" cfg.home.activation.omarchyFish.data;
assert cfg.xdg.configFile."bash/omarchy-fish.bash".source == ../config/bash/omarchy-fish.bash;
assert !(pkgs.lib.hasInfix "starship init" (builtins.readFile init));
assert !(pkgs.lib.hasInfix "zoxide init" (builtins.readFile init));
assert !(pkgs.lib.hasInfix "mise activate" (builtins.readFile init));
assert !(pkgs.lib.hasInfix "mise activate" cfg.xdg.configFile."fish/conf.d/mise-activate.fish".text);
assert pkgs.lib.hasPrefix (builtins.readFile ../config/fish/omarchy.fish) cfg.programs.fish.shellInit;
assert cfg.programs.starship.enableFishIntegration;
assert cfg.programs.zoxide.enableFishIntegration;
assert !cfg.programs.bash.enable;
assert builtins.all (entry: entry.assertion) cfg.assertions;
pkgs.runCommand "dotfiles-omarchy-fish-check" {
  nativeBuildInputs = [ pkgs.bash pkgs.fish ];
} ''
  fish --no-config --no-execute ${cfg.xdg.configFile."fish/config.fish".source} ${init}
  bash ${../tests/omarchy-fish.bash} ${../scripts/setup-omarchy-fish.bash} ${../config/bash/omarchy-fish.bash}
  fish --no-config ${../tests/herdr-fish.fish} ${../config/fish/omarchy.fish}
  mkdir -p "$TMPDIR/omarchy/default/bash"
  printf 'export OMARCHY_PATH="%s"\nexport PATH="/host/wrappers:$PATH"\n' "$TMPDIR/omarchy" > "$TMPDIR/omarchy/default/bash/env-bootstrap"
  substitute ${../config/fish/omarchy.fish} "$TMPDIR/omarchy.fish" \
    --replace-fail /usr/share/omarchy "$TMPDIR/omarchy"
  fish --no-config -c '
    set -l original (string join : -- $PATH)
    set -gx DEVENV_PROFILE /project/profile
    source "$argv[1]"
    test "$PATH" = "$original"; or exit 1
    test "$OMARCHY_PATH" = "$argv[2]"; or exit 1
    set -e DEVENV_PROFILE
    source "$argv[1]"
    test "$PATH[1]" = /host/wrappers; or exit 1
  ' "$TMPDIR/omarchy.fish" "$TMPDIR/omarchy"
  touch "$out"
''
