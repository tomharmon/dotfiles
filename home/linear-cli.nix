{ lib, stdenv, fetchurl, autoPatchelfHook }:
let
  targets = {
    x86_64-linux = {
      target = "x86_64-unknown-linux-gnu";
      hash = "sha256:bf7712097ce6a01e8a379de8357eca66d5748050201d336ba787b6ad3687f3e7";
    };
    aarch64-darwin = {
      target = "aarch64-apple-darwin";
      hash = "sha256:bba81cf3ce19f3486f1ada52cf9841a8d749fca716338ea684e6b3b08a706954";
    };
  };
  platform = targets.${stdenv.hostPlatform.system};
in
stdenv.mkDerivation rec {
  pname = "linear-cli";
  version = "3.1.0";

  src = fetchurl {
    url = "https://github.com/schpet/linear-cli/releases/download/v${version}/linear-${platform.target}.tar.xz";
    inherit (platform) hash;
  };

  nativeBuildInputs = lib.optionals stdenv.hostPlatform.isLinux [ autoPatchelfHook ];
  buildInputs = lib.optionals stdenv.hostPlatform.isLinux [ stdenv.cc.cc.lib ];
  dontBuild = true;
  installPhase = ''
    runHook preInstall
    install -Dm755 linear "$out/bin/linear"
    install -Dm644 LICENSE "$out/share/licenses/linear-cli/LICENSE"
    install -Dm644 THIRD_PARTY_LICENSES.md "$out/share/licenses/linear-cli/THIRD_PARTY_LICENSES.md"
    runHook postInstall
  '';

  doInstallCheck = true;
  installCheckPhase = ''
    runHook preInstallCheck
    "$out/bin/linear" --version | grep -F '${version}'
    runHook postInstallCheck
  '';

  meta = {
    description = "Command-line client for Linear issue tracking";
    homepage = "https://github.com/schpet/linear-cli";
    license = lib.licenses.isc;
    mainProgram = "linear";
    platforms = builtins.attrNames targets;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
}
