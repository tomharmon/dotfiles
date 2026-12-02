# Configuration Ownership

The repository defines the personal environment, not the operating system.
Native packages and Nix can coexist; competing installers, mutable configs,
and implicit PATH changes are what need controlling.

## Profiles

| Machine | User configuration | Docker |
| --- | --- | --- |
| `mac` | Shared tools plus macOS settings | Nix client, Docker Desktop engine |
| `linux` | Shared tools plus generic Linux settings | Nix rootless engine/user service |
| `omarchy` | Generic Linux settings plus explicit Omarchy adapters | Same Nix rootless engine/user service |

`home/linux.nix` is the reusable Linux base. It does not import Docker or
Omarchy modules. `devenv.nix` adds rootless Docker to the generic `linux`
machine. `home/omarchy.nix` imports the same rootless Docker module alongside
the Omarchy adapters. No module
inspects the build machine to decide the target's package inventory.

## Ownership Rules

- Nix/Home Manager owns the shared CLI inventory, Fish, Git, prompt, personal
  editor configuration, explicitly declared settings, and rootless Docker on
  both Linux profiles (client, daemon, user service, and socket selection).
- Omarchy owns the compositor, desktop shell, drivers, portals, fonts, login
  shell/session, native GUI applications, any separate rootful Docker, Tailscale, and Linux's
  privileged 1Password CLI integration.
- The host may need copies of some CLI dependencies. Do not remove packages
  merely because Nix supplies the same executable; verify which is selected.
- Devenv owns project activation. Mise remains host-installed for other
  Omarchy tools, but its Fish auto-activation is suppressed. Tools owned by
  Nix or rustup are excluded in a Home Manager `mise/conf.d` fragment.
  Use `mise exec -- ...` explicitly for projects intentionally using mise.
- Keep mise `disable_tools` and `enable_tools` out of local config files:
  later settings can replace the managed exclusions. Do not run vendor
  self-updaters, `npm install -g`, or `cargo install` for Nix-owned tools.
- Machine identity and private state remain local: credentials, keys, Docker
  data, application databases, caches, and plugin runtime state are not synced.
- Agent skills live in `agent-skills/` (indexed by `.claude-plugin/marketplace.json`).
  Home Manager installs those skills globally into `~/.claude/skills/<name>` and
  `~/.codex/skills/<name>` (leaving unrelated entries untouched), along with the
  `agentsync` and `dotfiles-skills-check` CLIs. No global AgentSync config,
  plugin locks, or MCP servers are installed; shared projects can still commit
  project-local skill copies via AgentSync, and `dotfiles-skills-check` warns if
  overlapping global and project copies drift.
- Global Codex permission defaults, command rules, and shared skills are Home
  Manager-owned. The native mutable settings merge preserves local model
  choices, project trust, MCP configuration, and app state; these are not synced
  into Nix.
- Claude Code's global auto mode, permission arrays, shared skills, and the
  `dotfiles-skills-check` `SessionStart` hook are Home Manager-owned. Activation
  preserves unrelated local preferences and machine-local hooks; no plugins,
  marketplaces, or MCP servers are installed globally. See
  [Claude permissions](claude-permissions.md) for the approval boundaries.

## Mutable Desktop Configuration

On Omarchy, `ghostty/config` (or an existing `config.ghostty`) remains a normal
writable file. Activation appends
one `config-file = dotfiles.conf` directive, backing up an existing file before
the first change. If missing, it seeds the native Omarchy template. It refuses
to modify a symlink-owned file or directory. Home Manager owns only the
included fragment with personal keybindings, clipboard/SSH preferences, and
the managed Fish command. Omarchy retains font and theme ownership.

macOS and generic Linux retain the fully managed Ghostty config and their
existing Gruvbox/Hack appearance. Zed's settings remain intentionally immutable;
edit them in `home/tools.nix`, not through Zed. No normal Zed theme writer was
found in the installed Omarchy scripts inspected for this audit.

On all profiles, Neovim's entire config directory is linked, rather than merging individual
files with host-generated configuration. LazyVim's writable state already
lives outside that directory. Neovim and Herdr have explicit check/reconcile
controllers for their checked-in pins; upgrades are reviewed in Git. Fisher's
manager and declared plugins are Nix-pinned, while Fisher-added plugins remain
local. Package/config reproducibility is not full runtime-state sync.

Explicit Omarchy config refresh/reset commands can replace user files. Do not
reset a Home Manager-owned config as routine maintenance. After deliberately
resetting Ghostty, redeploy to restore the personal include. No post-update
hook blindly redeploys or overwrites native changes, and `/usr/share/omarchy`
is never modified by these modules.

## Existing Omarchy Migration

Nothing in this refactor activates a profile, stops Docker, or moves data.
Before switching an existing `linux` deployment to `omarchy`:

1. Build without activating:

   ```sh
   devenv build machines.omarchy.build.home-manager
   ```

2. Preserve the running rootless engine. Both profiles use the same
   `docker.service` in the user manager, socket at `/run/user/$UID/docker.sock`,
   and data at `~/.local/share/docker`. Do not disable the service or move its
   data. No container or volume migration is needed. A separate native rootful
   engine is not modified; its data and access policy remain host-owned.

3. Back up `~/.config/nvim` and move it aside immediately before deployment.
   This is necessary when converting the old recursively linked directory
   into a single directory symlink. Review any unmanaged mise exclusions and
   existing `mise/conf.d/50-home-manager.toml` for collisions. Preserve local
   settings; do not force-overwrite them. An old Home Manager-owned Ghostty
   root link is removed on activation and replaced with the native template;
   an ordinary existing config is preserved with the personal include added.

4. Deploy deliberately, reload user units, and open a fresh terminal:

   ```sh
   devenv machines deploy omarchy
   systemctl --user daemon-reload
   ```

   Check `type -a node uv gh claude codex cursor-agent docker op`. Personal
   tools, including Docker, should select Nix; Linux's `op` should select the
   native binary. Inspect `DOCKER_HOST` and `DOCKER_CONTEXT` for explicit
   overrides, then verify `docker info` reports rootless mode and the existing
   containers remain present. Do not use `sudo docker` for the rootless engine.
   Existing data and old Home Manager generations remain available.

## Verification

Run the pinned-input isolated checks without deploying:

```sh
nix --extra-experimental-features 'nix-command flakes' build --impure --no-link --file tests/default.nix fish omarchy ownership docker
```

The tests cover module composition, identical rootless Docker service/config
across Linux profiles, absence of a duplicate mise package on Omarchy, mise
tool exclusions, writable Ghostty adoption and backup/refusal
behavior, and preservation of inherited project PATH ordering.

References: [Omarchy development tools](https://omarchy.org/manual/development-tools/),
[Omarchy dotfiles](https://omarchy.org/manual/dotfiles/),
[mise configuration fragments](https://mise.jdx.dev/configuration.html#split-config-with-conf-d),
[Ghostty includes](https://ghostty.org/docs/config#splitting-into-multiple-files).
