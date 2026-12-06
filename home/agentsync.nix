{ lib, stdenvNoCC, fetchurl }:
let
  archives = {
    x86_64-linux = {
      platform = "x86_64-unknown-linux-musl";
      sha256 = "8de319217cc1797262b59f84a60d661b0621f540d9dab1695a06783717ffa4af";
    };
    aarch64-darwin = {
      platform = "aarch64-apple-darwin";
      sha256 = "ef72f00ec7700503e2eae6f4b4d5afe529715af6256c03eec1fe82226c62171a";
    };
  };
  archive = archives.${stdenvNoCC.hostPlatform.system};
in
stdenvNoCC.mkDerivation rec {
  pname = "agentsync";
  version = "1.53.2";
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
