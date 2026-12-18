# Merge gate

Status: TEMPLATE. The Orchestrator fills it during setup and the owner accepts it. It is a closed list: anything not named here is not a gate.

Why: without a closed list every review and plan adds one more check (extra test series, rehearsals, benchmarks, second reviews). On the source project merges took hours of ceremony until the owner stopped all sessions and replaced it with this list.

## The gate (all of it, nothing more)

- [ ] Full check of the repo (`<command>`, about <n> min) green, except tests on the red-test baseline. It runs under `lock/full-check`, one at a time, and under a hard memory cap (ORCHESTRATOR.md, section 1). Its result is the runner's record of the exit code and head sha, not the wording of its output. Before allowing a second slot, measure the host's peak load during one full check: on the source project one full check alone saturated a 6-core host.
- [ ] Platform builds the project ships for: `<list>`.
- [ ] Targeted tests of the changed areas in a real environment: `<command with area filter>`, at most <n> minutes.
- [ ] The one final review (quality/review.md) done, its instruction met.
- [ ] UI changes: approved design and the build side by side, no visible gap.

Results count only for the final head. A result from an earlier head is reused only with a git comparison of all its inputs; the PR says what did not run.

## Order

Fast checks (build, analyzers, style and UI guards) run green at the PR head before the PR queues for the full check; on the source project two of a night's red full checks were exactly those. New or changed tests in the real environment run first, right after a quick build. A red new test is fixed before anything slow starts.

## Red tests

- `notes/red-baseline.md` lists tests already red on the integration branch, each with an issue. They do not block; the PR names them.
- A test that fails once and passes on one rerun is a flake: merge, note it in the PR and in the flaky-test Follow-ups.
- The full slow suite runs on the integration branch once a day or before a release PR, and updates the baseline.

## Time box

At most <2 h> from starting work on a blocked PR to its merge. When exceeded: stop and ask the owner in three lines (blocker, cause, proposal) through an asker (`briefs/asker.md`).

## Optional: analyst and executor

For PRs that stall, split the work:

1. Analyst (strong model, read-only): why is it not merged; classify each blocker as real defect of this PR, red on the integration branch already, environment, or process only (a check that is no gate); smallest fix list; the one suite that proves the PR.
2. Executor (mid-size model): applies exactly that fix list, runs exactly that suite, reports once.
3. Orchestrator: checks the report against the analysis and merges. The next PR's analyst may start while an executor runs.
