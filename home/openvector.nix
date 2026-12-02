{ lib, stdenv, fetchurl, autoPatchelfHook }:
let
  dirs = {
    x86_64-linux = "linux-x64";
    aarch64-darwin = "darwin-arm64";
  };
  dir = dirs.${stdenv.hostPlatform.system};
in
stdenv.mkDerivation rec {
  pname = "openvector";
  version = "0.1.5";

  # The npm package bundles the standalone native CLI; only that binary is used.
  src = fetchurl {
    url = "https://registry.npmjs.org/openvector/-/openvector-${version}.tgz";
    hash = "sha512-A4q5PuE3oeAZZV7CSlfTElpP06jW9yA/WnfpEzbhjEB+AONoPsvZX0k5RnWBElWglXj1T0pTqddmrchFwkNupw==";
  };
  sourceRoot = "package";

  nativeBuildInputs = lib.optionals stdenv.hostPlatform.isLinux [ autoPatchelfHook ];
  buildInputs = lib.optionals stdenv.hostPlatform.isLinux [ stdenv.cc.cc.lib ];
  dontBuild = true;
  installPhase = ''
    runHook preInstall
    install -Dm755 native/${dir}/openvector "$out/bin/openvector"
    install -Dm644 LICENSE "$out/share/licenses/openvector/LICENSE"
    install -Dm644 native/${dir}/rust-licenses.txt "$out/share/licenses/openvector/rust-licenses.txt"
    install -Dm644 native/${dir}/toolchain-licenses.txt "$out/share/licenses/openvector/toolchain-licenses.txt"
    cp -r native/licenses/. "$out/share/licenses/openvector/"
    runHook postInstall
  '';

  doInstallCheck = true;
  installCheckPhase = ''
    runHook preInstallCheck
    "$out/bin/openvector" --help >/dev/null
    runHook postInstallCheck
  '';

  meta = {
    description = "Raster-to-vector conversion CLI";
    homepage = "https://github.com/Microck/openvector";
    license = lib.licenses.mit;
    mainProgram = "openvector";
    platforms = builtins.attrNames dirs;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
}
