{ pkgs }:
let
  version = "2.1.337";
in
if pkgs.lib.versionAtLeast pkgs.claude-code.version version then
  pkgs.claude-code
else
  # Keep Nixpkgs' wrappers and sandbox dependencies while its release pin catches up.
  pkgs.claude-code.override {
    manifest = {
      inherit version;
      platforms = {
        darwin-arm64 = {
          binary = "claude.zst";
          checksum = "84368621dcb97a94a811160bd2b00dbe890f14e96251c51d115d9a15e3655eea";
        };
        linux-x64 = {
          binary = "claude.zst";
          checksum = "ed9c665a03a0c26f0fb42e8b7a1d50772ed0f38bebcbecaf15960b54e5f5c3ca";
        };
      };
    };
  }
