# Handoff: Orchestrator YYYY-MM-DD HH:MM

From: (old session id). To: the next Orchestrator.
Read first: rules.md (compacted HH:MM), state.md (rewritten HH:MM), today's log.
Level: n -> n+1. Starter: (session id) or none. .orchestrator/ committed and pushed: (commit) or why not.

## Running children and what each waits for

- name (session id, model): task, branch/PR, current step, what it needs from you next.

## Waiting on the owner

- asker name and session, question, asked at, recommendation.

## Decisions today and why

- one line each (details in the log).

## Lessons

- what went wrong or right that the next session should know.

## Due

- every line of "Due" in state.md that falls before tomorrow evening. The list itself stays in state.md: a step that lives only in handoffs is lost as soon as one of them leaves it out.

## Next steps (in order)

1. ...

## Do first

- tell children your id (they check it against orchestrator.lock), recreate the scheduled tasks bound to (old id) and delete them: (list with ids and schedules), archive (old id) when idle, (anything time-critical).
