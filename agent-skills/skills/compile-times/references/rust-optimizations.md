Use this guide during the two audits. Distinguish less work, earlier parallel
work, and better reuse: they can improve different developer workflows.

**Dependency work**

- Start with `cargo tree -d` and inverse dependency trees to locate the manifests
  keeping incompatible versions alive. Inspect the lockfile and resolved metadata;
  crate names alone do not identify compilation units.
- Align compatible transitive versions at their owning manifests. A lockfile edit
  cannot overcome incompatible version requirements. Check API and behavior changes
  when upgrading, particularly schema validators, generated protocols, and SDKs.
  Required major-version or protocol-generation differences may be legitimate.
- For private registries, inspect authorized local checkouts and their Git remotes
  before concluding source is unavailable. Clone missing upstreams when the task
  allows it. Make isolated upstream changes and measure their resolved revisions
  in the consumer. Record commit hashes even when the developer-facing dependency
  uses a branch. Keep improvements requiring upstream merges independently mergeable.
- Count actual compiled variants. The same package version can compile for host
  and target, for different features, profiles, target kinds, or dependency-unit
  variants. Equal top-level features do not prove reuse if a transitive dependency
  differs. Use feature trees, Cargo artifacts, verbose fingerprints, and unit graphs
  available on the existing toolchain to explain the split.
- Trace feature mismatches to their origin. Prefer correcting the dependency or
  feature declaration that creates needless divergence. An intentional unification
  constraint must have a documented purpose and survive normal regeneration.

**Critical path and ownership**

Use Cargo's timing graph to find long dependency chains and crates that start late.
A long-running crate that overlaps other work may matter less than a shorter crate
that blocks every consumer. Compare start/end times as well as unit durations;
wall time can improve without reducing total compiler work.

Read crate responsibilities and actual imports before moving code. Look for:

- Runtime/generated-type crates pulling in authoring tools, exporters, or application
  policy. Keep wire types, descriptors, and related runtime contracts together.
  Move generation tooling and its tests to developer tooling; move consumer-specific
  conversion into the consuming crate. Retain one authoritative generation path.
- Large service crates mixing assembly with independently compilable behavior.
  Extract a cohesive module with explicit dependencies when the boundary already
  exists conceptually. Measure whether parallel compilation and smaller rebuilds
  outweigh additional crate overhead.
- Test harnesses importing an implementation crate only for a stable name/type/parser.
  Move the authoritative contract to an existing suitable lower-level owner and
  have both sides use it. Preserve accepted values, aliases, errors, validation,
  schema/serialization, and relevant tests. A broader registry or duplicated enum
  is not automatically equivalent to the original contract.
- Low-level crates waiting on a broad workspace feature-unification shim. Removing
  selected edges can let them start earlier, but can introduce narrower standalone
  variants and first-use compilation costs. Measure that tradeoff.

Keep semantic tests with the behavior they protect when moving ownership. Use
existing contract tests, generated-output comparisons, and appropriate integration
checks to establish equivalence. Timing improvements obtained by reducing CI's
required workspace coverage do not count as equivalent-work improvements.

Evaluate each boundary from its actual responsibility and edit frequency. A rarely
edited shared crate may leave cached duplicate variants without hurting common
loops. Do not copy a previous extraction merely because it improved another crate.

**Profiles and Hakari**

Compare effective configuration, including global and repository Cargo config,
environment overrides, package/build overrides, and compiler wrappers. Inspect
`debug`, `strip`, optimization, codegen units/backend, incremental compilation,
LTO, assertions, overflow checks, target, and rustflags when units diverge.
Matching feature sets cannot overcome a compiler-profile mismatch.

Share compatible dev/test settings through inheritance and remove redundant
explicit defaults. Determine actual defaults for the pinned toolchain; do not
assume that an explicit value and an omitted value produce the same unit identity.
If debug info is reduced, describe the debugging tradeoff and measure check and
build separately: `cargo check` does not do normal code generation/linking.
Stripping is not automatically free. Preserve the real test profile when testing
profile reuse; compiling tests under the dev profile masks the question.

If present, Hakari/workspace-hack buys reuse by unifying features. It can make cold
compilation slower while making edited dev/test transitions faster. Compare enabled, disabled,
and selective variants only where useful, keeping other candidate changes fixed.
Account for manual dependencies in the shim separately from generated unification:
removing both measures the whole shim, not Hakari alone. Check initial target
switches, steady large edits, and relevant standalone-crate invocations. Regenerate
and verify the shim after dependency changes using the repository's normal tooling.

Keep normal command boundaries throughout. Joining normally separate development
and test targets into one Cargo invocation may change feature resolution and
disguise duplicate work that returns in everyday commands. Diagnostic flags are
evidence tools, not a required new development workflow.
