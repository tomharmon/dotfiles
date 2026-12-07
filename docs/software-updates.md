# Software Refresh: December 7, 2026

Every pin in this repository was checked against upstream again. Only Home
Manager, one vendored skill source and one Neovim plugin had moved since the
[December 6 refresh](#december-6-refresh). The macOS generation was built and
deployed, and Homebrew apps and formulae were upgraded.

## Nix Inputs

`devenv update` moved one input:

| Input | Previous | Refreshed |
| --- | --- | --- |
| Home Manager | `f06f91ad43ac` | `b477e688fdb2` |

Both Nixpkgs inputs stay at `0239e8531fa85b5e6c75eb4bac462c20a9aae230`, still
the head of `nixpkgs-unstable`, and devenv's modules stay at `6987ab285f04`.
`nix store diff-closures` shows no package version changes in the deployed Mac
generation.

## Explicit Pins

All of these match upstream's newest release or ref and were left unchanged:

| Software | Pin | Source checked |
| --- | --- | --- |
| Claude Code | 2.1.337 | Vendor `latest` channel |
| mbx | 2.0.1 | GitHub release |
| Linear CLI | 4.0.0 | GitHub release |
| AgentSync | 1.53.2 | GitHub release |
| OpenVector | 0.1.8 | npm `latest` |
| earshot | 1.0.0 | GitHub release |
| Chrome DevTools MCP (Claude plugin) | 1.15.0 (`73a2583`) | GitHub release |
| Fisher | 4.4.8 | GitHub release |
| cocomo, paperclip, deslop-please, everystate, OmniDiff, zeitgrep | 0.11.5, 0.9.7, 0.2.0, 0.4.6, 0.6.0, 0.8.0 | crates.io |
| libninja, rusty-script | `6e94701`, `64ced31` | Default branch heads |
| Herdr Window Title Sync | `b07f114` | `main` |

The Neovim updater ran in a scratch XDG home and moved one of the 42 entries in
`config/nvim/lazy-lock.json`: SchemaStore.nvim `49f52ca` → `29a31ff`.

## Vendored Agent Skills

`python3 agent-skills/scripts/vendor.py` moved mattpocock/skills from
`3e16bfae7f88` to `3744ea927a04`; mattzcarey/everystate stays at
`3217e0c9e1c1`. The only change is a wording edit in
`setup-matt-pocock-skills`.

## Homebrew

The `Brewfile` adds [Spaceman](https://github.com/anomalyco/spaceman) from
`anomalyco/tap`. Homebrew now refuses to load casks from untrusted third-party
taps, so run `brew trust anomalyco/tap` before `brew bundle` (Hex and Spaceman
both come from it).

Homebrew renamed the `cursor` cask to `grok-build-app`, and the app to
Grok Build. The `Brewfile` uses the new name; under the old one, `brew bundle`
reported it as installed and never upgraded it (3.27.22 → 3.33.23).

`brew upgrade --greedy` also upgraded every outdated formula and cask installed
outside the `Brewfile`, including the shadowed `claude-code` (2.1.332) and
`codex` (0.174.0) casks. Formulae from the untrusted `fluxcd/tap`,
`kunobi-ninja/kunobi` and `schpet/tap` taps were trusted individually with
`brew trust --formula` and upgraded: flux 2.10.1, kache 2.5.1 (unused since
`mbx` replaced it) and Linear CLI 4.0.0 (shadowed by the Nix copy).

`tailscale-app` runs a package installer through `sudo`, so it fails without a
terminal. It replaced the standalone Tailscale 1.104.4 with 1.106.4. After this
refresh, `brew bundle check` reports every `Brewfile` dependency satisfied and
`brew outdated --greedy` is empty.

## Native Software

`Brewfile` and the Linux package manifests have no version pins, and their
native update commands always select current packages. Desktop apps, host
services, app-managed extensions, Rust toolchains, project dependencies and
Mason-installed language tools are not upgraded by a source refresh. See
[Linux desktop updates](linux-desktop.md) and the main README.

## Validation

On this aarch64-darwin machine:

- The macOS Home Manager generation built and was deployed.
- These isolated checks passed: Fish, SSH, Omarchy, Herdr, plugins, Codex,
  Claude, mbx, Linear CLI, earshot and OpenVector.
- The Neovim state test, the skills drift checker tests and the marketplace
  tests passed.
- After deployment, `dotfiles-nvim-plugins reconcile` and `check` and
  `dotfiles-herdr-plugins check` passed.

`ownership` and `docker` cannot run on macOS. The generic Linux and Omarchy
generations were not built, and nothing was deployed to a Linux machine.

## December 6 Refresh

The previous refresh updated Home Manager and devenv's modules, refreshed the
vendored agent skills, and was the first macOS deployment since before
December 5. It moved Claude Code to 2.1.337, Codex to 0.172.0, Linear CLI to
4.0.0 (a breaking release that removes `issue list` and moves `issue pr` to
`issue gh pr`) and replaced Kache with `mbx` 2.0.1. See the git history of this
file for its full version table.

## December 5 Refresh

The previous refresh updated all Nix inputs to the Nixpkgs revision above. It
bumped Claude Code to 2.1.337, Linear CLI to 4.0.0, AgentSync to 1.53.2,
OpenVector to 0.1.8, OmniDiff to 0.6.0, deslop-please to 0.2.0, everystate to
0.4.6, and eight Neovim plugin pins. It also fixed `tests/herdr-plugins.nix` to
select the plugin by id. Kache was later replaced by `mbx` 2.0.1. See the git
history of this file for the full record.
