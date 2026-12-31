# Merge gate

Status: TEMPLATE. The Orchestrator fills it during setup and the owner accepts it. It is a closed list: anything not named here is not a gate.

Why: without a closed list every review and plan adds one more check (extra test series, rehearsals, benchmarks, second reviews). On the source project merges took hours of ceremony until the owner stopped all sessions and replaced it with this list.

## The gate (all of it, nothing more)

- [ ] Precheck green at the same head (see Order). The full check does not start without it.
- [ ] Full check of the repo (`<command>`, about <n> min) green, except tests on the red-test baseline. It runs under `lock/full-check`, one at a time, and under a hard memory cap (ORCHESTRATOR.md, section 1). Its result is the runner's record of the exit code and head sha, not the wording of its output. Before allowing a second slot, measure the host's peak load during one full check: on the source project one full check alone saturated a 6-core host.
- [ ] Platform builds the project ships for: `<list>`.
- [ ] Targeted tests of the changed areas in a real environment: `<command with area filter>`, at most <n> minutes.
- [ ] The one final review (quality/review.md) done, its instruction met.
- [ ] UI changes: approved design and the build side by side, no visible gap.

Results count only for the final head. A result from an earlier head is reused only with a git comparison of all its inputs; the PR says what did not run.

## The runner

The project builds one small script for the full check, and one for the precheck. The Orchestrator, the clerk and the coders rely on this:

- Precheck record: `notes/precheck/<repo>-<pr>-<sha>.txt`. Full-check record: `notes/full-check/<repo>-<pr>-<sha>.txt`. Each script writes its own, with exit code, full head sha, command and log path.
- The full-check runner starts only while `lock/full-check` is held for this PR and a green precheck record of the same head exists. Without them it writes a record with a non-zero exit code and the reason.
- When it holds the lock it releases it on every way out, also after a refusal or an abort (`trap` in a shell script), always after the record is written.

## Order

The precheck is the fast part: build, analyzers, style and UI guards. It runs green at the PR head before the PR queues for the full check, and the full-check runner refuses to start without a green precheck record of the same head sha. On the source project 10 of 48 full checks were red the day before this guard and 2 of 43 the day after, none of those two in a precheck step (one day against another, not a proof). New or changed tests in the real environment run first, right after a quick build. A red new test is fixed before anything slow starts.

## Red tests

- `notes/red-baseline.md` lists tests already red on the integration branch, each with an issue. They do not block; the PR names them.
- A test that fails once and passes on one rerun is a flake: merge, and add a line to `notes/flaky-tests.md` (date, test, PR, cause or "unknown", who looks for an unknown cause) and to the PR.
- A cause counts only when a test forced it. An unknown or disproved one is settled before the next release, because until then a product fault is not ruled out: the Orchestrator reads `notes/flaky-tests.md` for such lines before it tells the owner that a release PR is ready. On the source project a PR merged after a green rerun as a "race in the test", and an hour later probes disproved that cause.
- The same test twice, or several different ones within a week, is one bundle with priority: all tests of that kind, repaired together and proven by about 5 runs under load. A retry, a sleep or a raised time limit is no repair. Look for the cause in the product first: on the source project the plan for such a bundle found that the product could refuse a valid entry when the host stalled for a moment. Before that they were repaired one by one, each after it had stopped somebody, and became the main cause of red checks there.
- Before a release rehearsal, run the platform suites (Windows, macOS) several times under load and put every flaky test into that bundle. On the source project each rehearsal round found one new timing failure, so one release took 7 rounds of about an hour each.
- The full slow suite runs on the integration branch once a day or before a release PR, and updates the baseline. A run that was skipped (an open release, an outage) is made up as soon as the reason is gone; until then it stands under "Due" in `state.md`. The Orchestrator logs each result with `orch log`, also "skipped", with the date of the last green run, so that several red or skipped days in a row stand out.

## Time box

At most <2 h> from starting work on a blocked PR to its merge. When exceeded: stop and ask the owner in three lines (blocker, cause, proposal) through an asker (`briefs/asker.md`).

## Optional: analyst and executor

For PRs that stall, split the work:

1. Analyst (strong model, read-only): why is it not merged; classify each blocker as real defect of this PR, red on the integration branch already, environment, or process only (a check that is no gate); smallest fix list; the one suite that proves the PR.
2. Executor (mid-size model): applies exactly that fix list, runs exactly that suite, reports once.
3. Orchestrator: checks the report against the analysis and merges. The next PR's analyst may start while an executor runs.
