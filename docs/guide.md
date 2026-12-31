# Guide: working with a central Orchestrator

Why each rule in the kit exists, and what went wrong on the source project before it did. The [README](../README.md) is the short version.

## 1. The idea

The owner talks to one agent. That agent plans and coordinates but does not write product code. Workers build in their own sessions; fresh reviewers check them; the Orchestrator merges what passes into the integration branch (for example `dev`). The owner keeps direction, risk and anything public.

Everything that must survive lives in files or on GitHub. Context windows are treated as disposable.

## 2. Roles

| Role | Runs as | Job | Never |
|---|---|---|---|
| Owner | human | priorities, budgets, risk acceptance, release, anything public | reviews PRs into the integration branch |
| Orchestrator | strong model, standalone session | plans, briefs, dispatch, locks, merges, state files, owner questions | product code, merges to `main`, running as a cheaper model |
| Coder | standalone session, Sonnet unless the task needs Opus | one task, one draft PR, tests, verdict, knowledge note | merging, asking the owner, marking its PR ready |
| Planner | strong model, subagent or session | plan with phases, acceptance, risks, open questions with a recommendation | product code |
| Reviewer | by risk, fresh context | one wide review against the quality criteria | editing code, reading the author's conclusions first |
| Re-check (rare) | cheaper model, fresh context | checks only the fix delta when a fix changed the design | re-reviewing everything |
| Researcher | cheaper model, read-only | web and hands-on research with sources | editing repos |
| Starter | cheaper model, started once by the owner in auto mode | starts every Orchestrator and merge clerk on the lock holder's request (so the chain stays at depth 1), and the improver once a day | starting anything else, writing files, archiving |
| Merge clerk | cheaper model, started by the starter (auto mode) | full-check queue and lock, verdict check, ready and merge, "merged <sha>" to the coder, log line | deciding what merges, reviewing, editing code, starting sessions |
| Improver | strong model, one short run a day, started by the starter | usage and quality against the day before and the last 7 days, at most three proposals with evidence | changing anything, messaging children or the owner |
| Asker | cheaper model, low effort, one per topic | shows the owner the context, asks the question batch, relays the answers verbatim | deciding, interpreting, any other tool |

## 3. Sessions or subagents

Use a standalone session for anything that edits a repo, runs builds or tests, or takes longer than a few minutes. A session:

- keeps running when the Orchestrator hands over or crashes,
- has its own context budget and can start its own subagents,
- can be messaged, interrupted, resumed and archived on its own.

Use a subagent only for short, read-only jobs that return one answer: a plan, a review, a research question. Rules for subagents:

- Write the full output to a file (`reviews/`, `plans/`, `notes/`); the Orchestrator reads the verdict and the findings, not the whole transcript.
- None may be running at a handover. A subagent lives inside the Orchestrator's session and dies or blocks with it.
- Never resume a large subagent for a second round. Start a fresh one with only the findings and the delta.

Archive every child session as soon as its work is merged or handed over: check that its clone is clean and pushed, delete the clone, archive, log one line.

## 4. The pipeline

```text
idea (owner) -> inbox -> triage -> combine or research -> issue or epic box -> plan (planner) -> plan review (fresh reviewer)
  -> owner picks open questions -> brief -> coder session -> draft PR + tests
  -> one wide review -> fixes checked by the Orchestrator -> merge gate -> merge into dev
  -> acceptance on a real environment -> release PR dev -> main (owner merges)
```

Points where work stops for a decision: the owner's answer to plan questions, the review verdict, and the owner's merge to `main`.

The merge gate (`.orchestrator/quality/merge-gate.md`) is a closed list: full check, platform builds, targeted tests in a real environment, the one review. Anything not on it blocks nothing. A time box per PR (for example 2 hours) ends in a three-line question to the owner. On the source project, merges had grown into hours of extra test series, rehearsals and second reviews until the owner stopped every session; the closed list fixed it. Tests already red on the integration branch are listed in a baseline and do not block; new or changed tests in the real environment run first.

Issue shape that worked:

- An epic is an index: goal, table of bundles, one Follow-ups section. It stays short. Move history into comments.
- A bundle is what one coder builds in one PR. Each active bundle has 2 to 10 acceptance boxes.
- PRs stay under about 1,500 changed lines. Bigger work is stacked into PRs that can be tested one by one.
- Review leftovers (medium or low findings not fixed) go into the epic's Follow-ups section. A new issue only for a separate defect, a high finding, or with the owner's OK.

Acceptance before new features: merged work must run in a real environment the way the owner would use it before the next feature bundle starts. On the source project the first acceptance run found a resource leak that every test had missed.

## 5. Handover: when and how

When:

- at the size `CONTEXT_WARN_K` in `orch.conf` (absolute tokens: percent limits mislead on 1M windows). An earlier break buys little, because every fresh session pays its start of about 100k again. From `CONTEXT_STOP_K` on, the session does nothing but the handover,
- whenever the session gets confused, repeats itself or forgets rules,
- never wait until the window is nearly full. Long contexts measurably degrade model quality ("context rot", Chroma 2025).

How (details in `.orchestrator/ORCHESTRATOR.md`):

1. Start nothing new. Child sessions keep running.
2. Nothing may run inside the old session: no subagents, background jobs, watchers or reminders.
3. Rewrite `state.md` from real sources (lock files, session list) and carry its "Due" list over.
4. Write `handoffs/<date>/orchestrator-<hhmm>.md`.
5. Ask the starter to start the new session (`briefs/starter.md`); without one, start it yourself on the same strong model with the standard first prompt.
6. The new session writes its id into `orchestrator.lock`, tells every child its id, checks `state.md`, and archives the old session when it is idle.

What the new session reads: `rules.md`, `state.md`, today's log, the handoff file. That is usually 20 to 60k tokens instead of hundreds of thousands of old tool output.

Lessons from the source project:

- Two Orchestrators at once happened when an old session was re-prompted after a reset. The lock file prevents it: only the holder dispatches, merges or messages children.
- A background review job bound to the old session kept it alive. Long jobs must write to files or run in their own session.
- A cheaper model as Orchestrator was tried for two minutes and stopped by the owner. Coordination needs the strongest model; workers can be cheaper.

The sizes live in one place, `.orchestrator/orch.conf`, and every other text names the key. On the source project the number stood in about a dozen texts, and after each change some of them still held the old one. The value itself is the owner's choice per project and model: measure with `usage-report`, then change it with `orch conf set`.

## 6. The files

| File | Holds | Changes |
|---|---|---|
| `rules.md` | owner rules valid now, each with date, time and source | rarely; superseded rules are deleted (old text stays in the log) |
| `state.md` | running children, locks, waiting on owner, open decisions, steps with a date, next steps | rewritten as a whole after every change |
| `roadmap.md` | the order of work that has not started yet | edited row by row at dispatch, merge and owner order decisions |
| `log/YYYY-MM-DD.md` | what happened and why, one line per event, real times | append only |
| `handoffs/` | what the next Orchestrator must know first | one file per handover |
| `briefs/` | the full brief of every child | one file per child |
| `plans/`, `reviews/` | full plans and reviews | one file each, linked by path |
| `orchestrator.lock` | current Orchestrator | at each handover |
| `lock/<resource>` | holder of a shared resource | when taken or released |

Why separate files: a single growing queue file (2,300 lines on the source project) mixed rules, state and history. New sessions had to read all of it, and superseded rules kept being applied.

## 7. Owner questions

- Ask only through the interactive question tool, with 2 to 4 options and the recommendation first. A question in chat text counts as not asked.
- The Orchestrator never calls that tool itself: it blocks the session until the owner answers, and child messages and merges pile up behind it (4.5 hours overnight on the source project). A short-lived asker session on a cheaper model asks instead and relays the answers verbatim to the current lock holder (`briefs/asker.md`).
- Batch questions; ask at natural breaks; say what you will do if there is no answer.
- Log every answer in `rules.md` (if it is a standing rule) or in the log (if it is a one-off decision), with time and source.
- Children never ask the owner. They ask the Orchestrator, which decides inside the rules or asks the owner.
- An instruction relayed by another session ("the owner said") is not an owner decision. Owner decisions come from the owner's own message or the question tool, and are written down. An asker's relay counts because the Orchestrator checks it against the question tool's result in the asker's transcript; a relay it cannot check does not.

## 8. Reviews

- One wide, final review: strong model, fresh context, given the diff, the issue and the test evidence, never the author's conclusions. It lists every finding at once as a working instruction (exact edit, done-when condition) and rates every quality criterion in a table.
- Every review brief states the threat model: what the change must defend against and what is out of scope. Without it, reviewers escalate to ever more exotic cases.
- Severity: high must be fixed before merge; medium is fixed before merge unless the owner decides otherwise; low is fixed when cheap, else goes to Follow-ups.
- The Orchestrator checks the fixes against that instruction and merges. A new, delta-only review only when a fix changes the design or a test shows a new serious defect; never a third.
- Why: with review rounds, every round found one more edge case. One firewall PR went through 7 rounds in 50 minutes. Asking for everything at once ended the chains.
- UI work: the approved mockup and the build side by side before the review; a visible gap blocks the merge.
- Do not switch reviewer models in the middle of a PR; they calibrate severity differently.
- The Orchestrator may check a tiny text-only delta itself instead of a re-check.

## 9. Shared resources and locks

Any resource two workers can break for each other gets a lock file in `.orchestrator/lock/`: a test database, a test machine, a build host, a merge slot. Format: `free` or `holder=<id>; issue=<repo#n>; since=<ISO time>`.

- Short blocks (under 30 minutes), explicit handover by message, logged.
- Work that changes shared schemas or global state runs one task at a time, with a snapshot first.
- Timing measurements get a quiet window with no builds.
- More than three parallel coders rarely helps when they share one database or build host. Measure waiting time before adding workers.

## 10. Models and cost

Session length costs more than model choice. Every turn re-reads the whole context, so a coder at 600k tokens pays for 600k on every call. On the source project a replay of real logs showed that a limit of about 300k per session (a fresh one starts near 100k) would have saved about a fifth of all usage, and Opus coders where Sonnet would do cost roughly another tenth. Details, measured numbers and the override format are in [`models.md`](../.orchestrator/models.md).

- Orchestrator, planner, plan review: the strongest model.
- Coders: Sonnet by default; Opus for security, concurrency and hard design work, or after Sonnet failed twice.
- Final review by risk: Opus for security, architecture and large diffs, Sonnet for the rest.
- Re-checks, research, triage, reading logs: cheaper models.
- Never save on verification: live tests, design comparisons and the final review stay. Make them cheap to carry instead (results to files, one comparison image, short sessions).
- Spending unused budget before a weekly reset is the owner's call: the Orchestrator proposes it, with the remaining share and the reset time, and waits for a yes.
- Multi-agent setups use many times the tokens of a single chat (Anthropic measured about 15x for their research system). Log the cost of every archived session, keep a daily cost line in `state.md`, and agree with the owner what happens at 70 and 90 percent of the usage budget.

## 11. Safety rails

- The Orchestrator merges only into the integration branch. `main`, tags, releases, publishing, permission and settings changes, and anything public need the owner's OK first.
- No bypassing guards or hooks. When automation refuses an action, the Orchestrator may run it itself only if it is in scope, safe and bookkeeping-like (issue comments, boxes); otherwise it asks the owner.
- Secrets never go into files, briefs, logs or chat.
- Keep bot or app permissions as narrow as the work allows.
- Write two lists in `rules.md`: what needs the owner first, and what is allowed without asking. When a tool or safety layer refuses an action, the second list answers it instead of a new owner ping.
- Delegated authority (a session that may decide for the owner) only with a scope and an end date.
- No script, health check or scheduled job may start or resume agent sessions. On the source project a resume script started second copies of running coders.

## 12. Quality criteria grow with the project

`.orchestrator/quality/criteria.md` starts with generic criteria. The Orchestrator's first job is to research the project (stack, architecture, existing docs, CI, past bugs) and propose project-specific criteria to the owner. Afterwards it proposes changes when reviews keep finding the same kind of defect, when a criterion never finds anything, or when the project's risks change.

## 13. Pitfalls seen in practice

| Pitfall | Fix |
|---|---|
| Open-issue count goes up while lots of work merges | report closed, folded and new separately; close on met done criteria |
| Epics of 50 KB nobody can read | index-style epics, short bundle checklists |
| Every review spawns new issues | rolling Follow-ups section |
| Review rounds without end | one wide review listing everything, threat model in the brief, never a third review |
| state.md drifts from reality | rewrite it from lock files and the session list |
| Log times guessed instead of read | take every time from `date` |
| Coordination files only on one machine | `.orchestrator/` is its own private repository; `orch check` warns without a remote, and a handover stops |
| Usage budget exhausted mid-push | daily cost line, agreed thresholds |
| Agents act ahead of the owner (a tag pushed before agreement) | owner-gated actions list |
| rules.md grows back into a queue (64 KB in 8 days) | one line per rule, size cap, compaction at every handover, fold stable rules into docs |
| Versioning silently stops (a secret scan blocked every commit) | a failed commit blocks the handover; last push time in state.md |
| Docs describe an old process | fold stable rules into the docs weekly; pull before reading |
| Merges drown in extra checks | closed merge gate list, time box |
| Duplicate sessions after a restart | only the lock holder starts sessions; no auto-resume |
| The Orchestrator fills its context within an hour, mostly with merge bookkeeping (about 140 calls an hour) | a merge clerk on a cheap model runs the pipeline after review; Orchestrator calls fell to about 50 an hour |
| An uncapped test run fills memory and swap; the host thrashes, every agent's tools time out, the owner reboots | a hard memory cap with swap off for every heavy run, inside the check script |
| The handover chain hits the platform's depth limit about daily and the owner restarts it | a starter session at depth 0 starts every Orchestrator; coders ask the Orchestrator for successors |
| Coordination folder fills with run output (2 GB, 600 flat briefs) | notes/<child>/, briefs/<date>/, weekly retention |
| Limits change often and contradict each other | one rewritten "Current limits" block at the top of rules.md |
| A new Orchestrator breaks owner rules on day one (its start read of rules.md was cut off) | rules.md ends with a fixed last line; the start check confirms it was seen |
| Children cannot reach a new Orchestrator (a safety layer refuses an unverified session id) | children check the new id against `orchestrator.lock` |
| A coder's test suite runs during another's full check and fails timing tests | heavy runs take a lock (`lock/full-check`); briefs forbid suites while it is held |
| Wait loops that never end (a `pgrep` loop matched itself and ran for 2 days) | wait on a log line or exit file |
| Lock tools reject session ids as holders | holders are short lowercase child names |
| Children run past the context limit between wake-ups | wake up about hourly while coders run |
| A release blocked for hours by a full CI artifact quota | CI minutes and storage count as budget; retention times, cleanup before the quota |
| The session list cannot be read (9 title formats in 3 days, no state) | one short title format from `orch title` (project in the tags), renamed at every state change |
| The Orchestrator itself becomes the biggest cost (100 calls an hour, a full context every hour) | log lines in the same command as the action, children's verdict lines instead of full output, no polling loops, calls per hour reported at handover |
| After a switch to another account, sessions keep their history but cannot start children, and their ids are new | hand over before the switch; the owner starts a fresh starter after it (playbook section 8, "Around an account switch") |
| The board looks full of work that is nearly done | filler bundles of half-done issues in free slots, a daily hygiene task |
| Flaky tests are repaired one by one, each after it stopped somebody | the same test twice, or several in a week, is one bundle; no retry, sleep or raised limit as a repair |
| A red test is merged after a green rerun, and the cause named for it was a guess | a cause counts only when a test forced it; an unknown one names who looks for it and is settled before the next release |
| A step planned for tomorrow drops out of the handoffs (15 in a row did not carry it) | a "Due" list in state.md; a line leaves only when it is done or the owner drops it |
| Full checks turn red on things a fast check finds | the runner refuses to start without a green precheck of the same head |
| Rules in text do not hold under load | a mechanical guard for every rule that matters; a second break means a guard, not a louder sentence |
| After a reboot the first session runs without the safety layer and hands that on | check its permission mode before it starts anything |
| After an outage sessions stay dead and half runs count as results | start successors from the handoffs; a run that was cut off is "not proven" |
| An independent review record is replaced by the Orchestrator's own note | a record belongs to its reviewer; notes on a later delta get their own file |

## 14. Acceptance contracts and lean briefs

Every successful long agent run in the published reports decided "done" with checks a machine can run: a test suite, a JSON feature list, an evaluator that uses the product like a user. So each bundle starts with an acceptance contract in its plan: pass/fail lines, each with its proof, agreed before coding. The coder may tick a line only with its proof and never edits the lines.

Briefs give the goal, the contract, constraints and boundaries. The coder decides how. A manager agent without the code context tends to prescribe too much, and it wrongly assumes its children share its state, so children report their decisions back in their final message.

Every part of this kit encodes an assumption about what the model cannot do alone. Those assumptions go stale with new models. When a new model arrives, and monthly, the Orchestrator proposes one part to remove or simplify.

## 15. Published guidance this follows

All checked on 2026-12-08.

- Anthropic, [Effective harnesses for long-running agents](https://www.anthropic.com/engineering/effective-harnesses-for-long-running-agents) (Nov 2025): each new session reads a progress file and the git log, works on one feature at a time, and marks it done only after testing.
- Anthropic, [How we built our multi-agent research system](https://www.anthropic.com/engineering/multi-agent-research-system): orchestrator and workers, about 15x the tokens of chat; coding parallelises less well than research.
- Anthropic, [Effective context engineering for AI agents](https://www.anthropic.com/engineering/effective-context-engineering-for-ai-agents): notes outside the context window, subagents with clean contexts.
- Anthropic, [Harness design for long-running apps](https://www.anthropic.com/engineering/harness-design-long-running-apps) (Mar 2026): planner, generator and an evaluator that tests the running app; contracts that define done; remove harness parts that newer models no longer need.
- Cognition, [Don't build multi-agents](https://cognition.com/blog/dont-build-multi-agents) (Jun 2025): parallel agents make conflicting implicit decisions; the brief is all a worker knows.
- Cognition, [Multi-agents: what's actually working](https://cognition.com/blog/multi-agents-working) (Apr 2026): one agent writes, others add intelligence; clean-context review loops and manager/child delegation work, unstructured swarms do not.
- Chroma, [Context rot](https://www.trychroma.com/research/context-rot) (Jul 2025): quality drops as the input grows.
- Claude Code docs: [costs](https://code.claude.com/docs/en/costs), [prompt caching](https://code.claude.com/docs/en/prompt-caching), [subagents](https://code.claude.com/docs/en/sub-agents), [hooks](https://code.claude.com/docs/en/hooks), [settings](https://code.claude.com/docs/en/settings).

## 16. Moving an existing project

For projects that run the kit inside a product repository. The target is the layout in the [README](../README.md#-ways-to-use-this-kit): a workspace folder with the product clone and `.orchestrator/`, its own private repository, next to each other. Why: plans, costs and owner quotes do not belong in a product repository, a private memory can be committed at once and without PRs, and the product repository stays free of agent files.

Try it on a throwaway project first, then on one real one. Before you start:

- Hand over and stop all sessions. Note open worktrees and unpushed branches.
- Scan the folder and its history for secrets. The new repository takes the history along.
- Moving the product clone changes its path. Old Claude sessions belong to the old path, so start fresh from the handoff.

First make the workspace folder and clone the product repositories into it. Then bring the memory over, one of two ways.

**The folder is tracked in a private product repository.** Run this in a second, fresh clone of it:

```bash
git subtree split --prefix=.orchestrator -b orch-history   # only this folder, with its history
gh repo create <owner>/<repo>.orchestrator --private --disable-issues --disable-wiki
git push <url of the new repository> orch-history:main
git clone <url of the new repository> <workspace>/.orchestrator
```

Then remove `.orchestrator/` from the product repository in one normal PR. In the same PR remove what the kit added: its rules in `AGENTS.md` (the product's own rules stay) and its hooks in `.claude/settings.json`. `CLAUDE.md` stays as long as `AGENTS.md` does. The old files stay in the history: clean that before the repository ever becomes public.

**The folder is ignored in a public repository.** Move it into the workspace, run `git init -b main` in it, scan it for secrets, create the private repository as above and add it as a remote. The first `orch handover` at the end commits and pushes it. Then remove the kit's rules and the ignore line from the product repository.

**In both cases, clean the git hooks of every existing product clone.** The old `orch setup` pointed them at a folder that is gone now. Git then runs no hooks there and says nothing:

```bash
git config --get core.hooksPath     # only if it says .orchestrator/hooks:
git config --unset core.hooksPath
```

**In both cases, bring the tools up to date.** They still expect the old layout:

1. Take `workspace/`, `bin/`, `hooks/` and `tests/` from the kit. If you changed a tool, merge your changes in. Delete `hooks/claude-settings.example.json`; `workspace/.claude/settings.json` replaces it. Add the line `.DS_Store` to `.orchestrator/.gitignore`.
2. In `orch.conf`, add the four `CONTEXT_` lines, and `.git` and `workspace` to `ROOT_ALLOW`.
3. Copy what you wrote for the Orchestrator from the old `AGENTS.md` into `workspace/AGENTS.md`.
4. Run `orch setup`, `tests/run.sh`, `orch handover` and `orch check`.
5. The playbook, the briefs and `models.md` still describe the old layout. Give the Orchestrator the README prompt "Check the Orchestrator kit for ideas we do not have yet" for them.
