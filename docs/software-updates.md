# Software Refresh: December 6, 2026

Every pin in this repository was checked against upstream. Most were already
current after the [December 5 refresh](#december-5-refresh) and the switch from
Kache to `mbx`. This refresh updates two Nix inputs and the vendored agent
skills. The macOS generation was then built and deployed. That was the first
macOS deployment since before December 5, so the version table below covers
everything that changed on the Mac.

## Nix Inputs

`devenv update` moved two inputs:

| Input | Previous | Refreshed |
| --- | --- | --- |
| Home Manager | `40c962e04f1b` | `f06f91ad43ac` |
| devenv modules | `a025877b8bdb` | `6987ab285f04` |

Both Nixpkgs inputs stay at `0239e8531fa85b5e6c75eb4bac462c20a9aae230`.
That is still the head of `nixpkgs-unstable`, so no package versions changed.

## Explicit Pins

All of these match upstream's newest release or ref and were left unchanged:

| Software | Pin | Source checked |
| --- | --- | --- |
| Claude Code | 2.1.337 | Vendor `latest` channel; Nixpkgs ships 2.1.332 (`stable`) |
| mbx | 2.0.1 | GitHub release (published December 6) |
| Linear CLI | 4.0.0 | GitHub release |
| AgentSync | 1.53.2 | GitHub release |
| OpenVector | 0.1.8 | npm `latest` |
| earshot | 1.0.0 | GitHub release |
| Chrome DevTools MCP (Claude plugin) | 1.15.0 (`73a2583`) | GitHub release |
| Fisher | 4.4.8 | GitHub release |
| cocomo, paperclip, deslop-please, everystate, OmniDiff, zeitgrep | 0.11.5, 0.9.7, 0.2.0, 0.4.6, 0.6.0, 0.8.0 | crates.io |
| libninja, rusty-script | `6e94701`, `64ced31` | Default branch heads |
| Herdr Window Title Sync | `b07f114` | `main` |

The Neovim updater ran in a scratch XDG home and left all 42 entries in
`config/nvim/lazy-lock.json` unchanged. lazy.nvim and LazyVim follow their
`stable` tags, and the other plugins were already at their tracked branch or
release.

## Vendored Agent Skills

`python3 agent-skills/scripts/vendor.py` refreshed both sources. No skills were
added or removed, and 17 files changed.

| Source | Previous | Refreshed |
| --- | --- | --- |
| mattpocock/skills | `5863806dd4e1` | `3e16bfae7f88` |
| mattzcarey/everystate | `875466de8909` | `3217e0c9e1c1` |

The changes are mostly wording. They also include:

- `code-review` now diffs with `git diff --merge-base` and includes untracked files.
- `domain-modeling` ADRs are replaced rather than marked superseded.
- `handoff` now dates its documents.
- The GitHub wayfinder frontier query uses the sub-issues API.
- `wizard/template.sh` tolerates a missing `tput`.
- `formal-verification` documents action-property conformance checks.

`setup-matt-pocock-skills` now tells GitLab users to use the `pr` skill. That
skill is still excluded in `vendor/sources.toml`.

## Deployed Versions (macOS)

These come from `nix store diff-closures` between the previously active
generation and the deployed one:

| Software | Previous | Deployed |
| --- | --- | --- |
| Claude Code | 2.1.329 | 2.1.337 |
| Codex | 0.170.0 | 0.172.0 |
| Cursor CLI | 0-unstable-2026-11-19 | 0-unstable-2026-11-22 |
| Antigravity CLI (`agy`) | 1.5.12 | 1.5.21 |
| Kache → mbx | 2.2.0 | removed → 2.0.1 |
| Linear CLI | 3.1.0 | 4.0.0 |
| AgentSync | 1.53.1 | 1.53.2 |
| OpenVector | 0.1.5 | 0.1.8 |
| OmniDiff | 0.5.0 | 0.6.0 |
| deslop-please | 0.1.3 | 0.2.0 |
| everystate | 0.4.1 | 0.4.6 |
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
| docker-compose | 5.7.1 | 5.8.0 |
| cachix | 1.12.1 | 1.15.0 |
| ImageMagick | 7.1.2-35 | 7.1.2-36 |
| yt-dlp | 2026.10.26 | 2026.11.23 |

Library updates, such as LLVM 23.1.5 and zlib 1.4, came with the same Nixpkgs
revision.

**Linear CLI 4.0 is a breaking release.** It removes `issue list` (use
`linear issue mine` or `linear issue query`). `issue start` now only changes the
issue's status; `linear issue git start` or `linear issue jj start` keeps the
old branch behavior. `issue pr` moved to `issue gh pr`. Nothing in this
repository calls those commands, but personal scripts and aliases might.

After deployment, `dotfiles-nvim-plugins reconcile` and `check` passed.
`dotfiles-herdr-plugins check` reported drift, `reconcile` reinstalled the pinned
revision, and a second check passed. No Kache daemon or launch agent was
running, and `mbx doctor` reported no failures.

**Shadowed binaries.** In a fresh login shell, `claude`, `codex` and `cargo`
resolve to the Nix profile and the `mbx` shim. Older copies remain outside Home
Manager: the Homebrew `claude-code` and `codex` casks and a native
`~/.local/bin/claude` (2.1.310). They win in any shell whose `PATH` puts
`/opt/homebrew/bin` or `~/.local/bin` first. Deployment does not remove them.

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

`ownership` and `docker` cannot run on macOS. They evaluate Linux-only Home
Manager modules and assert a Linux host, and they fail the same way on the
unchanged tree. The generic Linux and Omarchy generations were evaluated but
not built, and nothing was deployed to a Linux machine.

## December 5 Refresh

The previous refresh updated all Nix inputs to the Nixpkgs revision above. It
bumped Claude Code to 2.1.337, Linear CLI to 4.0.0, AgentSync to 1.53.2,
OpenVector to 0.1.8, OmniDiff to 0.6.0, deslop-please to 0.2.0, everystate to
0.4.6, and eight Neovim plugin pins. It also fixed `tests/herdr-plugins.nix` to
select the plugin by id. Kache was later replaced by `mbx` 2.0.1. See the git
history of this file for the full record.
