# Dotfiles

Devenv Machines manages three user environments: `mac` (Apple silicon macOS),
`linux` (generic x86_64 Linux with rootless Docker), and `omarchy` (x86_64
Omarchy with rootless Docker). Home Manager installs the shared CLI tools and links the
Fish, Neovim, Starship, Broot, Worktrunk, Ghostty, Zellij, and Git configuration.
Native Home Manager modules own program installation and shell integration where
useful; custom Lua, Fish, TOML, and KDL sources remain readable in `config/`.
Desktop apps use Homebrew on macOS and native distro/vendor packages on Linux.
The old `mac-dotfiles/` and `linux-dotfiles/` installers are gone.
See [ownership and Omarchy migration](docs/ownership.md) before changing an
existing machine. Nix describes the personal environment, not the host OS.

## New Mac

1. Complete macOS setup, then install the Xcode Command Line Tools, Nix,
   [devenv 2.4+](https://devenv.sh/getting-started/), and
   [Homebrew](https://brew.sh/).
2. Clone this repository. Check that `thomasharmon` matches your macOS account
   in `home/mac.nix`.
3. Back up existing files Home Manager will own, especially
   `~/.config/fish/config.fish`, `~/.config/nvim`, `~/.gitconfig`,
   `~/.config/worktrunk/config.toml`, `~/.config/zellij`,
   `~/.config/bat/config`, `~/.config/gh/config.yml`,
   `~/.config/zed/settings.json`, `~/.ssh/config`,
   `~/.config/fish/functions/fisher.fish`, `~/.cargo/config.toml`, and
   `~/Library/Application Support/com.mitchellh.ghostty/config`.
4. Inspect and build before activation, then deploy the local Home Manager role:

   ```sh
   devenv machines info
   devenv build machines.mac.build.home-manager
   devenv machines deploy mac
   ```
5. Install the Mac apps and native CLIs from Homebrew's manifest, with normal
   interactive macOS approval when required:

   ```sh
   brew bundle --file ./Brewfile
   ```

The `Brewfile` lists Obsidian, Spotify, Element Desktop (Matrix), ChatGPT,
Claude Desktop, Ghostty, 1Password, Grok Build (formerly Cursor), Visual Studio Code, Tailscale,
Docker Desktop, Firefox, Google Chrome, Zed, Figma, Signal, Herdr,
[Hex](https://github.com/anomalyco/hex) for local voice dictation, and
[Spaceman](https://github.com/anomalyco/spaceman). The
Herdr terminal CLI is installed through Nix on both platforms.
The checked-in inventory pins the Herdr plugin
[`rjyo/herdr-window-title-sync`](https://github.com/rjyo/herdr-window-title-sync)
in `plugins/herdr.lock.json`. After deployment, run
`dotfiles-herdr-plugins reconcile` to install or restore that pin, and
`dotfiles-herdr-plugins check` to detect drift. Upgrades are explicit:
`dotfiles-herdr-plugins upgrade /path/to/dotfiles` updates the checkout's lock;
review and deploy it, then reconcile. Local plugin configuration is preserved.
Window Title Sync uses the managed Bun
runtime and may show local agent prompt text in terminal window/tab titles.
These casks use vendor distributions rather than the Mac App Store.
The 1Password CLI is installed through Nix on macOS, not Homebrew. Linux uses
the native CLI package for desktop integration. Codex, Claude Code, and Cursor
Agent CLIs, plus Antigravity CLI (`agy`), use Nix on both platforms. Hack Nerd
Font is installed through Homebrew on macOS.
Launch Docker Desktop once to finish its setup.
`brew bundle` also upgrades outdated apps; `greedy: true` includes casks that
normally self-update. It does not remove undeclared Homebrew packages. Sign in
to the apps and approve any macOS permissions they require. No SSH, Remote
Login, or passwordless sudo is needed for the devenv machine.

## New Linux

Install Nix and devenv 2.4+, clone the repository, and check the username and
home directory in `home/linux.nix`. The Linux machine is a local, user-only
Home Manager role for an x86_64 graphical Linux host, not a NixOS installation.
Home Manager takes devenv from the separate `nixpkgs-cli` input in `devenv.yaml`
and requires version 2.4+, so activation retains support for `devenv machines`
even when the CLI in devenv's main nixpkgs input is older.
Install the [native desktop apps](docs/linux-desktop.md) and complete the
[Linux host prerequisites](docs/linux-host.md) for Ubuntu or Arch/Omarchy.
Then back up existing managed files, build, and deploy:

```sh
devenv build machines.linux.build.home-manager
devenv machines deploy linux
```

On **Omarchy**, use `machines.omarchy.build.home-manager` and
`devenv machines deploy omarchy` instead. Both Linux profiles use the same
Home Manager-managed rootless Docker setup; `omarchy` adds the host adapters
without changing Docker's engine, user service, socket, or data location.
Switching an existing installation requires the [migration checklist](docs/ownership.md).

The native desktop inventory retains Obsidian, Spotify, Element Desktop,
Ghostty, 1Password, Cursor, Visual Studio Code, Firefox, Google Chrome, Zed,
Signal, Hex, ChatGPT, and Claude Desktop where supported. Arch's official and AUR
package manifests live in `packages/`; vendor-only installations and the
Ubuntu inventory are documented in the desktop guide. Claude Desktop currently
supports Debian/Ubuntu, not Arch; the guide records that limitation explicitly
rather than adding an unsupported wrapper. Figma uses its official web app.

Nix installs the Codex, Claude Code, Cursor Agent, and Antigravity (`agy`) CLIs.
Antigravity uses the standard `antigravity-cli` package from the locked Nixpkgs;
Home Manager merges its global command permissions into `~/.gemini/antigravity-cli/settings.json`
while leaving sign-in and other local settings unmanaged. The 1Password CLI
is host-managed on Linux: its package installs the required `onepassword-cli`
group and setgid binary for desktop integration. A plain user-profile Nix copy
does not provide that privileged setup and must not shadow the native CLI.
On both `linux` and `omarchy`, Home Manager installs the full Docker
package, including Compose and Buildx, and manages a rootless `docker.service`
in the user systemd manager. Fish defaults to its user-owned socket without
overriding an explicitly exported `DOCKER_HOST` or `DOCKER_CONTEXT`.
Docker data lives under `~/.local/share/docker`; no rootful daemon or
Docker-group access is configured. A pre-existing host-managed rootful Docker
engine is left untouched and is not selected by default. Switching between
the Linux profiles does not require migrating containers or volumes.
Docker Desktop remains macOS-only.
Tailscale's normal VPN daemon and CLI are installed together through the host's
package manager, not duplicated in Home Manager. Login remains interactive.
Follow [Tailscale setup](docs/tailscale.md) to connect the Linux desktop and
MacBook, check connectivity, and optionally enable SSH.
The retained proprietary CLI packages use `allow_unfree` in `devenv.yaml`.

Graphics drivers, Hyprland, desktop portals, fonts, and login/session setup stay
host-owned. Native GUI apps use the host graphics stack; this role deliberately
disables Home Manager's Nix GPU-library setup. NixGL is not required for this
desktop app inventory. Zed settings remain Home Manager-owned. On Omarchy,
Ghostty's root config is native and writable; Home Manager owns only an included
personal fragment, leaving fonts and live theme colors to Omarchy. Explicit
config resets can remove includes and must be followed by a redeployment.

Complete the [Linux host setup](docs/linux-host.md) for Ubuntu or
Arch/Omarchy: UID-map helpers, subordinate IDs, optional boot-time lingering,
Ubuntu's targeted RootlessKit AppArmor profile, and the Tailscale system service.
The rootless prerequisites apply to both `linux` and `omarchy`.
Check the desktop ownership boundary and native manifests without fetching
dependencies or activating anything:

```sh
nix eval --file tests/linux-desktop.nix
```

On Linux, `tests/docker-home.nix` provides an isolated Home Manager test for
the rootless unit, daemon settings, and Fish socket selection. It does not
activate the service or modify host prerequisites.

Figma has no official Linux desktop app. The Linux application menu includes
a Figma launcher for the official web app in a dedicated, native Chrome window;
no third-party Figma desktop wrapper is installed.

All profiles import `home/common.nix`, so Worktrunk and its settings, GitHub
CLI, Node.js 26, Fish integration, and the reconciled Neovim configuration
apply to Linux too. Ghostty uses the same checked-in settings at Linux's XDG
config path. Credentials and agent sessions remain machine-local on both.

## Shared development tools

Home Manager installs GitHub CLI (`gh`), Worktrunk (`wt`), and Node.js 26 as a
global fallback alongside pnpm. Worktrunk uses the checked-in worktree path and
`copy-ignored` hook; existing hook approvals remain machine-local.

The official Cloudflare CLI (`cf`, also available as `cloudflare`) is installed
on both platforms. Sign in with `cf auth login`; credentials stay machine-local.

The [Linear CLI](https://github.com/schpet/linear-cli) (`linear`) is pinned to
4.0.0 in `home/linear-cli.nix` using hash-checked upstream binaries on both
platforms. Run `linear auth login`, then `linear config` inside each project.
API keys and workspace settings stay machine-local.

The [OpenVector](https://github.com/Microck/openvector) CLI (`openvector`) is
pinned to 0.1.8 in `home/openvector.nix`, using the hash-checked native binary
from the npm package. The desktop app has no Homebrew cask; download its DMG
from GitHub releases if needed.

Pin Node in each project's own devenv when it needs a specific version, for example:

```nix
{ pkgs, ... }:
{
  languages.javascript = {
    enable = true;
    package = pkgs.nodejs_24;
  };
}
```

Home Manager installs Fisher 4.4.8 from a pinned, hash-checked source on both
platforms. Omarchy additionally supplies its official Fish vendor integration
through the host package manager, including fzf.fish; see the
[host setup](docs/linux-host.md#omarchy-fish). No other Fish plugins are installed,
and nvm.fish is deliberately excluded: devenv owns project Node selection. The old `fish_plugins` inventory
has been removed. Update Fisher's source pin in `plugins/fish.json`, not with
`fisher update fisher`, because Home Manager owns its function file. Plugins
you add with Fisher and their generated files remain machine-local.

Fish uses devenv's [native auto-activation](https://devenv.sh/auto-activation/)
for devenv projects. Review a project's configuration, then run `devenv allow` there to
trust it; use `devenv revoke` to withdraw trust. You can also enter explicitly
with `devenv shell`. Check `type -a node` after migration for older installations
shadowing the managed fallback.

Home Manager also installs direnv and its Fish hook for standalone `.envrc`
files. Review a file before running `direnv allow`; approval stays local to the
machine. The nix-direnv integration is disabled so devenv retains native
auto-activation. Do not also install direnv through the host package manager or
add a second hook in `fish/conf.d`.

### Mr. Boxington (`mbx`)

Home Manager pins `mbx` 2.0.1 in `home/mbx.nix` (with shell completions) and
installs a managed `cargo` shim at `~/.local/share/mbx/bin/cargo`, prepended to
Fish's `PATH` outside devenv shells. `~/.config/mbx/config.toml` enables
`incremental = true` with a `150GiB` total budget (`[gc].max_total_size`).
`~/.cargo/config.toml` leaves `build.rustc-wrapper` unset so `mbx` manages
caching directly, and configures `clang` + `mold` on `x86_64-unknown-linux-gnu`.
Rustup continues to own the Rust toolchain; do not run `mbx setup` over the
managed shim.

After migrating from Kache, stop any old daemon and verify `mbx`:

```sh
kache daemon stop 2>/dev/null || true
command -v cargo
mbx --version
mbx doctor
```

`tests/mbx.nix` checks the pinned `mbx` binary, shell completions, config,
Cargo linker settings, and (on Linux) `mold`/`clang`.

### Fish ownership

`home/fish.nix` enables Home Manager's `programs.fish` module. Home Manager
generates `~/.config/fish/config.fish`, installs `pkgs.fish` from the unstable
Nixpkgs input, and provides its session variables and package paths.
General initialization places the Home Manager profile's `bin` first, except
inside an inherited devenv environment where project tools retain precedence.
Aliases are declared in `programs.fish.shellAliases`; interactive hooks live in
`config/fish/interactive.fish`. `config/fish/theme.fish` preserves the live
syntax-highlighting and completion-pager colors, including bold, underline,
reverse, and background attributes. Home Manager includes it in interactive
initialization as global variables, after existing `conf.d` snippets run.
The live `fish_frozen_theme.fish` remains untouched until migration.
The pnpm data directory is declared through
`home.sessionVariables`. Old Bun, Deno, Cargo, and pnpm executable directories
are not added to PATH; Nix owns the managed CLI executables.
Rustup still owns project Rust toolchains.
Starship and Zoxide use their Home Manager modules for Fish integration; do not
also initialize them in the fragments. Starship's settings are parsed from
`config/starship.toml` and rendered by its module.

The managed `fish/conf.d/00-nix.fish` loads the multi-user Nix environment before
Home Manager's session setup. The existing Fish function sources and pinned
Fisher function remain managed individually. Fisher-installed plugins and Fish
universal variables remain local.

Changing this repository does not change a live shell until activation. On an
existing machine, build first, then back up and move colliding files immediately
before deployment; do not leave the live configuration absent between steps.
Ghostty explicitly launches the managed Fish on both platforms. Home Manager
does not change the operating system's login-shell registration.
On Omarchy, preserve the system login shell and session initialization. The Omarchy
role adds the official integration's guarded interactive Bash-to-Fish launch,
without replacing `.bashrc`; Ghostty and Foot can also launch Fish directly.
The `omarchy` machine imports `home/omarchy-fish.nix`, which bridges the host's
Omarchy environment into Fish and overrides the vendor `init.fish` so Starship and Zoxide are initialized only by
Home Manager. It also overrides mise's Fish auto-activation: devenv is the
project environment manager, while native mise wrappers remain available for
Omarchy tools not owned by Nix. Shared PATH setup runs after the host bootstrap;
an inherited devenv PATH is preserved. User aliases, colors, and functions
retain precedence. Generic Linux and macOS do not import these adapters.
On macOS, after successful deployment, register
the stable managed Fish path and make it your login shell, from Fish:

```fish
set managed_fish "$HOME/.nix-profile/bin/fish"
grep -Fxq "$managed_fish" /etc/shells; or echo "$managed_fish" | sudo tee -a /etc/shells
chsh -s "$managed_fish"
```

Keep Homebrew Fish until the login-shell switch succeeds. Update the unstable
input with `devenv update`, then build and deploy to obtain newer Fish releases
as they reach Nixpkgs; Fish is not frozen to a version in this repository.
Existing Fish universal variables and vendor-written `conf.d` files are not
deleted automatically. Move obsolete runtime startup snippets aside during
migration so they do not reintroduce competing executable paths.

`copen` prints a clickable VS Code Remote SSH link to the current directory,
using the current user and hostname. Use `copen <ssh-host>` to select an SSH
config alias instead. The receiving machine needs VS Code with Remote - SSH.
The link uses VS Code's [remote resource URL format](https://code.visualstudio.com/docs/configure/command-line#opening-vs-code-with-urls).

Check Fish syntax and the helpers without activating anything:

```sh
fish -n config/fish/*.fish config/fish/functions/*.fish
fish tests/obswiki.fish
fish --no-config tests/copen.fish
fish --no-config tests/fish-theme.fish
bash tests/omarchy-fish.bash
```

`tests/fish-home.nix` is an isolated Home Manager build test for the generated
Fish config, session-variable setup, Git/LFS/Delta, Broot, Neovim, and Zellij.
It checks that Zellij autostart stays disabled and LazyVim's init file is not
replaced. It can run
without building the full CLI inventory or changing any live config:

```sh
nix build --impure --no-link --expr '
  let
    homeManager = builtins.getFlake "github:nix-community/home-manager";
    pkgs = import (builtins.getFlake "nixpkgs").outPath { config.allowUnfree = true; };
  in import ./tests/fish-home.nix { inherit pkgs homeManager; }
'
```

Use `tests/omarchy-home.nix` in the same command for the Linux-only Omarchy
integration and idempotent Bash-hook installation checks.

### Native tool modules

`home/git.nix` owns Git identity, settings, LFS filters, and Delta integration.
Home Manager installs [OmniDiff](https://github.com/ivankovic/omnidiff) on both
platforms. Run `omnidiff BEFORE AFTER` for its interactive viewer or
`git difftool --tool=omnidiff` for Git changes. Delta remains the Git pager;
OmniDiff is registered as an optional difftool, not the default.
Global ignore patterns are read from `config/.gitignore` and rendered to
`~/.config/git/ignore`; Git's configuration lives at `~/.config/git/config`.
The old linked `~/.gitconfig` must be moved aside during migration, otherwise
its higher-precedence settings can override the generated XDG config. No
signing keys, credentials, or authentication settings are added by this module.

`home/tools.nix` manages Broot, Neovim, and Zellij. Broot's TOML is parsed into
native settings, rendered as `~/.config/broot/conf.hjson`, and its Fish
integration provides the `br` navigation function. Move any old Broot config
directory aside immediately before first activation so an old `conf.toml`
does not compete with the generated configuration.
Neovim is the default editor (`EDITOR` and `VISUAL`); `PAGER` is `less`, which is
installed too. Neovim's Lua sources, LazyVim plugins, and writable plugin state
retain their existing ownership; no second plugin manager is introduced.

Zellij's module installs the program and renders the existing KDL and layouts.
Fish, Bash, and Zsh autostart integrations are explicitly disabled. Sessions
start only when you run `zellij` or choose a layout yourself. Worktrunk and
Ghostty remain managed through their existing config sources.

Bat uses the exact Gruvbox theme captured from the live setup, including its
MIT license, in `config/bat/`. Home Manager rebuilds Bat's theme cache during
activation. Zed's Vim mode, font sizes, theme choice, and disabled telemetry
metrics are declared in `home/tools.nix`; its settings are repo-owned rather
than writable through Zed. Zed itself comes from the vendor Homebrew cask on
macOS and native Linux packages. Home Manager manages its settings only.
GitHub CLI keeps HTTPS Git transport and the `gh co` alias; authentication
in `hosts.yml` and the keychain remains machine-local.

`home/ssh.nix` installs OpenSSH and declares `github.com` plus the shared crypto
policy. Homelab host aliases live in the gitignored `private/ssh.nix` (see
`private/README.md`); if it is missing the build warns and continues without them. Private keys,
authorized keys, and known-host state are not managed or copied.

### Clipboard over SSH

From Ghostty on the Mac, `ssh ivory` retains normal Command+C (selected terminal
text) and Command+V (paste), including inside Zellij. Hold Shift while selecting
to bypass an application's mouse handling. Zellij also copies its own selections
to the connecting terminal using OSC 52; do not set a remote `copy_command` to
`wl-copy`, which would target Ivory's desktop instead of the Mac.

In Fish on Ivory, `printf 'hello' | pbcopy` or `pbcopy < file.txt` copies text to
the Mac clipboard. In an SSH Neovim session, ordinary yanks use OSC 52 too, while
`p` pastes the last editor copy without querying the terminal. To paste text
copied on the Mac into Neovim, use Command+V in Insert mode. Local Neovim
clipboard behavior is unchanged. This is text transfer, not image/file clipboard
synchronization or a remote `pbpaste` service.

Ghostty permits OSC 52 writes but still prompts for clipboard reads. No network
clipboard listener, SSH forwarding, or unconditional remote clipboard access is
enabled. Its SSH shell integration also handles remote terminal information.
Build and deploy the changed configuration on **both** machines, then reload
Ghostty's configuration and open a fresh SSH/editor session.

Check the helpers without accessing the real clipboard:

```sh
fish --no-config tests/clipboard.fish
nvim --headless -u NONE -i NONE -l tests/neovim-clipboard.lua
```

There is no global `KUBECONFIG` override. Kubernetes uses its normal default
configuration unless a project or explicit command selects another file:

```sh
kubectl --kubeconfig "$HOME/.kube/k3s-ci.yaml" config current-context
```

Start a fresh shell after deployment; an already-exported `KUBECONFIG` in the
parent environment is not unset by removing its declaration.

Python uses `uv` instead of pyenv. In a project, use `uv python pin 3.13` to
record its Python version and `uv sync` / `uv run` for its environment. For a
standalone virtual environment, use `uv venv --python 3.13`. No pyenv shell
initialization or global Python shim is installed. Existing Python environments
are not deleted.

Both platforms also install:

- Infrastructure: `kubectl`, Helm, Kustomize, `kubeconform`, `k9s`, Ansible, OpenTofu, `flyctl`, `pgcli`, and Stripe CLI.
- Documents and media: Typst, FFmpeg, ImageMagick, `yt-dlp`, and
  [Earshot](https://github.com/Leonxlnx/earshot) for sound effects. Try
  `earshot make "a soft success sound" -o success.wav`. Home Manager installs
  the CLI without listening models, agent skills, or MCP configuration.
- Mobile tooling: Watchman, Fastlane, and SwiftLint. CocoaPods is macOS-only;
  Apple's SDKs, Xcode, and iOS builds also require macOS. Fastlane tasks on Linux
  must not depend on those Apple tools.

Ghostty uses the same Shift+Enter and clipboard/SSH preferences everywhere.
macOS and generic Linux use Gruvbox Dark Hard and Hack Nerd Font Mono; Omarchy
retains its native theme and font choices. Linux installs Hack Nerd Font natively,
through Arch's `ttf-hack-nerd` package or the upstream font release on Ubuntu.

Zellij keeps current built-in defaults except for the intentional overrides in
`config/zellij/config.kdl`: Alt+i/Alt+o do not move tabs, and session-mode `w`
opens the session manager directly. Start the captured layouts with
`zellij --layout four-panes` or `zellij --layout sidebar`. The old `.dkl`
filenames were corrected to `.kdl`, and the sidebar split property was repaired.

Authentication is deliberately unmanaged: sign in to `gh`, `op`, and the agent
CLIs on each machine. Do not commit their credential stores, tokens, or sessions.
Existing manually installed binaries are not removed. Use
`type -a agy claude cursor-agent codex op` to check for older copies shadowing the
managed versions.

## Herdr Desktop

On Ivory, the `omarchy` profile sets `HERDR_ENV=1` in Fish shells started inside
Herdr panes so Codex can copy to the viewing Mac without Shift. Ordinary shells
are unchanged. After deploying the profile on Ivory, open a fresh Herdr pane
and start or resume Codex there.

The checked-in [main-paddock layout](config/herdr-app/main-paddock.json) uses
[Paddock](https://github.com/tomharmon/herdr-paddock) for Spaces,
Herdr's built-in Files mod, and
[Herdr Reviewer](https://github.com/tomharmon/herdr-reviewer) for Changes
and diff review. It leaves the shipped `main` layout unchanged.

On a fresh Herdr App installation, open Herdr once to initialize its stock
mods. With Git, Rust, Python 3, `herdr-app`, and `hc` available, run from the
dotfiles checkout. On an existing setup, keep your personal layout and mod
directories rather than copying over them.

```sh
app_home="${HERDR_APP_HOME:-$HOME/.config/herdr-app}"
mkdir -p "$HOME/code"

git clone https://github.com/tomharmon/herdr-paddock.git "$HOME/code/herdr-paddock"
git -C "$HOME/code/herdr-paddock" switch --detach e98f3361d94d9f36d1f6b36907f81570eaa25231
if [ ! -e "$app_home/mods/paddock" ] && [ ! -L "$app_home/mods/paddock" ]; then
  cp -R "$HOME/code/herdr-paddock/mods/paddock" "$app_home/mods/"
fi
herdr-app check "$app_home/mods/paddock"

cp -n config/herdr-app/main-paddock.json "$app_home/layouts/"
git clone https://github.com/tomharmon/herdr-reviewer.git "$HOME/code/herdr-reviewer"
git -C "$HOME/code/herdr-reviewer" switch --detach bdf044fdc4f33b15181aab0044f4d3660e3fe4b7
"$HOME/code/herdr-reviewer/scripts/install.sh" --no-layout
herdr-app do layout.switch '{"name":"main-paddock"}'
```

If either toolbar button is missing, run `herdr-app do app.welcome`, go to
**Choose your panels**, and enable **Files** and **Changes**. Herdr stores
that preference locally; do not copy or commit `shared.json`.

Keep the Reviewer checkout and rerun its `scripts/install.sh --no-layout` after updates. Optional Paddock sub-agent hooks
are not enabled. These desktop mods are separate from the Home Manager-managed
Herdr CLI plugins. The layout in dotfiles is a template, not a symlink into
Herdr's writable config.

Current macOS shortcuts:

- `Cmd+Shift+L` cycles through all layouts, including `main-paddock` and `main`.
  It is not a dedicated two-way Paddock toggle.
- `Cmd+B` shows or hides the entire sidebar; it does not switch Paddock off.

Select Paddock or the default layout directly from a terminal:

```sh
herdr-app do layout.switch '{"name":"main-paddock"}'
herdr-app do layout.switch '{"name":"main"}'
```

## Xcode bootstrap

For Apple development, install full Xcode from the App Store or Apple's
developer downloads; Command Line Tools alone do not include the iOS SDK.
Open Xcode, review and accept its license, and finish its initial setup. Then
select that installation and install its first-launch components:

```sh
sudo xcode-select --switch /Applications/Xcode.app/Contents/Developer
sudo xcodebuild -runFirstLaunch
xcodebuild -version
xcrun simctl list runtimes
```

Install the iOS simulator/runtime through Xcode's settings, or explicitly run
`xcodebuild -downloadPlatform iOS`. These downloads can be large. Apple signing
accounts, certificates, provisioning profiles, and App Store credentials stay
outside Git. See Apple's [command-line tool selection](https://developer.apple.com/documentation/xcode/configuring-command-line-tools-settings)
and [additional components](https://developer.apple.com/documentation/xcode/downloading-and-installing-additional-xcode-components)
documentation.

## Neovim configuration

The checked-in Neovim settings retain the migrated Mac setup. The plugin
snapshot was refreshed with Lazy's updater on December 5, 2026, and found
current on December 6, retaining the branch choices required by current LazyVim.
The scratch file `foo` is intentionally excluded. Editor extensions for VS Code
are not managed by this repository.

[`lazy-lock.json`](https://lazy.folke.io/usage/lockfile) records plugin commit
pins; `lazyvim.json` records LazyVim extras and configuration metadata. On first
startup, the config seeds writable copies of both into Neovim's `stdpath("state")`
directory (normally `~/.local/state/nvim`). This keeps plugin updates and
LazyVim settings writable while Home Manager owns the read-only config files.
When the checked-in pins change, the next startup backs up and refreshes the
writable lock. Otherwise local plugin updates survive restarts. Changed extras
are reconciled separately, preserving local news/migration metadata.

Use `dotfiles-nvim-plugins reconcile` to restore the deployed plugin versions,
or `dotfiles-nvim-plugins check` to detect drift. Run
`dotfiles-nvim-plugins upgrade /path/to/dotfiles` to update plugins and capture
the new pins and extras into the checkout for review. Use `capture` instead of
`upgrade` after intentional changes made inside Neovim. Capture preserves the
repository's metadata rather than copying private/local state wholesale.
This does not pin Mason-installed language servers or Tree-sitter parsers.

Run the isolated config checks without loading plugins or your live settings:

```sh
nvim --headless -u NONE -i NONE -l tests/neovim-state.lua
```

## Packages and updates

The shared CLI inventory lives in `home/common.nix`. It includes the retained
Cargo tools available from Nixpkgs; `xan` replaces the removed `xsv` package,
and `eza` replaces `exa`. Rust tools unavailable or too old in the pinned Nixpkgs,
including OmniDiff 0.6.0, are pinned in
`home/cargo-packages.nix`, using their upstream lockfiles. No Cargo
install script runs during activation. After deployment, run `rustup default
stable` if you need a Rust toolchain.

Devenv's inputs are pinned by `devenv.lock`. Both machines use upstream
`nixpkgs-unstable`, rather than Devenv's slower-moving rolling snapshot.
Run `devenv update`, build, and deploy to update Nixpkgs packages. Custom Rust
source pins need separate updates. Run `brew bundle --file ./Brewfile` again to
update Mac apps. Update Linux desktop apps through their native package sources,
as described in [Linux desktop setup](docs/linux-desktop.md).
Homebrew casks use current metadata when run,
so they are less reproducible than Nix packages. Devenv Machines are still
[experimental](https://devenv.sh/machines/).

The December 7, 2026 refresh updates Home Manager, one vendored skill source
and SchemaStore.nvim; every other pin was already at upstream's latest. The
deployed Mac generation includes Codex 0.172.0, Claude Code 2.1.337, `mbx` 2.0.1
and Linear CLI 4.0.0.
See [the refresh inventory](docs/software-updates.md) for version changes,
already-current pins, and software updated outside Home Manager.
`home/claude-code.nix` uses the upstream Claude Code release manifest ahead of
Nixpkgs, retaining Nixpkgs' wrappers and deferring to its package once it catches
up. Fisher 4.4.8 and the libninja and rusty-script source pins
were already current. Node.js is 26.14.0 (`nodejs_latest`). Other
Nix-managed tools use the versions available in the locked Nixpkgs revision,
which can lag upstream releases. Updating these files does not activate a
Home Manager generation, upgrade Homebrew apps, or update another machine.

Tool-generated Fish files remain unmanaged. Deployment does not remove old
Cargo/Homebrew installations, Python environments, or credentials.

## Codex Permissions

Home Manager manages the global Codex approval defaults and command rules,
while preserving machine-local models, project trust, and MCP settings.
Routine development prefixes are allowlisted; direct interpreter calls,
deletion/credential commands, and selected mutation subcommands go to
Auto-review. Approved builders include their internal scripts and later flags. See
[the command decision list and migration notes](docs/codex-permissions.md).

## Claude Code Permissions

Home Manager also manages Claude Code's global auto mode, scoped command
allow rules, the shared skill catalog from `agent-skills/`, and a
`SessionStart` skill-drift check hook while preserving unrelated local settings
and hooks in a writable file. Scripts, deletion, and commands outside the
allowlist go through Claude's automatic review, subject to its built-in
protections. Some broad build-tool approvals are ignored in auto mode. No
global MCP servers are installed.
See [the policy and activation notes](docs/claude-permissions.md).

## Antigravity Permissions

Home Manager installs `antigravity-cli` (`agy`) and merges the same shared
command allowlist (`config/agent-commands.nix`) plus `.env` deny rules into the
writable `~/.gemini/antigravity-cli/settings.json`, preserving sign-in, model,
`agentMode`, and other machine-local settings.
See [the policy and activation notes](docs/antigravity-permissions.md).

## Agent Skills

This private repository publishes the shared skill collections in
[`agent-skills/`](agent-skills/README.md) through
`.claude-plugin/marketplace.json`.

- **Global install (solo repos):** Home Manager links every catalog skill into
  `~/.claude/skills/<name>` and `~/.codex/skills/<name>` (preserving unrelated
  entries like `~/.codex/skills/.system`). MCP servers remain project-only.
- **Project install (shared repos):** Projects shared with collaborators can
  commit project-local copies with AgentSync so collaborators get the skills
  only inside that directory without touching their global setup.
- **Drift detection:** `dotfiles-skills-check` (and Claude Code's `SessionStart`
  hook) warns whenever a skill exists in both global and project directories
  with different content. See [the skill setup](agent-skills/README.md).

## Ownership checks

The isolated tests use the same Nixpkgs and Home Manager revisions as
`devenv.lock`, without activating any live configuration:

```sh
nix --extra-experimental-features 'nix-command flakes' build --impure --no-link --file tests/default.nix fish omarchy ownership docker herdr plugins codex claude antigravity mbx earshot
```

The ownership test checks that generic Linux has no Omarchy adapters, Omarchy
preserves the same rootless Docker service/config, native mise is not duplicated, its overlapping
tools are disabled, and Ghostty's native config is not linked into the Nix store.
