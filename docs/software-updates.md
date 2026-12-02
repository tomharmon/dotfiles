# Software Refresh: November 20, 2026

All Nix inputs in `devenv.lock` were refreshed using `devenv update`. Shared
CLI versions were evaluated for both x86_64-linux (Omarchy) and aarch64-darwin;
the following version changes apply to both. Packages without a version change
still use the refreshed package set, including its dependency and packaging
updates. Updating these source files alone does not activate Home Manager.

| Software | Previous | Refreshed |
| --- | --- | --- |
| Claude Code | 2.1.325 | 2.1.329 |
| Codex | 0.169.0 | 0.170.0 |
| Cursor CLI | 0-unstable-2026-11-05 | 0-unstable-2026-11-19 |
| Kache | 2.1.1 | 2.2.0 |
| cargo-update | 22.1.1 | 22.1.5 |
| Cloudflare CLI (`cf`) | 1.0.0-beta.28 | 1.0.0-beta.32 |
| Helm | 4.3.1 | 4.3.2 |
| UV | 0.13.7 | 0.13.9 |
| GitHub CLI | 2.104.0 | 2.105.0 |
| Delta | 0.20.1 | 0.21.2 |

The latest `nixpkgs-unstable` revision is
`b758f1622588b4d5ce019971748a68be80e5943c`; both Nixpkgs inputs use it.
Home Manager is `2b13c9cb3aa20653e6f8ee0b7f8331a53ea9b0a9`, and devenv
modules are `8efcb88c3fc5d110b0f1c499e01156cab23011d1`.

Claude's explicit override uses the vendor's compressed release manifest for
both supported platforms. Kache retains the companion engine, completions,
compiler shims, and runtime checks. Its source and Cargo hashes match the
updated Nixpkgs package.

Most software intentionally follows Nixpkgs rather than adding a separate
upstream-release override for every tool. For example, upstream Codex released
0.171.0 on November 20, but the refreshed channel packages 0.170.0. It retains
Nixpkgs' daemon, sandbox, voice-runtime, and package-layout integration.

## Plugin Pins

The native Neovim updater refreshed all 42 plugin entries in a scratch home,
without changing installed plugins. Eleven pins changed: SchemaStore.nvim,
fzf-lua, gitsigns.nvim, mason-lspconfig.nvim, mini.ai, mini.icons, mini.pairs,
nvim-lint, nvim-lspconfig, nvim-treesitter, and rustaceanvim. The scratch
configuration passed the plugin pin verification/startup check.

The Herdr updater refreshed both configured source refs. `persiyanov.reviewr`
advanced to `bb71050caa5d3a0b1a414527783eb7a772447f9f`;
`rjyo.window-title-sync` was already current. No live Herdr plugins were changed.

## Already Current

The explicit pins were checked against upstream releases/refs and retained:
AgentSync 1.53.1, Fisher 4.4.8, cocomo 0.11.5, paperclip 0.9.7, OmniDiff 0.5.0,
zeitgrep 0.8.0, libninja 0.2.0 (master source), and rusty-script 0.1.0 (main
source). No global skills were installed or updated.

## Native Software

`Brewfile` and the Linux package manifests list applications without version
pins. They already select current packages when their native update commands
run. Desktop apps, host services, app-managed extensions, Rust toolchains,
project dependencies, and Mason-installed language tools are not silently
upgraded by this source refresh. See [Linux desktop updates](linux-desktop.md)
and the main README for platform-specific installation/update commands.

## Validation

All nine isolated checks passed: Fish, Omarchy, ownership, Docker, Herdr,
plugins, Codex, Claude, and Kache. The Linux desktop ownership assertions also
passed. Both Omarchy and generic Linux Home Manager generations built
successfully; the complete macOS generation evaluated successfully (not built
on this Linux machine). These checks were run before deployment.
