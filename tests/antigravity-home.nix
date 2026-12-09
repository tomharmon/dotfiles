{ pkgs, homeManager }:
let
  permissions = import ../config/antigravity/permissions.nix { inherit (pkgs) lib; };
  cfg = (homeManager.lib.homeManagerConfiguration {
    inherit pkgs;
    modules = [ ../home/antigravity.nix {
      home.username = "antigravity-test";
      home.homeDirectory = "/tmp/dotfiles-antigravity-test";
      home.stateVersion = "26.05";
    } ];
  }).config;
in
assert builtins.all (entry: entry.assertion) cfg.assertions;
assert builtins.elem pkgs.antigravity-cli cfg.home.packages;
assert !(cfg.home.file ? ".gemini/antigravity-cli/settings.json");
assert cfg.home.activation.antigravitySettings.after == [ "linkGeneration" ];
assert permissions.ask == [ ];
pkgs.runCommand "dotfiles-antigravity-permissions-check" {
  nativeBuildInputs = [ pkgs.bash pkgs.python3 ];
  merge = cfg.home.activation.antigravitySettings.data;
  expected = builtins.toJSON permissions;
} ''
  mkdir -p /tmp/dotfiles-antigravity-test/.gemini/antigravity-cli
  trap 'rm -rf /tmp/dotfiles-antigravity-test' EXIT
  run() { "$@"; }
  errorEcho() { echo "$@" >&2; }

  # Fresh creation when settings.json does not exist yet.
  eval "$merge"
  python3 - <<'PY'
  import json, os, pathlib
  path = pathlib.Path("/tmp/dotfiles-antigravity-test/.gemini/antigravity-cli/settings.json")
  assert path.is_file() and not path.is_symlink()
  assert path.stat().st_mode & 0o777 == 0o600
  assert json.loads(path.read_text()) == {"permissions": json.loads(os.environ["expected"])}
  PY

  # Merge into an existing settings.json while preserving local keys.
  cat > /tmp/dotfiles-antigravity-test/.gemini/antigravity-cli/settings.json <<'JSON'
  {
    "agentMode": "auto",
    "model": "keep-local-model",
    "statusLine": {"command": "echo keep-local-status"},
    "permissions": {
      "allow": ["command(*)"],
      "ask": ["command(*)"],
      "deny": ["command(ls)"]
    }
  }
  JSON
  chmod 600 /tmp/dotfiles-antigravity-test/.gemini/antigravity-cli/settings.json
  cp /tmp/dotfiles-antigravity-test/.gemini/antigravity-cli/settings.json "$TMPDIR/before.json"
  eval "$merge"
  python3 ${./antigravity-settings.py}
  cp /tmp/dotfiles-antigravity-test/.gemini/antigravity-cli/settings.json "$TMPDIR/once.json"
  eval "$merge"
  cmp /tmp/dotfiles-antigravity-test/.gemini/antigravity-cli/settings.json "$TMPDIR/once.json"

  # Reject malformed JSON without modifying the existing file.
  for invalid in '[invalid' '[]' '{} {}'; do
    printf '%s\n' "$invalid" > /tmp/dotfiles-antigravity-test/.gemini/antigravity-cli/settings.json
    cp /tmp/dotfiles-antigravity-test/.gemini/antigravity-cli/settings.json "$TMPDIR/invalid.json"
    if (eval "$merge"); then exit 1; fi
    cmp /tmp/dotfiles-antigravity-test/.gemini/antigravity-cli/settings.json "$TMPDIR/invalid.json"
  done
  touch "$out"
''
