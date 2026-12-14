{ pkgs }:
let
  version = "2.1.346";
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
          checksum = "c9458c623c8ed12e01f97fd75e7bacb5e401a624b7da2ede0c346e44d30541a3";
        };
        linux-x64 = {
          binary = "claude.zst";
          checksum = "1f7663578db0a763a9cc295f4176fdcf9c680c019345f4925a77e35f43a3553e";
        };
      };
    };
  }
