# State (updated YYYY-MM-DD HH:MM)

Rewrite this whole file after every start, merge, archive, lock change and owner decision. Locks from `lock/`, sessions from the session list, times from `date`. Nothing finished stays here: merges and archived children go to the log only.

setup: not done

## Orchestrator

- Session: (id), level (n-th Orchestrator), model, since (time). Lock: orchestrator.lock.
- Last commit and push of .orchestrator/: (time, ok or failing and why).
- Context at last check: (tokens).
- Lineage depth: (n of cap). Starter: (session id, its depth) or none. Merge clerk: (session id) or none.
- Scheduled tasks bound to this session: (wake-up, daily hygiene, reminders: id and schedule).

## Running children

| Name | Role | Model | Session | Task / issue | Branch | Since |
|------|------|-------|---------|--------------|--------|-------|

## Locks

- (resource: holder, since) or "all free"

## Waiting on the owner

- (asker name and session, question, asked at, recommendation)

## Open decisions

- (decision, options, who decides)

## Due

A step with a date: the second half of a rollout, the end of a trial, a check to make up. A line leaves only when it is done or the owner drops it.

- (date: step, where its details are)

## Acceptance items

- (merged work not yet proven in a real environment)

## Next steps (in order)

1. Setup checklist in README.md.
2. Then the next rows from `roadmap.md` (by #).

## Host

- Free disk: (GB at time). Minimum before heavy jobs: (GB).

## Cost

- Today: (sum of archived sessions, if known). Usage budget: (percent, if known).
