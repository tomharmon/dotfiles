# Diagnose Test Failures

Use the repository's documented runner and artifacts. Do not assume report
names, directory layout, trace fields, services, or fixture technology.

1. Read the complete failure summary and retain the exit status. Find the first
   actionable failure; later failures may be consequences of setup problems.
2. Inspect the failing test's assertion, inputs, captured output, and artifacts.
   For UI failures, use screenshots, traces, and browser errors where available.
3. Trace the relevant code path. Compare the expected contract with the actual
   behavior before changing a test or fixture.
4. Check prerequisite health and effective test configuration. Verify mocks and
   test endpoints target the intended resources and do not leak to live providers.
   Redact credentials when recording configuration.
5. Reproduce with the runner's supported filter. Preserve the original inputs and
   seed where available. Distinguish deterministic failures from timing-sensitive
   failures without hiding either through repeated retries.
6. Make the smallest justified fix, then rerun the reproduction and the selected
   broader suite. Record both results against the final source state.

For snapshot differences, inspect the changed output and tie it to the intended
behavior. An update is justified only when the contract intentionally changed;
regenerating expectations is not a diagnosis.

For infrastructure failures, use documented lifecycle commands and confirm the
scope before restarting anything. Never delete data, flush shared stores, or stop
another checkout's services as routine cleanup.

When evidence is incomplete, state what is missing and the next bounded check.
Do not invent a root cause or report a suite pass from a single test result.
