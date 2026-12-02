{ pkgs, homeManager }:
let
  agentsync = pkgs.callPackage ../home/agentsync.nix { };
  cfg = (homeManager.lib.homeManagerConfiguration {
    inherit pkgs;
    modules = [ ../home/plugins.nix ../home/fish.nix {
      home.username = "plugins-test";
      home.homeDirectory = "/tmp/dotfiles-plugins-test";
      home.stateVersion = "26.05";
      programs.fish.generateCompletions = false;
    } ];
  }).config;
  pins = builtins.fromJSON (builtins.readFile ../plugins/fish.json);
  skillsCheck = pkgs.lib.findFirst
    (package: (package.pname or package.name) == "dotfiles-skills-check")
    (throw "dotfiles-skills-check missing from home.packages")
    cfg.home.packages;
  agentFiles = builtins.filter (name: builtins.any
    (prefix: pkgs.lib.hasPrefix prefix name) [ ".agents/" ".claude/" ".codex/" ])
    (builtins.attrNames cfg.home.file);
in
assert builtins.all (entry: entry.assertion) cfg.assertions;
assert pins.plugins == [ ];
assert cfg.programs.fish.plugins == [ ];
assert !(cfg.xdg.configFile ? "fish/fish_plugins");
assert !(cfg.home.activation ? herdrPlugins);
assert !(cfg.home.activation ? agentSkills);
assert agentFiles == [ ];
assert builtins.elem agentsync cfg.home.packages;
assert !(builtins.any (package: (package.pname or package.name) == "dotfiles-agents-plugins") cfg.home.packages);
pkgs.runCommand "dotfiles-plugin-managers-check" {
  nativeBuildInputs = [ pkgs.bash pkgs.neovim pkgs.fish pkgs.jq pkgs.python3 agentsync skillsCheck ];
  wrappers = builtins.filter (package: pkgs.lib.hasPrefix "dotfiles-" package.name) cfg.home.packages;
} ''
  export PYTHONDONTWRITEBYTECODE=1
  test -x ${agentsync}/bin/agentsync
  ${agentsync}/bin/agentsync --version | grep -F 1.53.1
  test -x ${skillsCheck}/bin/dotfiles-skills-check
  python3 ${./skills-check.py} ${skillsCheck}/bin/dotfiles-skills-check
  mkdir -p source/.claude-plugin source/config source/tests
  cp ${../.claude-plugin/marketplace.json} source/.claude-plugin/marketplace.json
  cp -R ${../agent-skills} source/agent-skills
  bash ${../tests/agentsync.bash} ${agentsync}/bin/agentsync "$PWD/source"
  (cd source/agent-skills; python3 scripts/sync.py --list; python3 -m unittest discover -s scripts -p 'test_*.py')
  cp -R ${../config/nvim} source/config/nvim
  cp ${../tests/neovim-state.lua} source/tests/neovim-state.lua
  cd source
  nvim --headless -u NONE -i NONE -l tests/neovim-state.lua
  for wrapper in $wrappers; do test -d "$wrapper/bin"; done
  touch "$out"
''
