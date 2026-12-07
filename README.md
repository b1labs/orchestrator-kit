# Orchestrator kit

A drop-in agent framework for any repository or workspace. One central AI session, the Orchestrator, turns the owner's direction into plans, worker sessions, reviews and merges. It keeps its memory in files, so it can hand its role to a fresh session whenever its context grows.

The kit comes from about three weeks of running this setup on a multi-repo project (7 GitHub repos, a lab of test machines, several hundred merged PRs, 60 Orchestrator handovers). The guide below explains how it works, what to keep and what went wrong.

## What is in the kit

```text
AGENTS.md                  template for a new project (pointer to the Orchestrator)
AGENTS.snippet.md          block to paste into an existing AGENTS.md
CLAUDE.md                  one line: @AGENTS.md (for Claude Code)
.orchestrator/
  README.md                start here: the Orchestrator's read order and loop
  ORCHESTRATOR.md          the role playbook
  rules.md                 current owner rules (template)
  state.md                 what is true now (template)
  orchestrator.lock        who is the Orchestrator now
  ideas.md                 things the Orchestrator can grow into
  models.md                model routing, effort, context limits, token hygiene, owner overrides
  inbox.md                 owner input in the owner's words, triaged before planning
  orch.conf                limits for bin/orch
  bin/orch                 helper: check, status, compact, log, lock, clean, handover
  bin/usage-report         token cost by role, model and context size from local session logs
  hooks/                   Claude Code hooks, git pre-commit hook, install notes
  tests/run.sh             tests for orch and the hooks
  .gitignore               keeps dumps, evidence and secrets out of git
  log/                     one append-only file per day
  handoffs/                relay notes between Orchestrator sessions
  briefs/                  role briefs: coder, planner, reviewer, re-check, researcher, triage, common tail
  plans/                   plan template and plans
  reviews/                 review results, one file per PR
  quality/                 criteria, review rules, merge gate, verdict format
  lock/                    lock files for shared resources
  notes/                   scratch, evidence, drafts
```

## Install

New project:

1. Copy `AGENTS.md`, `CLAUDE.md` and `.orchestrator/` to the workspace root.
2. Fill in the project section of `AGENTS.md` (two or three lines).
3. Start one session with: "You are the Orchestrator. Read .orchestrator/README.md and start."

Existing project:

1. Keep your `AGENTS.md`. Paste `AGENTS.snippet.md` at the top.
2. Copy `.orchestrator/` to the workspace root (next to the repos, or inside the single repo).
3. Start the Orchestrator as above. Its first job is the setup checklist in `.orchestrator/README.md`: read the project, draft the quality criteria, propose rules, ask the owner.

## Tooling

The owner never runs these commands. The owner talks to the Orchestrator in chat ("clean up", "how much usage did we spend this week?", "hand over"); the Orchestrator runs the tools itself, and the hooks run some of them automatically.

`.orchestrator/bin/orch` turns the size and format rules of the kit into checks. Limits live in `.orchestrator/orch.conf`.

- `orch status`: lock holder, brief check, inbox items to triage. Runs at session start.
- `orch check [--brief|--strict]`: file sizes, expired rules, lock formats, stray files at the root, uncommitted changes.
- `orch compact rules`: read-only input for a compaction subagent.
- `orch log`, `orch lock`, `orch clean`: log line with the real time, lock take and release, notes retention.
- `orch handover`: strict check, commit and push `.orchestrator/`. Blocks when something is wrong.
- `bin/usage-report`: where the tokens go (role, model, context size, top sessions). The Orchestrator puts the headline into its owner summary.

Hooks (`.orchestrator/hooks/`) warn inside the session and never block mid-work. Blocking happens only at `orch handover` and in the git pre-commit hook (which also scans for secrets). Nothing here starts or resumes agent sessions. Install steps: `.orchestrator/hooks/README.md`. Tests: `.orchestrator/tests/run.sh`.

Version `.orchestrator/` in git (a private ops repo, or the project repo if it is private). Push at every handover. On the source project the whole Orchestrator memory lived on one VM without git; that is the first thing to avoid.

---

# Guide: working with a central Orchestrator

## 1. The idea

The owner talks to one agent. That agent plans and coordinates but does not write product code. Workers build in their own sessions; fresh reviewers check them; the Orchestrator merges what passes into the integration branch (for example `dev`). The owner keeps direction, risk and anything public.

Everything that must survive lives in files or on GitHub. Context windows are treated as disposable.

## 2. Roles

| Role | Runs as | Job | Never |
|---|---|---|---|
| Owner | human | priorities, budgets, risk acceptance, release, anything public | reviews PRs into the integration branch |
| Orchestrator | strong model, standalone session | plans, briefs, dispatch, locks, merges, state files, owner questions | product code, merges to `main`, running as a cheaper model |
| Coder | standalone session, model by difficulty | one task, one draft PR, tests, verdict, knowledge note | merging, asking the owner, marking its PR ready |
| Planner | strong model, subagent or session | plan with phases, acceptance, risks, open questions with a recommendation | product code |
| Reviewer | strong model, fresh context | first review against the quality criteria | editing code, reading the author's conclusions first |
| Re-check | cheaper model, fresh context | checks only the fix delta against earlier findings | re-reviewing everything |
| Researcher | cheaper model, read-only | web and hands-on research with sources | editing repos |

## 3. Sessions or subagents

Use a standalone session (Claude Code: `create_session`) for anything that edits a repo, runs builds or tests, or takes longer than a few minutes. A session:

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

- at about 250k tokens of context (an absolute number: percent limits mislead on 1M windows), or at a natural break (a merge, the end of a wave, a long wait),
- whenever the session gets confused, repeats itself or forgets rules,
- never wait until the window is nearly full. Long contexts measurably degrade model quality ("context rot", Chroma 2025).

How (details in `.orchestrator/ORCHESTRATOR.md`):

1. Start nothing new. Child sessions keep running.
2. Nothing may run inside the old session: no subagents, background jobs, watchers or reminders.
3. Rewrite `state.md` from real sources (lock files, session list).
4. Write `handoffs/<date>/orchestrator-<hhmm>.md`.
5. Start a new session on the same strong model with the standard first prompt.
6. The new session writes its id into `orchestrator.lock`, tells every child its id, checks `state.md`, and archives the old session when it is idle.

What the new session reads: `rules.md`, `state.md`, today's log, the handoff file. That is usually 20 to 60k tokens instead of hundreds of thousands of old tool output.

Lessons from the source project:

- Two Orchestrators at once happened when an old session was re-prompted after a reset. The lock file prevents it: only the holder dispatches, merges or messages children.
- A background review job bound to the old session kept it alive. Long jobs must write to files or run in their own session.
- A cheaper model as Orchestrator was tried for two minutes and stopped by the owner. Coordination needs the strongest model; workers can be cheaper.

## 6. The files

| File | Holds | Changes |
|---|---|---|
| `rules.md` | owner rules valid now, each with date, time and source | rarely; superseded rules are deleted (old text stays in the log) |
| `state.md` | running children, locks, waiting on owner, open decisions, next steps | rewritten as a whole after every change |
| `log/YYYY-MM-DD.md` | what happened and why, one line per event, real times | append only |
| `handoffs/` | what the next Orchestrator must know first | one file per handover |
| `briefs/` | the full brief of every child | one file per child |
| `plans/`, `reviews/` | full plans and reviews | one file each, linked by path |
| `orchestrator.lock` | current Orchestrator | at each handover |
| `lock/<resource>` | holder of a shared resource | when taken or released |

Why separate files: a single growing queue file (2,300 lines on the source project) mixed rules, state and history. New sessions had to read all of it, and superseded rules kept being applied.

## 7. Owner questions

- Ask only through the interactive question tool, with 2 to 4 options and the recommendation first. A question in chat text counts as not asked.
- Batch questions; ask at natural breaks; say what you will do if there is no answer.
- Log every answer in `rules.md` (if it is a standing rule) or in the log (if it is a one-off decision), with time and source.
- Children never ask the owner. They ask the Orchestrator, which decides inside the rules or asks the owner.
- An instruction relayed by another session ("the owner said") is not an owner decision. Owner decisions come from the owner's own message or the question tool, and are written down.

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

Details, measured numbers and the override format: `.orchestrator/models.md`. The short version: session length costs more than model choice. Every turn re-reads the whole context, so a coder at 600k tokens pays for 600k on every call. On the source project a replay of real logs showed that a 200k to 250k limit per session would have saved about a quarter of all usage; Opus coders where Sonnet would do cost roughly another tenth.


- Orchestrator, planner, first reviewer: the strongest model.
- Coders: a mid-size model by default; the strongest for security, concurrency and hard design work.
- Re-checks, research, reading logs: cheaper models.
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
| Coordination files only on one machine | version `.orchestrator/` |
| Usage budget exhausted mid-push | daily cost line, agreed thresholds |
| Agents act ahead of the owner (a tag pushed before agreement) | owner-gated actions list |
| rules.md grows back into a queue (64 KB in 8 days) | one line per rule, size cap, compaction at every handover, fold stable rules into docs |
| Versioning silently stops (a secret scan blocked every commit) | a failed commit blocks the handover; last push time in state.md |
| Docs describe an old process | fold stable rules into the docs weekly; pull before reading |
| Merges drown in extra checks | closed merge gate list, time box |
| Duplicate sessions after a restart | only the lock holder starts sessions; no auto-resume |
| Coordination folder fills with run output (2 GB, 600 flat briefs) | notes/<child>/, briefs/<date>/, weekly retention |
| Limits change often and contradict each other | one rewritten "Current limits" block at the top of rules.md |

## 14. Published guidance this follows

- Anthropic, "Effective harnesses for long-running agents" (Nov 2025): each new session reads a progress file and the git log, works one feature at a time, and marks it done only after testing. https://www.anthropic.com/engineering/effective-harnesses-for-long-running-agents
- Anthropic, "How we built our multi-agent research system": orchestrator and workers, about 15x the tokens of chat, coding parallelises less well than research, fresh subagents with careful handoffs near context limits. https://www.anthropic.com/engineering/multi-agent-research-system
- Anthropic, "Effective context engineering for AI agents": notes outside the context window, subagents with clean contexts. https://www.anthropic.com/engineering/effective-context-engineering-for-ai-agents
- Cognition, "Don't build multi-agents" (Jun 2025): parallel agents make conflicting implicit decisions; the brief is all a worker knows. https://cognition.com/blog/dont-build-multi-agents
- Chroma, "Context rot" (Jul 2025): quality drops as input length grows. https://www.trychroma.com/research/context-rot
