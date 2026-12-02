---
name: verify
description: Use when the user explicitly invokes verify, or develop hands off a change, to gather formatting, lint, build, and test evidence for its final state. Discover checks from the repository instead of assuming a stack or test harness.
---

# Verify

Gather green evidence for the final change without weakening coverage or
altering behavior merely to make checks pass.

## Discover The Checks

Read applicable `AGENTS.md` and `CLAUDE.md`, task definitions, manifests, test
configuration, and CI jobs. Repository guidance owns commands, working
directories, dependency setup, test boundaries, generated outputs, and toolchains.
Do not invent commands or assume all checks run from the repository root.

Record the branch, HEAD, and working tree before starting. Include relevant
uncommitted changes in the source state; a commit hash alone does not identify
a dirty checkout. Preserve unrelated work and flag anything that prevents a
clear verification claim.

Choose checks by the change's risk and affected boundaries. Consider formatting,
generated-artifact consistency, lint/static analysis, type checking/builds,
unit/integration tests, and UI checks when applicable. Not every repository uses
every category. Documentation-only work may need only document and link checks.

State the selected checks, their scope, required local dependencies, and any
unavailable prerequisites before running them. Use the repository's supported
wrappers and approved test environments. Do not substitute live providers or
production data for test dependencies.

## Run And Record

Run cheap checks before expensive ones where the repository permits it. Capture
the exact command, working directory, exit status, scope, and source state for
each result. A command starting successfully is not a passed check.

Use focused commands to diagnose a failure, then rerun the selected broader
check before claiming success. A narrow pass does not establish a suite pass.
Read [references/test-failures.md](references/test-failures.md) when a test fails.

For UI changes, verify the affected flows and relevant viewport sizes using the
repository's existing test approach. Preserve screenshots or notes when required.
Do not create a new test boundary just to simplify verification.

## Classify Failures Before Editing

- **Mechanical:** formatting, an unambiguous lint fix, or an import/signature
  update forced by the intended change. Apply only within the authorized scope.
- **Infrastructure:** unavailable dependencies, configuration drift, missing
  tools, or unhealthy local services. Diagnose with the project's setup guidance.
  Do not reset shared resources or install tools without the required authorization.
- **Behavior or design:** a contract, schema, dependency, snapshot meaning, or
  assertion would change. Check the acceptance criteria; ask about unresolved
  alternatives rather than silently choosing one.

Never accept a snapshot, loosen an assertion, skip a failing test, or reduce
coverage solely to get green output. Explain unrelated pre-existing failures and
their evidence without changing them as incidental cleanup.

After a source, dependency, configuration, or generated-output change, rerun
every selected check it could invalidate. When uncertain, rerun the full selected
set. Keep focused reproductions in the report. If repeated fixes make no progress,
stop and present the evidence rather than guessing.

## Completion

Recheck the final diff for unexpected generated files or verification fixes.
Stop only processes created for this run; leave shared dependencies and other
users' processes intact. Verification does not itself authorize commits or pushes.

Report `passed`, `needs-decision`, or `blocked`, followed by:

- Source state: branch, HEAD, and relevant working-tree changes.
- Checks: exact commands and scope, with pass/fail/skipped status.
- Fixes and focused reproductions, if any.
- Unrun checks, missing prerequisites, and remaining risk.

Say `passed` only when all selected required checks succeeded on the final state.
Do not call a blocked or skipped check green.
