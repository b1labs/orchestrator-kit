# Owner rules (current only)

Newest first inside each topic. Format: `YYYY-MM-DD HH:MM SOURCE: rule`.
SOURCE: OWNER (chat), ASK (owner via question tool), DELEGATION (standing OK from the owner), ORCH (Orchestrator rule the owner accepted).
Superseded rules are deleted here; their text stays in the log.

## Branches and merges
- YYYY-MM-DD HH:MM ASK: integration branch `dev`; the Orchestrator squash-merges reviewed PRs into it. `main` only by the owner through release PRs.

## Models and limits
- YYYY-MM-DD HH:MM ASK: Orchestrator, planner and first reviewer on the strongest model; coders on a mid-size model by default, strongest for security and concurrency; re-checks and research on cheaper models.
- YYYY-MM-DD HH:MM ASK: at most 3 coder sessions in parallel.
- YYYY-MM-DD HH:MM ASK: usage budget: at 70 percent no new strong-model coders; at 90 percent finish running work and hand off.

## Owner-gated actions
- YYYY-MM-DD HH:MM ASK: always ask first for: merges into main, tags, releases, publishing, anything public, permission or settings changes, deleting data outside scratch areas.

## Sessions and handover
- YYYY-MM-DD HH:MM ASK: Orchestrator hands over at about 40 to 50 percent context or at a natural break; coders at about 60 percent.
- YYYY-MM-DD HH:MM ASK: one Orchestrator at a time (orchestrator.lock). Children ask the Orchestrator, never the owner.

## Reviews
- YYYY-MM-DD HH:MM ASK: high and medium findings fixed before merge; low when cheap, else Follow-ups. Round cap 3.

## Project specific
- (add here)
