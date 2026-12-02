Use this protocol after learning the user's frequently edited crates and command
sequences. Derive the matrix from those answers and the repository's actual runners.
This protocol applies to library and application workspaces. Choose compilation
targets from the actual workflow rather than assuming a service binary or runner.

**Comparison and environment**

Pin baseline and candidate snapshots, including relevant uncommitted changes,
lockfiles, submodules, and upstream revisions. Use separate disposable worktrees
and a separate Cargo target per variant. Record toolchain, target, hardware,
relevant compiler settings/wrappers, and known concurrent workload. Hold them fixed
except for the explicitly tested changes. Record global overrides: they can hide
repository profile differences. Keep credentials out of artifacts.

Prepare dependencies and required generated inputs consistently before timing;
record what preparation excludes. Use the same instrumentation on both variants.
Run compilation serially, including across any analysis agents. Leave unrelated
user processes and caches alone. With compiler caching enabled, document cache
state/hits and use comparable cache conditions; an empty Cargo target is not an
empty compiler cache.

**Workload matrix**

| Workload | Starting state and measured sequence | What it establishes |
|---|---|---|
| Cold compilation | Empty Cargo target; run the compilation phases of the user's normal sequence, retaining artifacts between commands | Time until the selected development and test artifacts exist |
| Large edit, normal loop | Warm every command in that sequence; apply a substantial edit; repeat its compilation phases | Common iteration cost and downstream reuse |
| Large edit, alternate loop, if used | Warm the alternate sequence; apply the paired edit; repeat it, e.g. check then tests, or tests directly | Reuse without an intermediate build used by another workflow |
| First dev-to-test switch, when relevant | Development artifacts built, test command not yet primed | First-use feature/profile compilation cost |

The first two rows are the core comparison; add the others only when applicable.
For example, a library's sequence might be `cargo check -p <crate>` followed by
`cargo test -p <crate> --no-run`. A custom runner may build several executables in
separate invocations. Discover that sequence rather than adding a service or
harness build to a workspace that does not use one.

Identify the effective profile of each phase. A custom test executable built via
`cargo run` often uses Cargo's dev profile; its name does not make it a test-profile
build. Claims about dev/test profile reuse require an actual profile transition,
such as the user's build followed by `cargo test --no-run` with their normal target
and feature flags. Report only the transitions measured.

Preserve the runner's separate invocations, target/package selections, features,
profiles, and environment. For Cargo tests, `--no-run` can separate compilation
from execution; `cargo build` can measure compilation of an equivalent `cargo run`
target. Use a runner's supported build-only mode when available, and verify any
equivalence from its implementation. If compilation cannot be separated reliably,
report total command time and say that it includes execution. Use the repository's
supported commands for correctness validation. Keep test execution and any service
or container startup separate from compilation claims.

Check what a build-only mode omits. For example, `cargo test --no-run` does not
measure running or compiling doctests through rustdoc. Account for requested
doctests separately; preserve their correctness coverage and state the timing scope.

Cold means empty Cargo build artifacts here, with existing registry sources,
toolchains, and OS file caches retained. Say so. Later commands in a cold sequence
reuse earlier artifacts; they are not independently cold. Use additional fresh
targets if independently cold commands are the question. Keep the same required
coverage on both sides of every comparison.

**Design a substantial edit**

Choose from the user's frequently edited crates, favoring changes with downstream
consumers. Where useful, include a contrasting workload that may already reuse test
artifacts. Apply real, behavior-preserving refactors across a few
related files/crates: restructure a shared implementation type and its accessors,
bundle handler arguments into a request type, or extract conversion logic and
update its callers. The edit must change meaningful Rust bodies/types and actually
invalidate several downstream units. Touches, comments, or a trivial clone/string
rewrite are insufficient primary evidence for a large edit loop.

For a small workspace without several downstream crates, use its broadest realistic
edit and report the actual invalidation scope. Keep the experiment representative
of the repository rather than inventing crates to satisfy a count.

Use the same logical patch on both snapshots. If code moved between crates, edit
the equivalent implementation and disclose any resulting command/package changes.
Save exact patches and confirm all expected edited files differ. Subsequent passes
may use distinct equivalent refactors, but pair them across variants and explain
that the range then includes edit differences as well as machine noise.

**Run the experiment**

A practical default is two cold trials per variant, ordered before/after then
after/before, and three large-edit passes with alternating variant order. Two
paired alternate-loop passes can complement the normal loop. These are descriptive
local measurements, not confidence intervals. Change counts to suit an existing
budget or explicit request; always report actual completed sample counts.

For each warm sample:

1. Restore original source bytes with fresh mtimes and run an untimed preparation
   through every command in that sample's sequence. Rebuild restored sources so
   edited artifacts cannot masquerade as the original baseline. Keep the warmed
   target in place throughout; copied/reflinked target snapshots can change I/O
   behavior and cache validity.
2. Apply and save the substantial patch. Check the paired variants get equivalent
   changes. Record the changed source hashes.
3. Run and time the requested commands sequentially, preserving the target between
   phases. Stop on a command failure; retain the failed trial separately.
4. Save each phase immediately. Confirm expected compiler invalidation and whether
   the test artifacts rebuilt. A cache hit is evidence only when the source edit
   and the expected upstream recompilation were verified.
5. Restore source in a `finally`/signal cleanup path. Stop and wait for owned child
   processes before restoration. Before the next measured sample, rebuild this
   restored state untimed. Do not backdate source mtimes during this preparation.

A successive-edit experiment is also valid when deliberate: warm once, make a new
substantial edit each pass, and apply the same progression to both variants. State
that protocol explicitly; do not mix it silently with independent restored samples.

Keep interrupted work under observation using its known process/session handle.
When changing the workload, stop the superseded driver, confirm its children have
stopped and sources are restored, and label the old samples superseded. Preserve
valid independent measurements such as completed cold runs. Do not restart a live
benchmark merely because a tool wait returned before it finished.

**Evidence and calculations**

Add `--timings` and, when useful, `--message-format=json-render-diagnostics` to
ordinary Cargo commands. `--locked` keeps resolution fixed; use `--offline` when
sources have been prepared and downloads are outside the measurement. Do not
change package/features/profiles as instrumentation.

Save per phase:

- Exact command, cwd, target directory, source revision/patch, and relevant settings.
- Process elapsed seconds, exit status, timestamps, and load observations. CPU time
  is useful when available; summed unit durations are not CPU time or wall time.
- Cargo output and the uniquely named timing HTML for that invocation; later
  commands overwrite the latest timing report.
- `compiler-artifact` records, including package identity, target, features, profile,
  and `fresh`. Count `fresh=false` consistently as Cargo rebuilt/requested artifacts.
  A compiler wrapper may still serve these from its cache; record that separately.
- Rebuilt project crates and external dependencies. Record build-script execution
  separately: Cargo timing `UNIT_DATA` includes units such as build-script runs
  that are not the same count as compiler-artifact events.

Keep preparation, failed, superseded, and measured phases distinguishable. Report
all selected valid workloads, including regressions and unchanged results; choose
exclusions from a recorded validity problem, not from an inconvenient duration.

For a multi-command loop, sum the measured phases within each completed trial,
then take the median of those totals. The sum of per-phase medians need not equal
the median loop. Time reduction is `(before - after) / before * 100`.

Put readable before/after totals and time saved in the teammate report. Keep exact
samples, ranges, commands, and unit detail in the evidence bundle. Distinguish a
small timing difference from deterministic work elimination. State whether profile
changes are included and whether test execution was measured. Keep production
performance claims separate from this compilation evidence.

Finish by confirming source restoration, intended branch state, successful
required validation, and artifact readability. Remove only the disposable caches
and worktrees created for the experiment, after preserving the evidence.
