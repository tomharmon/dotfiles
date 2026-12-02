---
name: writing-commits
description: Use when writing, rewriting, or amending a Git commit message. Explain the problem, solution, and rationale using the repository's commit conventions.
---

# Writing Commits

Write for someone reading `git log` or `git blame` months later, with the diff
but without the conversation. Explain what was wrong, what changed, and why.
Use `human-writing` when available; this skill covers structure and Git safety.

## Discover The Convention

Read applicable `AGENTS.md` and `CLAUDE.md` and recent commit subjects. Follow
explicit repository conventions over patterns inferred from history. Do not
assume a ticket prefix, tracker, required body headings, or co-author identity.

Inspect the intended diff before writing. Every claim should match the change,
especially words such as "all" and "never". Do not include unrelated changes or
claim checks that did not run.

## Subject And Body

Use a short, imperative subject naming the change. For repositories using
Conventional Commits, use `<type>(<optional scope>): <summary>` and their allowed
types. Include a ticket identifier only when required or provided. Match any
length limit enforced by the repository.

For a substantive change, cover three questions:

- **Problem:** What was broken, missing, or painful? State the root cause and
  effects without requiring the reader to open a ticket.
- **Solution:** What can the system or user now do? Answer the problems in the
  same order. Mention structural moves only when they matter to understanding.
- **Why:** Why this approach? Explain a relevant tradeoff or rejected alternative
  in one sentence. Keep remaining risk visible.

Use explicit headings only if the repository calls for them or the body needs
them. A small change may need just a subject. Do not pad a body that merely
repeats the subject. Wrap prose according to repository conventions, typically
around 72 characters. Preserve required trailers at the end.

## Committing And Amending

Writing a message does not itself authorize creating or amending a commit.
When committing is requested, inspect staged and unstaged changes and stage only
the intended files. Preserve unrelated staged content.

For an authorized message-only amendment, use
`git commit --amend --only -F <message-file>` to preserve the committed tree,
including when pending changes are staged. Confirm the tree stayed unchanged.
Keep required existing trailers unless the user requested their removal.

If the commit was pushed, explain the history-rewrite impact. Do not force-push
without the user's authorization, and preserve collaborators' remote work.

## Example

This example illustrates structure, not a required project convention:

```text
fix(parser): retain final row without trailing newline

The parser emitted rows only when it saw a newline, so the final row was
lost when a file ended immediately after its last value.

Emit the pending row at end of input. Keep empty files empty and preserve
the existing behavior for files ending with a newline.

This keeps both file forms equivalent without adding a synthetic newline
that could produce an extra empty row.
```
