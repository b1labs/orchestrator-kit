# Log

One file per day: `YYYY-MM-DD.md`, append only. Never edit old lines; add a correction line instead.

Format, one line per event, time from `date`:

```text
- HH:MM <event>; <decision and why, if any>
```

Examples:

```text
- 09:14 Started coder f2 (session <id>, mid-size model, briefs/2026-12-01/f2.txt, issue #12, branch feat/x).
- 10:02 Review #34 CHANGES (1 HIGH, 2 MED); reviews/pr-34.md; to f2.
- 10:40 Merged #34 into dev (abc1234); fixes checked against the review instruction. f2 cleaned up and archived (cost ~6 USD).
- 11:05 OWNER (ASK): budget 100 ms p95 for form open; rule added to rules.md.
- 12:30 Handover started; handoffs/2026-12-01/orchestrator-1230.md.
```
