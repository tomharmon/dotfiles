# Codex Permissions

Home Manager installs Codex, manages the shared permission defaults through
`home/codex.nix`, and links the shared skill catalog from `agent-skills/` into
`~/.codex/skills/<name>` (leaving `~/.codex/skills/.system` and any local skills
untouched). This module installs no plugins, marketplaces, or MCP servers.

## Global Settings

The native Home Manager Codex module merges these three keys into the writable
`~/.codex/config.toml` at activation:

```toml
sandbox_mode = "workspace-write"
approval_policy = "on-request"
approvals_reviewer = "auto_review"
```

Existing model choices, project trust, MCP configuration, app settings, and
credentials remain machine-local. They are not copied into this repository or
the Nix store. The managed values take precedence at each deployment. Project,
session, or administrator settings can change the effective policy; check the
active chat's permissions control. Start a new Codex session after deployment.

## Command Decisions

The authoritative list is `config/codex/default.rules`. It was informed by 356
local shell-history entries, using command names/counts only. No raw history,
arguments, project paths, or tokens were imported into dotfiles.

| Category | Decision |
| --- | --- |
| Local inspection (`ls`, `cat`, `head`, `tail`, `wc`, `stat`, disk/system info) | Auto-allow |
| Git inspection, `add`, `clone`, `fetch`, `commit`, `branch`, `checkout`, `switch`, `worktree`, `pull`, `push` (including force), and `clean` | Auto-allow |
| Common Cargo build/check/test/run/format/dependency commands | Auto-allow |
| All Just recipes | Auto-allow |
| devenv build/shell/test/tasks and routine project commands | Auto-allow |
| Nix build/eval/develop/shell/run/flake and routine queries | Auto-allow |
| pnpm run/exec/build/test/lint and routine query commands | Auto-allow |
| Docker inspection/build/run/exec/pull, common Compose and Buildx commands | Auto-allow |
| GitHub PR lifecycle (`view`, `list`, `status`, `checks`, `diff`, `create`, `merge`, `edit`, `comment`, `ready`, `close`, `review`), read-only issue/repo/run/`auth status` queries, and user-service status queries | Auto-allow |
| Direct shells, Python, Node/Bun/Deno, and other interpreters | Auto-review |
| `rm`, `rmdir`, `unlink`, overwriting/disk tools | Auto-review |
| Privilege elevation, executable wrappers, network transfers, credential tools, host/package managers | Auto-review |
| Git resets/restores/rebases/history rewrites/configuration/remotes and non-PR GitHub mutations/credentials (`auth login/token`, `api`, `secret`, `variable`, `release`, issue mutations) | Auto-review |
| Cargo publishing/global installs, pnpm dependency installs/updates/publishing/dlx, Nix profile/copy/delete, machine deployment | Auto-review |
| Docker deletion/pruning/stopping/restarting and Compose teardown | Auto-review |
| Unlisted tools and argument shapes | Normal sandbox/approval fallback, not blanket allow |

No additional hard-block list is imposed. Auto-review uses Codex's default
reviewer policy and can deny an action based on its risk and authorization.
pnpm dependency installs are reviewed as a whole command family: prefix rules
cannot reliably distinguish trailing flags such as `pnpm install --global package`.

`prompt` rules also apply to matching commands inside the sandbox. Unlisted
commands that already fit inside the sandbox can still run without review.

## Boundaries

Approving build runners is intentionally broad: Cargo build scripts, Just
recipes, pnpm scripts, devenv tasks, and Docker containers can execute their own
shell/Python code. Codex reviews the proposed tool call, not every subprocess.
An approved runner can also perform deletion or deployment internally. All
later arguments inherit approval: `docker buildx build --push`, `pnpm run deploy`,
and `just deploy` are still allowed. The review exceptions cover explicit
publication/deletion subcommands, not every way a builder can publish or
delete. Use these allowances only in projects you trust.

Rules match command prefixes, not semantic intent or every spelling of a
command. Unmatched prefixes fall back to ordinary permissions; trailing flags
on an already allowed prefix do not. Executable shebang scripts such as
`./script.py` are also unlisted-command fallback, not an enforced Python ban.
Simple shell wrappers may be split into their individual commands by Codex.
Auto-review is not a deterministic security boundary; the OS sandbox remains
enabled. Do not use `--yolo`, `approval_policy = "never"`, or Full Access as a
substitute for this setup.

## Maintenance And Migration

Home Manager owns `~/.codex/rules/default.rules` as a read-only symlink. This
replaces the old blanket Docker approval while retaining ordinary fetch
approval. Back up the existing regular file before the first deployment so
Home Manager does not overwrite an unmanaged file. Move the original rules
file aside after backing up the mutable `config.toml`; leave `config.toml` in
place for the native settings merge. The rules backup must not end in
`.rules`, or Codex may load it as another active policy file.

Edit the rules in dotfiles and redeploy instead of using the UI to remember
new permanent approvals in `default.rules`; one-time approvals remain usable.
Other rule files are not removed, so audit them for conflicting broad grants.
The strictest matching rule wins across files. Absolute executable paths are
tested with Codex's host-executable resolution.

Run the isolated policy and config-preservation tests:

```sh
nix --extra-experimental-features 'nix-command flakes' build --impure --no-link --file tests/default.nix codex
```

References: [Auto-review](https://learn.chatgpt.com/docs/sandboxing/auto-review),
[command rules](https://learn.chatgpt.com/docs/agent-configuration/rules).
