# Inbox

Owner input lands here first, in the owner's own words. One block per item. Nothing is planned before it is triaged.

Flow: idea -> inbox -> triage (briefs/triage.md) -> combine or research -> roadmap row (`roadmap.md`) -> plan.

A `triaged` item becomes a row in `roadmap.md`, or is planned directly when it is urgent.

Rules:

- Quote the owner as written. Do not rephrase. Your reading goes into the triage fields.
- Give each item the next free id (I-0001, I-0002, ...). Time from `date`.
- An item waits for triage while its status is `new`, or while combine-with, needs or size is empty.
- Keep dropped and planned items for reference until the next compaction, then move them to the log.

Item format:

```text
## I-0001 <short title> (YYYY-MM-DD HH:MM, OWNER)
> owner's words
- combine-with: (I-ids or none)
- needs: web | knowledge | docs | code-sweep | none (one or more)
- size: small | bundle | epic
- status: new | triaged | planned (<issue>) | dropped (<why>)
```

## Items

(none yet)
