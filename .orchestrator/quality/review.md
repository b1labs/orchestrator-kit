# Review rules

## Who reviews

- One wide, final review per PR or plan: a fresh context on the strongest model that did not write the change. A subagent of the authoring session does not count.
- The reviewer lists everything at once, as a working instruction: exact edits and the condition that shows each one is done. No drip of findings over several rounds.
- Docs-only or tiny text deltas: the Orchestrator may check them itself and log it.

## The brief

Repo, base and head commits, the issue and acceptance, test evidence, the threat model and out-of-scope list. Never the author's conclusions.

## Output (reviews/pr-<repo><n>.md)

```text
Verdict: approve | changes required | incomplete
Reviewed: <repo> <base>..<head>
Findings (worst first), each a working instruction:
  HIGH|MED|LOW <file>:<line> <defect> - <how it fails> - <exact edit> - <done when>
Quality: one row per criterion in quality/criteria.md: ok | could be better | bad | n/a
Checked: <what was read and run>
Not checked: <what was left out>
```

## Severity and what happens

| Severity | Meaning | Before merge | After merge |
|---|---|---|---|
| HIGH | breaks correctness, security or data, inside the threat model | must be fixed | never left open |
| MED | real defect with a concrete failure scenario | fixed (owner may decide otherwise) | only with an owner decision |
| LOW | style, small gaps, nice to have | fixed when cheap | epic Follow-ups section, no new issue |

A MED without a concrete failure scenario counts as LOW. A quality row `bad` blocks like a HIGH; `could be better` goes to Follow-ups.
Out-of-scope cases (beyond the threat model) are notes, not findings.

## The record

- A review record belongs to its reviewer and to the head they read. Nobody overwrites it, also not with a note about a later delta: that goes into a file of its own (`pr-<repo><n>-delta-<sha>.md`) that names the first record. On the source project the Orchestrator's own delta note replaced an independent security review. If the project builds a tool that writes verdicts, the tool refuses to replace a record of another reviewer.
- "Changes required" is cleared by a check of the fixes against the instruction, never by a new record in its place.

## After the review

- The Orchestrator checks the fixes against the instruction itself and merges. No second review.
- A new review (fresh, cheaper model, delta only, `briefs/recheck.md`) only when a fix changes the design or a test shows a new serious defect.
- Hard cap: never a third review of the same PR. With findings still open, the Orchestrator decides with a written threat model (logged) or asks the owner.
- A plain merge of the integration branch needs no new review; a resolved conflict is checked by the Orchestrator.
- Same reviewer model for all reviews of one PR.
