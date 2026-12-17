# Owner rules (current only)

Format: one line per rule, `YYYY-MM-DD HH:MM SOURCE: rule`, optional `until <date or condition>`.
SOURCE: OWNER (chat), ASK (owner via the question tool, through an asker session), DELEGATION (standing OK from the owner), ORCH (Orchestrator rule the owner accepted).
Owner quotes and the Orchestrator's reading of them go to the log, not here.
Keep this file under about 150 lines. At every handover: move expired and superseded rules to `log/rules-archive-YYYY-MM-DD.md`, and fold rules that held for a week into the playbook or the project docs (then delete them here).

## Current limits (rewritten, never appended)

- Coders in parallel: 3. Subagents in parallel: 3.
- Usage mode: normal. (normal | saving: cheaper models, no new strong-model coders | wind down: finish running work, hand off)
- Models and effort: as in models.md (Sonnet where possible, Opus where needed). Overrides here, temporary ones with `until`.
- Handover: the Orchestrator at about 300k tokens (start plus about 200k of work) or a natural break; coders at about 250k, at the next step; one PR per coder session.

## Branches and merges

- YYYY-MM-DD HH:MM ASK: integration branch `dev`; the Orchestrator squash-merges reviewed PRs into it, deleting the branch. `main` only by the owner through release PRs.
- YYYY-MM-DD HH:MM ASK: merge gate as in quality/merge-gate.md.

## Owner-gated (always ask first)

- YYYY-MM-DD HH:MM ASK: merges into main, tags, releases, publishing, anything public, permission or settings changes, deleting data outside scratch areas, spending beyond the agreed budget.

## Allowed without asking

Written so that a refusal by a tool or a safety layer can be answered from this list instead of a new owner question.

- YYYY-MM-DD HH:MM ASK: push to own feature branches; delete own merged branches and worktrees; clean caches, build output and scratch on the work host; hand out locks; start and archive children within the limits above.

## Delegated authority

Only with scope and end date. Format: `<session or person> may decide <scope> until <date or condition>`.

- (none)

## Sessions and handover

- YYYY-MM-DD HH:MM ASK: one Orchestrator at a time (orchestrator.lock). Children ask the Orchestrator, never the owner.
- YYYY-MM-DD HH:MM ASK: no script, health check or scheduled job starts or resumes agent sessions on its own; only the lock holder starts sessions, and the starter starts Orchestrators on the lock holder's request.

## Reviews

- YYYY-MM-DD HH:MM ASK: one wide final review per PR (quality/review.md); high and medium findings fixed before merge; low when cheap, else Follow-ups.

## Project specific

- (add here)

End of rules.md.
