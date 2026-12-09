# Claude Code Permissions

Home Manager installs the pinned Claude Code CLI, manages approval settings
through `home/claude.nix` and `config/claude/permissions.nix`, links the shared
skill catalog from `agent-skills/` into `~/.claude/skills/<name>`, and registers
the `dotfiles-skills-check` `SessionStart` hook to warn when overlapping global
and project skills drift.
The native mutable settings merge keeps `~/.claude/settings.json` writable.
Models, themes, machine-local hooks, enabled plugins, additional directories,
and unrelated settings remain local. `~/.claude.json`, credentials, and project
files are not managed. No plugins, marketplaces, or MCP servers are installed by
this module. Syncing skills and plugins from claude.ai is disabled.

## Decisions

- New sessions default to `auto`, not `bypassPermissions` or `acceptEdits`.
- Scoped Bash allow rules cover routine inspection, Git inspection/branching/worktrees/commits/cleaning/pulling/pushing (including force pushes),
  Cargo development, Just recipes, devenv development, Nix builds/shells,
  pnpm development scripts, selected Docker development operations, GitHub PR lifecycle (`view`, `list`, `status`, `checks`, `diff`, `create`, `merge`, `edit`, `comment`, `ready`, `close`, `review`),
  read-only GitHub issue/repo/run/auth-status queries, and user-service inspection. The shared command list (`config/agent-commands.nix`) is the complete
  list and follows the same development-tool preferences as the Codex and Antigravity policies.
- Direct Bash/Python/other interpreters, deletion, privilege escalation,
  credential operations, package installation, publication, Git resets/rebases/config changes,
  deployments, and Docker teardown have no allow rule. Auto mode evaluates them
  using its built-in classifier policy. A denial can require a more specific
  request or manual approval; this is not a promise to approve every command.
- `.env` and `.env.*` reads/edits in the working directory remain denied.
- `permissions.ask` is empty: in Claude this requires a human, not classifier
  review. Claude's native protected-path and dangerous-removal prompts remain.

`autoMode.classifyAllShell = false` leaves supported narrow command approvals
active. Claude ignores certain broad approvals in auto mode, including blanket
Bash, interpreter wildcards, and package-manager run rules. Those commands can
still go through the classifier, even if listed here. Allow rules are not an
argument or subprocess sandbox: approved Cargo/Just/Docker/Nix operations may
run arbitrary project scripts, accept destructive flags, or access the host.
Only use these approvals in projects you trust.

The classifier retains its built-in environment, allow, soft-deny, and hard-deny
defaults. No GitHub organization, cloud account, or external host is added as
trusted infrastructure. Machine-local classifier customizations are preserved.
Project/local rules and managed policies also apply; their ask/deny rules can
take precedence. Server-side review may still check allowlisted commands.

## Activation And Verification

Activation replaces the global `permissions.allow`, `ask`, and `deny` arrays
with the declared policy. This intentionally removes old blanket tool approvals
and old command-specific blocks so scripts/deletion can reach auto review.
It preserves undeclared settings rather than importing private state into Nix.
Changing settings in Claude is possible, but managed values are reapplied on the
next Home Manager deployment. Removing a Nix declaration does not remove a
previously merged value: change it explicitly or remove it locally as well.

Before the first deployment, back up `~/.claude/settings.json` locally. Start a
new Claude session after activation and check `/status` and `/permissions`.
`claude auto-mode config` prints classifier rules, not the permission allowlist.
`claude doctor` checks the loaded settings. No model call is needed for these
checks, but actual automatic review requires a supported account/model/provider.

Run the isolated merge, policy-shape, and native CLI parsing checks with:

```sh
nix --extra-experimental-features 'nix-command flakes' build --impure --no-link --file tests/default.nix claude
```

References: [permission rules](https://code.claude.com/docs/en/permissions),
[permission modes](https://code.claude.com/docs/en/permission-modes), and
[auto mode configuration](https://code.claude.com/docs/en/auto-mode).
