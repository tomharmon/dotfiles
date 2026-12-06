# Software Refresh: December 5, 2026

All Nix inputs in `devenv.lock` were refreshed using `devenv update`. Versions
below come from building the Omarchy (x86_64-linux) Home Manager generation
before and after the refresh. The shared CLI set is the same on aarch64-darwin,
but that generation was only evaluated, not built. Packages without a version
change still use the refreshed package set, including its dependency and
packaging updates. Updating these source files alone does not activate Home
Manager.

## Explicit Pins

These have their own version pins in this repository and were checked against
upstream releases.

| Software | Previous | Refreshed | Note |
| --- | --- | --- | --- |
| Claude Code | 2.1.329 | 2.1.337 | Vendor `latest` channel; Nixpkgs ships 2.1.332 (`stable`) |
| Kache | 2.2.0 | 2.5.0 | Nixpkgs ships 2.4.0 |
| Linear CLI | 3.1.0 | 4.0.0 | Major release, see below |
| AgentSync | 1.53.1 | 1.53.2 | |
| OpenVector | 0.1.5 | 0.1.8 | |
| OmniDiff | 0.5.0 | 0.6.0 | |
| Chrome DevTools MCP (Claude plugin) | 1.11.0 | 1.15.0 | Pinned to release commit `73a2583` in `plugins/claude/.claude-plugin/marketplace.json`; no breaking changes in the release notes. |
| deslop-please | 0.1.3 | 0.2.0 | |
| everystate | 0.4.1 | 0.4.6 | |

Claude's explicit override uses the vendor's compressed release manifest for
both supported platforms; it is only used while Nixpkgs is older than the pin.
Kache retains the companion engine, completions, compiler shims, and runtime
checks, with its source and Cargo hashes recomputed for 2.5.0. Hashes for
platform-specific binaries (AgentSync, Linear CLI, Claude) were prefetched
from upstream for both platforms.

**Linear CLI 4.0 is a breaking release.** `issue list` is removed (use
`linear issue mine` or `linear issue query`), `issue start` now only changes
issue status (use `linear issue git start` or `linear issue jj start` for the
old branch behavior), and `issue pr` moved to `issue gh pr`. Nothing in this
repository calls those commands, but personal scripts and aliases might.

## Follows Nixpkgs

| Software | Previous | Refreshed |
| --- | --- | --- |
| Codex | 0.170.0 | 0.172.0 |
| Cursor CLI | 0-unstable-2026-11-19 | 0-unstable-2026-11-22 |
| Antigravity CLI (`agy`) | 1.5.12 | 1.5.21 |
| Node.js | 26.13.1 | 26.14.0 |
| GitHub CLI | 2.105.0 | 2.106.0 |
| Git | 2.56.0 | 2.56.1 |
| OpenSSH | 10.6p1 | 10.6p2 |
| ripgrep | 15.2.0 | 16.0.0 |
| bat | 0.26.1 | 0.27.0 |
| Delta | 0.21.2 | 0.23.0 |
| dua | 2.46.0 | 3.0.3 |
| du-dust | 1.2.7 | 1.2.8 |
| UV | 0.13.9 | 0.13.10 |
| OpenTofu | 1.13.9 | 1.13.11 |
| worktrunk | 0.81.0 | 0.83.0 |
| worker-build | 0.8.7 | 0.9.0 |
| sqlx-cli | 0.9.0 | 0.9.1 |
| cargo-expand | 1.0.127 | 1.0.128 |
| ImageMagick | 7.1.2-35 | 7.1.2-36 |
| yt-dlp | 2026.10.26 | 2026.11.23 |

Most software intentionally follows Nixpkgs rather than adding a separate
upstream-release override for every tool. For example, upstream Codex released
0.174.0 on December 4, but the refreshed channel packages 0.172.0. It retains
Nixpkgs' daemon, sandbox, voice-runtime, and package-layout integration.

The latest `nixpkgs-unstable` revision is
`0239e8531fa85b5e6c75eb4bac462c20a9aae230`; both Nixpkgs inputs use it.
Home Manager is `40c962e04f1b4b9cc9d3c2cbffd353671569e064`, and devenv
modules are `a025877b8bdbb50e5c372a91414f8351ad35e442`.

## Plugin Pins

The native Neovim updater refreshed all 42 plugin entries in a scratch home,
without changing installed plugins. Eight pins changed: SchemaStore.nvim,
conform.nvim, fzf-lua, gitsigns.nvim, nvim-lspconfig, nvim-treesitter,
rustaceanvim, and tokyonight.nvim. The scratch configuration passed the plugin
pin verification, and the static state test passed.

The Herdr updater resolved the one configured source ref
(`rjyo.window-title-sync`); it was already current. No live Herdr plugins were
changed.

## Already Current

The explicit pins were checked against upstream releases/refs and retained:
Fisher 4.4.8 (newer commits on `main` are unreleased), cocomo 0.11.5,
paperclip 0.9.7, zeitgrep 0.8.0, earshot 1.0.0, libninja 0.2.0 (master source),
and rusty-script 0.1.0 (main source). No global skills were installed or
updated.

## Deliberately Not Bumped

- **Vendored agent skills** (`agent-skills/vendor/`) were not refreshed.
  `python3 agent-skills/scripts/vendor.py` replaces them wholesale, so run it
  when you want to review that diff.

## Native Software

`Brewfile` and the Linux package manifests list applications without version
pins. They already select current packages when their native update commands
run. Desktop apps, host services, app-managed extensions, Rust toolchains,
project dependencies, and Mason-installed language tools are not silently
upgraded by this source refresh. See [Linux desktop updates](linux-desktop.md)
and the main README for platform-specific installation/update commands.

## Test Fix

`tests/herdr-plugins.nix` was already failing before this refresh. After the
second Herdr plugin was removed, its "refuse to replace a local plugin" step
edited `.result.plugins[0]`, which had become the `local.extra` fixture instead
of the Herdr plugin. It now selects the plugin by id.

## Validation

All thirteen isolated checks passed: Fish, SSH, Omarchy, ownership, Docker,
Herdr, plugins, Codex, Claude, Kache, Linear CLI, earshot, and OpenVector. The
Linux desktop ownership assertions and the Neovim state test also passed. Both
Omarchy and generic Linux Home Manager generations built successfully; the
macOS generation evaluated successfully (not built on this Linux machine).
These checks were run before deployment; nothing has been activated.
