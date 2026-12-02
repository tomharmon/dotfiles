{ pkgs }:
let
  version = "2.1.329";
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
          checksum = "702e5ce4475e0446e7a7a1eef148f251f5e5e47b0902b6ae2e7b00f3d426f2a2";
        };
        linux-x64 = {
          binary = "claude.zst";
          checksum = "e5e52a50cfab8a3573a4896846f499488d822b34e89a4994d8bc990aaf2846c4";
        };
      };
    };
  }
