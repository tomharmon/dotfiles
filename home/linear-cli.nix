{ lib, stdenv, fetchurl, autoPatchelfHook }:
let
  targets = {
    x86_64-linux = {
      target = "x86_64-unknown-linux-gnu";
      hash = "sha256-4Yk5Qp5X3potjPX0UKOEq6At8mT+lLfk2YFISv0hgDI=";
    };
    aarch64-darwin = {
      target = "aarch64-apple-darwin";
      hash = "sha256-gGZYMRSl+YoUOV76jSvOAev17of9X4F9odIvSjcpuzU=";
    };
  };
  platform = targets.${stdenv.hostPlatform.system};
in
stdenv.mkDerivation rec {
  pname = "linear-cli";
  version = "4.0.0";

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
