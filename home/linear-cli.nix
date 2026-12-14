{ lib, stdenv, fetchurl, autoPatchelfHook }:
let
  targets = {
    x86_64-linux = {
      target = "x86_64-unknown-linux-gnu";
      hash = "sha256-re8Gob13NflkVhrHSjpT8keNgq9zAsReR/hxgho0fZo=";
    };
    aarch64-darwin = {
      target = "aarch64-apple-darwin";
      hash = "sha256-2cbfcS5aYLyu9+FyNufxZpJwruZg09jsSgwk/+l/Ajk=";
    };
  };
  platform = targets.${stdenv.hostPlatform.system};
in
stdenv.mkDerivation rec {
  pname = "linear-cli";
  version = "4.1.0";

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
