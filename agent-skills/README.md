# Shared Agent Skills

This folder is the source of truth for skills used across our side projects. The
private `tomharmon/dotfiles` repository replaces the separate
`the-harmonious-simulation/agent-skills` repository.

- **Solo projects (global via Home Manager):** Home Manager installs every skill
  listed in `../.claude-plugin/marketplace.json` into `~/.claude/skills/<name>`
  and `~/.codex/skills/<name>` (leaving unrelated local entries untouched, and
  never installing MCP servers globally). Solo repos do not need project-local
  copies.
- **Shared repos with collaborators (project-local via AgentSync):** For repos
  where collaborators should get these skills only inside that directory without
  installing these dotfiles globally, commit the project copies via AgentSync
  below.
- **Drift detection:** `dotfiles-skills-check` (and Claude Code's managed
  `SessionStart` hook) compares any overlapping skill names between global
  skills and a project's `.claude/skills`, `.codex/skills`, or `.agents/skills`,
  warning when the two copies diverge. Repo-only and global-only skills are
  ignored.

## Layout

| Path | Purpose |
| --- | --- |
| `skills/<name>/` | Our own skill definitions. |
| `vendor/<source>/skills/<name>/` | Unmodified upstream skills. |
| `vendor/sources.toml` | Upstream sources, refs, and exclusions. |
| `.mcp.json` | Optional server declarations; no secrets. |
| `scripts/vendor.py` | Refreshes upstream skills. |
| `scripts/sync.py` | Optional legacy project-local installer. |
| `../.claude-plugin/marketplace.json` | AgentSync marketplace pointing into this folder. |

The marketplace exports `shared` (our skills), `mattpocock` (the vendored
collection), and `everystate` (the vendored formal-verification skill; its CLI
is pinned in `home/cargo-packages.nix`). Consumers fetch the dotfiles repository, not a GitHub subfolder
URL. The marketplace resolves each collection's nested location. Adding the
marketplace does not activate the surrounding dotfiles.

## Using AgentSync In A Project

Home Manager installs the `agentsync` CLI. With AgentSync 1.53.1 or later, add
this to the consuming project's `.agents/agentsync.toml`:

```toml
source_dir = "."
default_agents = ["claude", "codex"]

[gitignore]
enabled = false # Commit the installed project copies intentionally.

[plugins]
enabled = true
allowed_mcp = []

[plugins.marketplaces.harmonious]
source = "https://github.com/tomharmon/dotfiles"
reference = "master"

[agents.claude.targets.skills]
source = "skills"
destination = ".claude/skills"
type = "symlink-contents"

[agents.codex.targets.skills]
source = "skills"
destination = ".codex/skills"
type = "symlink-contents"

[mcp]
enabled = false
```

From that project, authenticate for the private repository and select the
collections you want. Run without shell tracing so credentials are not logged:

```sh
export GITHUB_TOKEN="$(gh auth token)"
agentsync plugin add harmonious/shared
agentsync plugin add harmonious/mattpocock
agentsync apply
```

Either collection can be omitted. `plugin add` writes its selection and lock;
do not predeclare selections whose locks do not exist yet. Tokens stay in the
process environment, not in configuration or lockfiles.

Commit `.agents/agentsync.toml`, `.agents/plugins.lock.toml`, the installed
`.agents/skills/` content, and the project-local agent links. Ignore
`.agents/.agentsync-plugin-sources/` in each consumer. Skill copies are private
content too, so consuming repositories must remain private.

`agentsync apply` restores the locked revision, rather than following `master`
on every run. `agentsync plugin status` validates the locked sources;
`agentsync status` checks the project links. Use `agentsync plugin update
harmonious/shared` or `agentsync plugin update harmonious/mattpocock` to request
an update, then apply and review the diff. AgentSync 1.53.1 can reject an
in-place revision change as a skill ownership collision; inspect that failure
rather than forcing replacement of local content.

The `shared` collection also declares Playwright and Expo MCP servers, but
the configuration above installs neither. To opt in, enable `[mcp]` and add
only the desired identities to `plugins.allowed_mcp`:
`plugin/harmonious/shared/playwright` and `plugin/harmonious/shared/expo`.
Machine-specific servers and credentials remain project/user-owned.

Existing projects can keep their `harmonious` marketplace alias and plugin
names when changing the source URL. Their old locks still reference the
retired repository until explicitly refreshed; commit the new locks after
review. The new source must be committed and pushed before remote consumers
can resolve it. Never run the project installation commands with your home
directory as the project root.

## Maintaining Skills

Run these commands from `agent-skills/`:

```sh
python3 scripts/sync.py --list
python3 -m unittest discover -s scripts -p 'test_*.py'
python3 scripts/vendor.py # Explicitly refresh vendored upstream content.
```

Edit personal skills in `skills/`; their frontmatter names must match their
folders and be unique across the entire catalog. Keep project-specific paths,
commands, and services in each project's own instructions.

Vendored Matt Pocock and everystate skills are MIT licensed. Preserve each
`vendor/<source>/LICENSE` and `UPSTREAM`. Never edit those copies directly: fork a skill into `skills/`
and exclude the original in `vendor/sources.toml`. Upstream refreshes replace
the vendor folder. `which-skill` and `wayfinding` are existing forks that avoid
references to the excluded upstream skills.

## Legacy Local Sync

The imported standard-library installer remains available for existing users:

```sh
python3 /path/to/dotfiles/agent-skills/scripts/sync.py /path/to/project --list
python3 /path/to/dotfiles/agent-skills/scripts/sync.py /path/to/project
```

It creates a project-local `.agents/agent-skills.toml`, defaults to all skills
and no MCP servers, and tracks ownership in `.agents/agent-skills.lock.json`.
Use `--check` for drift detection. It refuses to overwrite local edits without
an explicit `--force`. Choose either this installer or AgentSync per project;
do not let both manage the same skill directories.
