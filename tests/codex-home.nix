{ pkgs, homeManager }:
let
  expectedSkills = import ../home/agent-skills.nix { inherit (pkgs) lib; };
  cfg = (homeManager.lib.homeManagerConfiguration {
    inherit pkgs;
    modules = [ ../home/codex.nix {
      home.username = "codex-test";
      home.homeDirectory = "/tmp/dotfiles-codex-test";
      home.stateVersion = "26.05";
    } ];
  }).config;
in
assert builtins.all (entry: entry.assertion) cfg.assertions;
assert cfg.programs.codex.enable;
assert cfg.programs.codex.mutableSettings;
assert cfg.programs.codex.settings == {
  sandbox_mode = "workspace-write";
  approval_policy = "on-request";
  approvals_reviewer = "auto_review";
};
assert cfg.programs.codex.skills == expectedSkills;
assert expectedSkills ? grug && expectedSkills ? verify && expectedSkills ? tdd;
assert cfg.home.file ? ".codex/skills/grug" && cfg.home.file ? ".codex/skills/tdd";
assert !(cfg.home.file ? ".codex/skills");
assert cfg.programs.codex.plugins == [ ];
assert cfg.programs.codex.marketplaces == { };
assert !(cfg.home.file ? ".codex/config.toml");
assert cfg.home.file.".codex/rules/default.rules".source == ../config/codex/default.rules;
assert cfg.home.activation.codexMutableSettings.after == [ "linkGeneration" ];
pkgs.runCommand "dotfiles-codex-permissions-check" {
  nativeBuildInputs = [ pkgs.bash pkgs.python3 pkgs.codex ];
  merge = cfg.home.activation.codexMutableSettings.data;
} ''
  export HOME="$TMPDIR/home"
  export CODEX_HOME="$HOME/.codex"
  mkdir -p "$CODEX_HOME" /tmp/dotfiles-codex-test/.codex
  trap 'rm -rf /tmp/dotfiles-codex-test' EXIT
  cat > /tmp/dotfiles-codex-test/.codex/config.toml <<'TOML'
  model = "keep-local-model"
  approval_policy = "never"
  [projects."/private/project"]
  trust_level = "trusted"
  [mcp_servers.local]
  command = "my-local-server"
  [mcp_servers.local.env]
  PRIVATE_FIXTURE = "do-not-sync"
  TOML
  chmod 600 /tmp/dotfiles-codex-test/.codex/config.toml
  cp /tmp/dotfiles-codex-test/.codex/config.toml "$TMPDIR/before.toml"
  run() { "$@"; }
  errorEcho() { echo "$@" >&2; }
  eval "$merge"
  python3 - <<'PY'
  import os, pathlib, tomllib
  path = pathlib.Path("/tmp/dotfiles-codex-test/.codex/config.toml")
  assert path.is_file() and not path.is_symlink()
  assert path.stat().st_mode & 0o777 == 0o600
  before = tomllib.loads((pathlib.Path(os.environ["TMPDIR"]) / "before.toml").read_text())
  after = tomllib.loads(path.read_text())
  assert after.pop("approval_policy") == "on-request"
  assert after.pop("approvals_reviewer") == "auto_review"
  assert after.pop("sandbox_mode") == "workspace-write"
  before.pop("approval_policy")
  assert before == after
  PY
  cp /tmp/dotfiles-codex-test/.codex/config.toml "$TMPDIR/once.toml"
  eval "$merge"
  cmp /tmp/dotfiles-codex-test/.codex/config.toml "$TMPDIR/once.toml"
  printf '[invalid' > /tmp/dotfiles-codex-test/.codex/config.toml
  cp /tmp/dotfiles-codex-test/.codex/config.toml "$TMPDIR/invalid.toml"
  if (eval "$merge"); then exit 1; fi
  cmp /tmp/dotfiles-codex-test/.codex/config.toml "$TMPDIR/invalid.toml"
  python3 ${./codex-rules.py} ${pkgs.codex}/bin/codex ${../config/codex/default.rules}
  touch "$out"
''
