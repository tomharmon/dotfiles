# Software Refresh: December 13, 2026

Every pin in this repository was checked against upstream. Seven explicit pins,
every Nix input, both vendored agent skill sources and 14 Neovim plugins had
moved. The Omarchy generation was built, tested and deployed on this
x86_64-linux machine.

## Nix Inputs

`devenv update` moved every input:

| Input | Previous | Refreshed |
| --- | --- | --- |
| Nixpkgs (both inputs) | `0239e8531fa8` | `5845f98838c9` |
| Home Manager | `b477e688fdb2` | `e07373d29120` |
| devenv modules | `6987ab285f04` | `228d42243057` |

Notable Nixpkgs moves in the deployed Omarchy generation: Codex 0.172.0 →
0.175.0, Antigravity CLI (`agy`) 1.5.21 → 1.5.29, Neovim 0.12.6 → 0.12.7, Docker
29.9.3 → 29.10.1 (rootless `docker.service` restarted during activation),
rootlesskit 2.3.6 → 3.4.0, Bun 1.4.4 → 1.4.5, k9s 0.51.0 → 0.60.0 and flyctl
0.5.5 → 0.5.28. `nix store diff-closures` lists the rest.

## Explicit Pins

| Software | Previous | Refreshed | Source checked |
| --- | --- | --- | --- |
| Claude Code | 2.1.337 | 2.1.346 | Vendor `latest` channel |
| Linear CLI | 4.0.0 | 4.1.0 | GitHub release |
| AgentSync | 1.53.2 | 1.54.0 | GitHub release |
| OpenVector | 0.1.8 | 0.2.0 | npm `latest` |
| everystate | 0.4.6 | 0.4.11 | crates.io |
| OmniDiff | 0.6.0 | 0.7.0 | crates.io |
| Chrome DevTools MCP (Claude plugin) | 1.15.0 (`73a2583`) | 1.16.0 (`8c6159e`) | GitHub release |

The Claude Code checksums are of the compressed `claude.zst` downloads, not the
manifest's checksums of the uncompressed binary.

These already matched upstream and were left unchanged: mbx 2.0.1, earshot
1.0.0, Fisher 4.4.8, cocomo 0.11.5, paperclip 0.9.7, deslop-please 0.2.0,
zeitgrep 0.8.0, libninja `6e94701`, rusty-script `64ced31` and Herdr Window
Title Sync `b07f114`.

## Neovim Plugins

`dotfiles-nvim-plugins upgrade` moved 14 of the 42 entries in
`config/nvim/lazy-lock.json`, including LazyVim, nvim-lspconfig, nvim-treesitter,
snacks.nvim, tokyonight.nvim and SchemaStore.nvim. After deployment,
`dotfiles-nvim-plugins reconcile` restored the pins and `check` passed.

## Vendored Agent Skills

`python3 agent-skills/scripts/vendor.py` moved mattpocock/skills from
`3744ea927a04` to `dc4eb4d7e5e8` and mattzcarey/everystate from `3217e0c9e1c1`
to `1ec8c4dfbbce`: wording edits in `grilling`, `setup-matt-pocock-skills`,
`tdd` and `formal-verification`.

## Native Software

Not touched: `Brewfile` apps (macOS only), packages from
`packages/arch-desktop*.txt` and `packages/omarchy-shell.txt` (update them through
pacman/AUR, see [Linux desktop updates](linux-desktop.md)),
Rust toolchains, project dependencies and Mason-installed language tools.

## Validation

On this x86_64-linux Omarchy machine:

- `devenv build machines.omarchy.build.home-manager` succeeded and
  `devenv machines deploy omarchy` activated it.
- `tests/default.nix` passed for fish, omarchy, ownership, docker, herdr,
  plugins, codex, claude, antigravity, mbx, earshot, linear and openvector.
- After deployment, `dotfiles-nvim-plugins check` and
  `dotfiles-herdr-plugins check` passed and the installed binaries report the
  versions above.

The `mac` and generic `linux` generations were not built.

## December 7 Refresh

Moved Home Manager, one vendored skill source and SchemaStore.nvim, and added
Spaceman to the `Brewfile`. Homebrew renamed the `cursor` cask to
`grok-build-app`, and the `Brewfile` uses the new name. Run
`brew trust anomalyco/tap` before `brew bundle` (Hex and Spaceman both come
from it). See the git history of this file for the full record.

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
