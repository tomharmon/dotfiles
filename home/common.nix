{ lib, pkgs, ... }:
let
  cargoPackages = import ./cargo-packages.nix { inherit pkgs; };
  mbx = pkgs.callPackage ./mbx.nix { };
in
{
  imports = [ ./fish.nix ./git.nix ./tools.nix ./ssh.nix ./plugins.nix ./codex.nix ./claude.nix ];

  home.stateVersion = "26.05";

  xdg.enable = true;
  xdg.configFile = {
    "mbx/config.toml".text = ''
      incremental = true

      [gc]
      max_total_size = "150GiB"
    '';
    "fish/functions/copen.fish".source = ../config/fish/functions/copen.fish;
    "fish/functions/obswiki.fish".source = ../config/fish/functions/obswiki.fish;
    "fish/functions/wt.fish".source = ../config/fish/functions/wt.fish;
    "worktrunk/config.toml".source = ../config/worktrunk.toml;
    "nvim" = {
      source = ../config/nvim;
    };
  };
  xdg.dataFile."mbx/bin/cargo" = {
    executable = true;
    text = ''
      #!/bin/sh
      MBX_CARGO_SHIM_MODE=1
      MBX_CARGO_SHIM_PATH="$0"
      export MBX_CARGO_SHIM_MODE MBX_CARGO_SHIM_PATH
      exec ${mbx}/bin/mbx "$@"
    '';
  };

  home.file.".vimrc".source = ../config/.vimrc;
  home.file.".cargo/config.toml".source = ../config/cargo/config.toml;

  home.packages = (with pkgs; [
    ansible # Run Ansible playbooks (ansible-playbook).
    antigravity-cli # Google's terminal coding agent (agy).
    cursor-cli
    bottom # Terminal system monitor.
    bun # JavaScript runtime and package manager.
    cargo-chef # Cache Rust dependency builds in containers.
    cargo-dist # Build and publish release artifacts.
    cargo-edit # Edit Cargo dependencies from the CLI.
    cargo-expand # Show expanded Rust macros.
    cargo-generate # Create Rust projects from templates.
    cargo-leptos # Build Leptos web applications.
    cargo-license # List Cargo dependency licenses.
    cargo-make # Run Rust project tasks.
    cargo-sweep # Clean up unused Rust build artifacts.
    cargo-update # Update Cargo-installed executables.
    cf # Manage the Cloudflare API and Workers.
    cocogitto # Manage conventional commits and versions.
    deno # JavaScript and TypeScript runtime.
    devenv # Project environments and native shell auto-activation.
    # Both Deno and Dioxus provide dx; prefer the Dioxus app CLI.
    (lib.hiPrio dioxus-cli) # Build Dioxus web and native apps.
    dua # Inspect and reclaim disk space.
    dust # Summarize directory disk usage.
    eza # List files with richer metadata.
    fastlane # Automate mobile build and release workflows.
    fd # Find files and directories quickly.
    ffmpeg # Convert and inspect audio and video.
    flamegraph # Visualize profiling samples.
    flyctl # Deploy and manage Fly.io applications.
    git-cliff # Generate changelogs from Git history.
    gnupg # Encrypt data and manage signing keys.
    grex # Generate regular expressions from examples.
    herdr # Terminal workspace manager for AI coding agents.
    hyperfine # Benchmark command-line programs.
    imagemagick # Convert and process images.
    jless # Interactively browse JSON.
    jq # Query and transform JSON.
    just # Run project command recipes.
    k9s # Browse and manage Kubernetes clusters interactively.
    kubeconform # Validate Kubernetes manifests against schemas.
    kubectl # Manage Kubernetes resources.
    kubernetes-helm # Install and manage Helm charts.
    kustomize # Build Kubernetes manifests from overlays.
    loco # Scaffold and develop Loco web apps.
    mdbook # Build books from Markdown.
    mdbook-linkcheck2 # Check links in mdBook content.
    mdbook-mermaid # Render Mermaid diagrams in mdBook.
    nodejs_latest # Global Node.js fallback; projects can pin their own version.
    opentofu # Manage infrastructure as code.
    pgcli # PostgreSQL client with completion and syntax highlighting.
    pnpm # Manage JavaScript packages and workspaces.
    ripgrep # Search text across files.
    rust-bindgen # Generate Rust bindings for C libraries.
    rust-cbindgen # Generate C bindings for Rust libraries.
    rustup # Manage Rust toolchains.
    sqlx-cli # Manage SQLx databases and migrations.
    stripe-cli # Develop and test Stripe integrations.
    swiftlint # Lint Swift code on macOS and Linux.
    tokei # Count lines of code by language.
    tree-sitter # Generate and test syntax parsers.
    typst # Typeset documents.
    uv # Manage Python packages and environments.
    watchman # Watch project files for development tools.
    # worker-build's current Nixpkgs recipe omits zstd required by zstd-sys.
    (worker-build.overrideAttrs (old: {
      buildInputs = (old.buildInputs or [ ]) ++ [ zstd ];
    })) # Build Cloudflare Workers Rust projects.
    worktrunk # Manage Git worktrees with shell integration.
    wthrr # Show weather in the terminal.
    xan # Process CSV data from the shell.
    xh # Send HTTP requests from the CLI.
    yt-dlp # Download media from supported sites.
  ]) ++ builtins.attrValues cargoPackages ++ [
    (pkgs.callPackage ./earshot.nix { })
    (pkgs.callPackage ./linear-cli.nix { })
    mbx
    (pkgs.callPackage ./openvector.nix { })
  ] ++ lib.optionals pkgs.stdenv.hostPlatform.isLinux [
    pkgs.clang
    pkgs.mold
  ];

}
