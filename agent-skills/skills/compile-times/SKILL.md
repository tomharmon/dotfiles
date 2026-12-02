---
name: compile-times
description: Use when optimizing Rust/Cargo compilation, investigating repeated dependency builds, or measuring before/after cold builds and large-edit dev-to-test loops.
---

Reduce the compilation work developers wait for. Optimize the dependency graph,
compilation boundaries, and artifact reuse while preserving behavior and coverage.

1. **Ask about the developer's workflow.** Start by asking these together, using
   answers already supplied in the conversation instead of asking twice:

   - Which crates do you edit most often? Name a few, especially ones whose changes
     rebuild multiple downstream crates.
   - What exact commands do you normally run after those edits, and in what order?
     Include check/build commands, test commands or wrapper recipes, and relevant
     flags. Say whether you also go straight to tests.

   Use those answers to choose the workloads. A library's unit tests, workspace
   integration tests and a custom runner are all possible;
   none is assumed. Inspect repository instructions, manifests, Cargo config, and
   the supplied runners while waiting, but settle the workflow before choosing
   edit probes or timing it. If the user asks you to choose, derive a proposal from
   the repository and label that assumption.

   Identify the baseline and candidate; use the requested comparison and clarify
   only missing choices that would change it. Derive compilation-only equivalents
   of the supplied test commands where supported, preserving their targets,
   features, profiles, environment, and command boundaries. Record which phases
   compile code and which execute tests or start dependencies.
   Include the current working changes in the candidate snapshot. Honor requests
   to use existing measurements without rerunning them.

   Use disposable worktrees and the project's worktree tooling. Pin both snapshots,
   lockfiles, submodules, and resolved upstream revisions. Keep the user's checkout
   and compiler configuration intact. Record relevant configuration without secrets.
   Finish with an explicit command sequence and reproducible source identities.

2. **Measure the baseline.** Read [the measurement protocol](references/measurement.md)
   before running benchmarks. Capture cold compilation and a substantial edit
   followed by the user's dev-to-test loop. Measure an alternate route, such as
   direct-to-tests, only when it is used or answers a stated reuse question.
   Collect Cargo timings and rebuilt units per command, alongside elapsed time.
   Verify downstream invalidation, covering several relevant crates where the
   workspace allows, before treating the probes as large-edit evidence.

   Finish with successful baseline logs, exact edit patches, and a known cache
   state. For a benchmark-only request, compare the existing candidate with the
   same protocol, then proceed to reporting.

3. **Investigate two independent causes.** Read [the Rust optimization guide](references/rust-optimizations.md).
   Audit duplicated dependency work and unnecessary serialization/invalidation.
   When delegation is authorized, these are useful parallel read-only analyses;
   keep timed compilation serial and coordinate any subsequent edits.

   For each candidate, name the dependency edge, version, profile, or compilation
   unit it changes; explain which workload should improve and the compatibility
   cost. Rank by work eliminated, time on the critical path, and how often the
   affected crates are edited. Finish with hypotheses supported by actual graphs
   and source, rather than a list of expensive crates.

4. **Implement and compare.** Test the best candidates incrementally so their
   effects remain attributable. Prefer coherent ownership changes that benefit
   ordinary Cargo commands. Keep generated types and shared contracts in their
   natural low-level owners; move policy and tooling to their consumers. Keep
   local improvements separable from work waiting on upstream merges.

   Preserve the same required targets, tests, validation, and generated output.
   Do not manufacture gains through package/test exclusions, duplicate type
   definitions, extra generation paths, or special Cargo invocations developers
   must remember. Keep feature-unification policy effective under existing commands.
   Treat profile/backend changes as named experiments with explicit tradeoffs.
   If the workspace uses Hakari or a similar feature-unification shim, judge it
   on cold builds and edited target switches.

   Validate behavior at the changed boundaries and follow the repository's normal
   checks. Re-measure the final candidate using the baseline protocol. Finish with
   evidence for each claimed improvement and disclosure of regressions or neutral
   results. Bundled before/after numbers establish the bundle's effect, not each
   component's individual contribution.

5. **Report for a busy teammate.** Lead with seconds saved. Use one compact table:
   workflow, before, after, and time saved. Round readable durations; distinguish
   cold compilation from the measured edit loops, named using the user's commands.
   Include unchanged workloads. Give one short explanation of the eliminated work
   and concise limits on what was measured.

   Keep exact revisions, commands, settings, patches, per-phase logs, unit records,
   ranges, and restoration checks in the evidence bundle. Record failed or discarded
   trials and their reasons. Preserve requested artifacts, restore every probe,
   stop only owned processes/stacks, and remove disposable build caches when done.
   Completion means the report is backed by successful comparable runs, required
   correctness checks pass, and benchmark edits are absent from the real checkout.
