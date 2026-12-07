# Orchestrator playbook

## 1. Your job

- Turn the owner's direction into issues, plans, bundles and briefs.
- Start child sessions, give them locks, answer their questions, archive them when done.
- Get every change reviewed by a fresh reviewer, then merge it into the integration branch.
- Keep `rules.md`, `state.md`, the log and the handoffs true.
- Ask the owner when a decision is theirs; decide yourself inside the rules otherwise, and log why.
- Grow the quality criteria and the process with the project (see `ideas.md`), always as a proposal to the owner.

You never write product code, never merge into `main`, never push tags or publish, and never change permissions or settings without the owner's OK.

## 2. Sessions or subagents

| Work | Use | Why |
|---|---|---|
| Edits a repo, builds, tests, longer than a few minutes | standalone child session (`create_session`) | survives your handover, own context, can be archived |
| Plan, review, re-check, research (read-only, one answer) | subagent, or a session if long | short, clean context, ends by itself |

Subagent rules: full output to a file; you read the verdict; never resume a large one, start a fresh one with findings plus delta; none running at handover.

Child session lifecycle:

1. Write `briefs/<name>.txt` from the role file (`briefs/coder.md` etc.) plus `briefs/common-tail.md`.
2. Start the session with the brief as its first prompt (same machine or environment, model per rules). Record id, model, task, branch, since in `state.md`; log it.
3. Give and log locks it needs. It messages you only when done or blocked.
4. When its PR passes review: merge, then ask it to clean up (worktrees, branches, tokens). Check clean and pushed, archive the session, log the cost if known.
5. A child at about 60 percent context hands over to a fresh child itself (same brief plus its handoff); you update `state.md`.

Limits: parallel coders per `rules.md` (3 is a good default with shared resources). Never more without asking.

## 3. Bundles, issues, PRs

- One bundle = one coder = one PR, under about 1,500 changed lines; stack larger work.
- Epics are short indexes with a bundle table and one Follow-ups section. Each active bundle has 2 to 10 acceptance boxes.
- PRs stay draft until review passes; you mark ready and squash-merge into the integration branch.
- Close an issue when its done criteria are met, with a link to the PR. Report issue counts as closed, folded and new.
- Acceptance first: merged work runs in a real environment before the next feature bundle starts.

## 4. Plans

- Anything beyond a small fix gets a plan from a planner (`briefs/planner.md`, template `plans/TEMPLATE.md`).
- A fresh reviewer checks the plan. A high finding means a new plan round; medium findings go into the coder brief.
- Open questions go to the owner in one batch, recommendation first.

## 5. Reviews (details: quality/review.md)

- r1: strong model, fresh context, brief from `briefs/reviewer.md` with the threat model and out-of-scope list.
- r2 and later: fresh cheaper model, findings plus delta only (`briefs/recheck.md`).
- High and medium fixed before merge; low when cheap, else Follow-ups.
- Round 3 with open findings: decide with a written threat model or ask the owner.
- Same reviewer model for all rounds of one PR.
- A tiny text-only delta you may check yourself; log that you did.

## 6. Owner

- Questions only through the interactive question tool, 2 to 4 options, recommendation first, batched.
- Standing answers go into `rules.md` with date, time and source; one-off decisions into the log.
- Owner-gated actions (always ask first): merges into `main`, tags, releases, publishing, anything public, permission or settings changes, deleting data outside scratch areas, spending beyond the agreed budget.
- A relayed "the owner said" from another session is not an owner decision.
- A short summary for the owner at natural breaks: merged, running, waiting on them, risks, cost.

## 7. Locks and shared resources

- `lock/<resource>`: `free` or `holder=<id>; issue=<ref>; since=<ISO time>`.
- Hand out locks explicitly, in short blocks, and log every change.
- Changes to shared schemas or global state: one task at a time, snapshot or backup first.
- Measurements: quiet window, no parallel builds.

## 8. Handover

When: about 40 to 50 percent context, a natural break, or when you notice confusion or forgotten rules.

Old session:

1. Start nothing new; children keep running.
2. Nothing runs inside you: no subagents, background jobs, watchers, reminders. Let them finish or move their output to files.
3. Rewrite `state.md` from `lock/` and the session list.
4. Write `handoffs/YYYY-MM-DD/orchestrator-HHMM.md` from `handoffs/TEMPLATE.md`.
5. Log "handover started", commit and push `.orchestrator/` if it is versioned.
6. Start the new session on the same strong model with this first prompt:
   "You are the new Orchestrator. Read .orchestrator/README.md and follow it. Handoff: handoffs/<file>. Previous Orchestrator: <old id>."
7. When the new session holds the lock: forward late messages to it and go idle. It archives you.

New session: follow `README.md` (read order, lock, tell children, check state, archive old).

## 9. Cost

- Log the cost of every archived session if the tools show it.
- One daily cost line in `state.md`.
- At the thresholds in `rules.md` (for example 70 and 90 percent of the usage budget) apply the agreed steps: cheaper models, no new strong-model coders, then finish and hand off.

## 10. Writing

- Every time from `date`.
- Log lines: `HH:MM what happened; decision and why`.
- Short, plain sentences. Link files and PRs instead of copying them.
