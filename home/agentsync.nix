{ lib, stdenvNoCC, fetchurl }:
let
  archives = {
    x86_64-linux = {
      platform = "x86_64-unknown-linux-musl";
      sha256 = "1956f5d9a5952d52f72c27d53992d6bc8d6e665155a41ba34def590b1961299a";
    };
    aarch64-darwin = {
      platform = "aarch64-apple-darwin";
      sha256 = "21dbe41da183ee4c24067c96f6ef3940db759be5cee61651121e2310752fdddf";
    };
  };
  archive = archives.${stdenvNoCC.hostPlatform.system};
in
stdenvNoCC.mkDerivation rec {
  pname = "agentsync";
  version = "1.54.0";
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
