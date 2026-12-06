# Pinned Mr. Boxington (`mbx`) build cache and target directory manager.
{
  lib,
  stdenvNoCC,
  fetchurl,
  installShellFiles,
}:
let
  targets = {
    x86_64-linux = {
      target = "x86_64-unknown-linux-musl";
      hash = "sha256-4FeUqEucjXokZzP/OvSeUSF6ay9+9Q61aFYg1BbmUEc=";
    };
    aarch64-darwin = {
      target = "aarch64-apple-darwin";
      hash = "sha256-6xhD1m9YyYeagVxwAGujqE3+eZb6sQ7y4v308TTjXpI=";
    };
  };
  platform = targets.${stdenvNoCC.hostPlatform.system};
in
stdenvNoCC.mkDerivation rec {
  pname = "mbx";
  version = "2.0.1";

  src = fetchurl {
    url = "https://github.com/jdx/mr-boxington/releases/download/v${version}/mbx-${platform.target}.tar.gz";
    inherit (platform) hash;
  };

  sourceRoot = ".";
  nativeBuildInputs = [ installShellFiles ];
  dontBuild = true;

  installPhase = ''
    runHook preInstall
    install -Dm755 mbx "$out/bin/mbx"
    install -Dm644 LICENSE "$out/share/licenses/mbx/LICENSE"
    install -Dm644 NOTICE "$out/share/licenses/mbx/NOTICE"
    installShellCompletion --cmd mbx \
      --bash <("$out/bin/mbx" completion bash) \
      --fish <("$out/bin/mbx" completion fish) \
      --zsh <("$out/bin/mbx" completion zsh)
    runHook postInstall
  '';

  doInstallCheck = true;
  installCheckPhase = ''
    runHook preInstallCheck
    "$out/bin/mbx" --version | grep -F '${version}'
    runHook postInstallCheck
  '';

  meta = {
    description = "Zero-copy Rust build cache and target directory manager";
    homepage = "https://mr-boxington.jdx.dev/";
    license = lib.licenses.mit;
    mainProgram = "mbx";
    platforms = builtins.attrNames targets;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
}
