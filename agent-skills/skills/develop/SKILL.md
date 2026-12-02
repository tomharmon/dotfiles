---
name: develop
description: Use when the user explicitly invokes develop to take a ticket or problem statement through design, implementation, review, and verification. Do not require this workflow for ordinary coding requests.
---

# Develop

Carry a change from a clear outcome to a reviewed and verified branch. Keep the
workflow proportional to the change; a small fix need not produce a separate
spec, ticket breakdown, or decision record.

## Establish Context

Read the applicable `AGENTS.md` and `CLAUDE.md` before choosing commands, tools,
artifact locations, or architectural patterns. Repository instructions own
project-specific context. Inspect manifests, nearby code, tests, and CI to check
that the instructions still match the checkout.

For a ticket, read its acceptance criteria and relevant linked material through
an available, authorized integration. If access is missing, ask for the contents
rather than assuming a particular tracker or CLI. For a problem statement, use
the user's words as the starting point.

Record the branch, HEAD, and working tree. Preserve unrelated changes. Follow
repository branch and worktree conventions; do not assume a default branch,
worktree manager, or external skill collection.

State the desired outcome, acceptance criteria, constraints, and unresolved
questions in one short paragraph.

## Resolve Design

Settle facts from the code before asking the user. Ask about choices that change
scope, behavior, contracts, or irreversible decisions. Recommend an option and
explain its tradeoff without treating the recommendation as agreement.

Use the session's question tools when available and permitted; otherwise ask in
text. Wait for an answer before dependent work, while continuing independent
fact-finding when appropriate. A missing answer is not approval.

Consult existing domain documentation and decision records where relevant.
Update them only when the task calls for it, following repository conventions.
Do not invent a glossary location or require a new documentation hierarchy.

## Specify And Scrutinize

For work with meaningful ambiguity or several interacting parts, write a concise
spec in the repository's established location. Cover observable behavior,
boundaries, failure cases, and acceptance tests. Agree a location when none is
established. Small changes can keep their acceptance criteria in the conversation.

Use `scrutinize` on a written spec when available, or check its claims directly
against the code. Resolve factual errors; return unsettled design choices to the
user rather than silently choosing behavior.

Split large work into independently verifiable steps only when that helps
execution. Do not create external tickets unless the user requested them.

## Implement

Follow existing ownership boundaries, APIs, and formatting. Add focused tests for
changed behavior, using the repository's approved test boundaries and dependency
setup. Reproduce bugs before fixing them when practical.

Use another skill only if it is installed and relevant. Respect explicit-only
invocation rules; otherwise perform the work directly. Missing optional skills
are not a blocker and do not authorize installation.

If implementation exposes an unresolved design choice, settle that choice and
update the acceptance criteria before continuing. Preserve decisions already made.

## Review And Verify

Review against the acceptance criteria and the full change diff. Determine a
comparison base from the intended target branch and keep that base fixed during
the review. Look for regressions, contract drift, missed failure cases, and gaps
in tests.

Evaluate review feedback before applying it. Fix issues within the authorized
scope; ask about alternatives that change the agreed design or broaden the task.

Use `verify` when available, or discover and run the repository's applicable
checks directly. Evidence must cover the final source state. After a fix, repeat
the affected review and any checks invalidated by the fix.

## Boundaries And Completion

Delegation is optional and must be permitted by the current session. Carry the
same scope, repository guidance, and authorization boundaries into any handoff.

Committing, pushing, opening or updating a pull request, merging, changing ticket
state, deploying, and deleting branches require authorization from the user or
applicable instructions. A workflow invocation does not grant all of these.

Finish with the outcome, branch/source state, relevant artifact paths, review
status, checks actually run, and remaining limitations or decisions. Do not call
the work complete while required checks or acceptance criteria remain unresolved.
