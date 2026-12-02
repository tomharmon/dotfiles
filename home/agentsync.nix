{ lib, stdenvNoCC, fetchurl }:
let
  archives = {
    x86_64-linux = {
      platform = "x86_64-unknown-linux-musl";
      sha256 = "74b6c3c669b731787298bd0651f299e097292d9cc94a80a23665d52279b9fd8d";
    };
    aarch64-darwin = {
      platform = "aarch64-apple-darwin";
      sha256 = "d7f0e0fefda5748878a7aa2c10ead81eaccbb4afe5d5f9f961360b4b976eb97f";
    };
  };
  archive = archives.${stdenvNoCC.hostPlatform.system};
in
stdenvNoCC.mkDerivation rec {
  pname = "agentsync";
  version = "1.53.1";
  src = fetchurl {
    url = "https://github.com/dallay/agentsync/releases/download/v${version}/agentsync-${version}-${archive.platform}.tar.gz";
    inherit (archive) sha256;
  };
  dontConfigure = true;
  dontBuild = true;
  dontStrip = true;
  installPhase = ''
    runHook preInstall
    install -Dm755 agentsync "$out/bin/agentsync"
    install -Dm644 LICENSE "$out/share/licenses/agentsync/LICENSE"
    runHook postInstall
  '';
  meta = {
    description = "Locked portable AI skills and MCP configuration";
    homepage = "https://github.com/dallay/agentsync";
    license = lib.licenses.mit;
    platforms = builtins.attrNames archives;
    mainProgram = "agentsync";
  };
}
