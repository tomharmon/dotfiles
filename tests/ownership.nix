{ pkgs, homeManager }:
let
  mkHome = module: (homeManager.lib.homeManagerConfiguration {
    inherit pkgs;
    modules = [ module {
      home.stateVersion = "26.05";
      programs.fish.generateCompletions = false;
    } ];
  }).config;
  linux = mkHome ../home/linux.nix;
  rootless = mkHome { imports = [ ../home/linux.nix ../home/docker-linux.nix ]; };
  omarchy = mkHome ../home/omarchy.nix;
  miseConfig = omarchy.xdg.configFile."mise/conf.d/50-home-manager.toml".source;
  ghostty = omarchy.xdg.configFile."ghostty/dotfiles.conf".text;
in
assert !(linux.xdg.configFile ? "fish/conf.d/init.fish");
assert !(linux.home.activation ? omarchyFish);
assert !omarchy.xdg.configFile."nvim".recursive;
assert !linux.programs.mise.enable;
assert linux.xdg.configFile."ghostty/config".enable;
assert !omarchy.xdg.configFile."ghostty/config".enable;
assert omarchy.xdg.configFile."ghostty/dotfiles.conf".enable;
assert !(pkgs.lib.hasInfix "font-family" ghostty);
assert !(pkgs.lib.hasInfix "theme =" ghostty);
assert pkgs.lib.hasInfix "/bin/fish --login" ghostty;
assert omarchy.programs.mise.enable;
assert omarchy.programs.mise.package == null;
assert omarchy.programs.mise.mutableSettings;
assert !omarchy.programs.mise.enableFishIntegration;
assert !omarchy.programs.mise.enableBashIntegration;
assert !(omarchy.xdg.configFile ? "mise/config.toml");
assert builtins.elem pkgs.antigravity-cli linux.home.packages;
assert builtins.elem pkgs.antigravity-cli omarchy.home.packages;
assert builtins.elem pkgs.docker omarchy.home.packages;
assert omarchy.systemd.user.services.docker == rootless.systemd.user.services.docker;
assert omarchy.xdg.configFile."docker/daemon.json".source == rootless.xdg.configFile."docker/daemon.json".source;
assert pkgs.lib.hasInfix "unix://$XDG_RUNTIME_DIR/docker.sock" omarchy.programs.fish.shellInit;
assert !(builtins.elem pkgs.mise omarchy.home.packages);
assert !(builtins.elem pkgs._1password-cli omarchy.home.packages);
assert builtins.all (entry: entry.assertion) (linux.assertions ++ omarchy.assertions);
pkgs.runCommand "dotfiles-ownership-check" {
  nativeBuildInputs = [ pkgs.antigravity-cli pkgs.bash pkgs.mise pkgs.jq ];
} ''
  agy --version | grep -F '${pkgs.antigravity-cli.version}'
  bash ${../tests/omarchy-ghostty.bash} ${../scripts/setup-omarchy-ghostty.bash}

  export HOME="$TMPDIR/mise-home"
  export XDG_CONFIG_HOME="$HOME/.config"
  export XDG_CACHE_HOME="$HOME/.cache"
  export XDG_DATA_HOME="$HOME/.local/share"
  export MISE_SYSTEM_CONFIG_DIR="$TMPDIR/mise-system"
  mkdir -p "$XDG_CONFIG_HOME/mise/conf.d" "$MISE_SYSTEM_CONFIG_DIR/conf.d" "$TMPDIR/project"
  cp ${miseConfig} "$XDG_CONFIG_HOME/mise/conf.d/50-home-manager.toml"
  printf '[tools]\nnode = "latest"\nclaude = "latest"\n"npm:cf" = "latest"\nantigravity-cli = "latest"\n' > "$MISE_SYSTEM_CONFIG_DIR/conf.d/omarchy-tools.toml"
  cd "$TMPDIR/project"
  mise settings get disable_tools | jq -e 'index("node") != null and index("claude") != null and index("npm:cf") != null and index("antigravity-cli") != null'
  mise ls --json | jq -e 'has("node") == false and has("claude") == false and has("npm:cf") == false and has("antigravity-cli") == false'
  touch "$out"
''
