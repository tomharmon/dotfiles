# Antigravity CLI Permissions

Home Manager installs `antigravity-cli` (`agy`) and merges global command
permissions into `~/.gemini/antigravity-cli/settings.json` through
`home/antigravity.nix` and `config/antigravity/permissions.nix`.

The activation merge keeps `~/.gemini/antigravity-cli/settings.json` writable
and preserves unrelated local settings (`agentMode`, `model`, `statusLine`,
sign-in state, etc.). Project-specific overrides under
`~/.gemini/config/projects/` remain machine-local.

## Decisions

- Scoped `command(...)` allow rules come from the shared
  `config/agent-commands.nix` list used by Claude Code and mirror Codex's
  allowlist: routine inspection, Git inspection/branching/worktrees/commits/cleaning/pulling/pushing
  (including force pushes), Cargo development, Just recipes, devenv
  development, Nix builds/shells, pnpm development scripts, selected Docker
  development operations, GitHub PR lifecycle (`view`, `list`, `status`,
  `checks`, `diff`, `create`, `merge`, `edit`, `comment`, `ready`, `close`,
  `review`), read-only GitHub issue/repo/run/`auth status` queries, and
  user-service inspection.
- Direct interpreters, deletion, privilege escalation, credential operations,
  package installation, publication, Git resets/rebases/config changes,
  deployments, and Docker teardown are left out of the allowlist so Antigravity
  prompts or evaluates them under your active mode.
- `.env` and `.env.*` reads and writes are denied via `read_file(...)` and
  `write_file(...)`.
- `permissions.ask` is empty so a broad `command(*)` ask rule does not override
  the allowlist (`Deny > Ask > Allow`).

## Activation And Verification

Activation replaces `permissions.allow`, `permissions.ask`, and
`permissions.deny` in `~/.gemini/antigravity-cli/settings.json` with the
declared policy while preserving all other keys. If the file does not exist
yet, activation creates it with mode `0600`. If the existing file is malformed
JSON, activation fails without modifying it.

Run the isolated merge and policy-shape checks without activating live config:

```sh
nix --extra-experimental-features 'nix-command flakes' build --impure --no-link --file tests/default.nix antigravity
```
