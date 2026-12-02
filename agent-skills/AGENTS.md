# Shared Agent Skills

This directory is the source of truth for project-local skills and opt-in MCP
servers. Read `README.md` for consumer setup and maintenance commands.

- Edit personal skills in `skills/<name>/`. Frontmatter `name` must match the
  folder, and every skill needs a description. Names must be unique across
  personal and vendored skills.
- Keep skills project-agnostic. Project paths, services, and commands belong in
  each consuming project's instructions.
- Keep vendored skills unchanged. Refresh with `scripts/vendor.py`; customise
  by forking into `skills/` and excluding the original in `vendor/sources.toml`.
- The root repository's `.claude-plugin/marketplace.json` exposes this folder
  and its vendor as separate AgentSync plugins. Keep it aligned with the catalog.
- `.mcp.json` is the server source of truth. Servers are opt-in; keep secrets
  and machine-specific configuration out of this directory.
- Run catalog and marketplace tests from this directory. Test installation
  against disposable projects, never global skill directories.
- Scripts use only the Python 3.11+ standard library.
