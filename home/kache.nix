# Pinned with the companion engine and generated shell completions.
{
  fetchFromGitHub,
  installShellFiles,
  lib,
  nix-update-script,
  pkg-config,
  rustPlatform,
  sqlite,
  stdenv,
  versionCheckHook,
  zstd,
}:
rustPlatform.buildRustPackage (finalAttrs: {
  pname = "kache";
  version = "2.2.0";
  __structuredAttrs = true;

  outputs = [ "out" ] ++ lib.optional stdenv.hostPlatform.isUnix "shims";

  src = fetchFromGitHub {
    owner = "kunobi-ninja";
    repo = "kache";
    tag = "v${finalAttrs.version}";
    hash = "sha256-q0B7gnWphc/h4QduBahvZcSL8LfBxNROsoCyp1w+uJY=";
  };

  cargoHash = "sha256-EPtQ79pC5vrCwZPv/30V38v3TaeQ2KGA1kz/Quasu2k=";

  nativeBuildInputs = [ installShellFiles pkg-config ];
  buildInputs = [ sqlite zstd ];
  nativeInstallCheckInputs = [ versionCheckHook ];

  cargoBuildFlags = [
    "-p"
    "kache"
    "--bins"
  ];

  env.RUSTC_WRAPPER = "";

  # The upstream suite is expensive to compile and has filesystem-sensitive failures on Hydra:
  # - cli::tests::target_rows_report_each_worktree_and_sort_by_what_frees_most
  #   reports equal reclaimable sizes for different-sized fixtures on ZFS.
  # - target_cleanup::tests::pressure_recovery_waits_for_a_build_lock_then_removes_an_idle_target
  #   assumes a 64 KiB fixture has at least 64 KiB of reclaimable space.
  doCheck = false;
  doInstallCheck = true;

  postInstallCheck = ''
    test -x "$out/bin/kache-engine"
    "$out/bin/kache-engine" --version | grep -F '${finalAttrs.version}'
  '';

  postInstall = lib.optionalString stdenv.hostPlatform.isUnix ''
    installShellCompletion --cmd kache \
      --bash <("$out/bin/kache" completions bash) \
      --fish <("$out/bin/kache" completions fish) \
      --zsh <("$out/bin/kache" completions zsh)
    mkdir -p "$shims/bin"
    for name in cc c++ gcc g++ clang clang++ cargo rustdoc; do
      ln -s "$out/bin/kache" "$shims/bin/$name"
    done
    # Let another kache on PATH recognize and skip this shim directory.
    touch "$shims/bin/.kache-shims"
  '';

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Zero-copy, content-addressed build cache for Rust, C/C++ and more";
    homepage = "https://github.com/kunobi-ninja/kache";
    license = lib.licenses.asl20;
    mainProgram = "kache";
    maintainers = with lib.maintainers; [ stefanboca ];
  };
})
