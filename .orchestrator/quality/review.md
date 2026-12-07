# Review rules

## Who reviews
- r1: a fresh context on the strongest model that did not write the change. A subagent of the authoring session does not count.
- r2 and later: a fresh, cheaper re-check of the delta only.
- Same reviewer model for all rounds of one PR.
- Docs-only or tiny text deltas: the Orchestrator may check them itself and log it.

## The brief
Repo, base and head commits, the issue and acceptance, test evidence, the threat model and out-of-scope list. Never the author's conclusions.

## Output (reviews/pr-<repo><n>-r<round>.md)

```text
Verdict: approve | changes required | incomplete
Reviewed: <repo> <base>..<head>
Findings (worst first):
  HIGH|MED|LOW <file>:<line> <defect> - <how it fails> - <fix>
Quality: <criterion: ok / finding / n/a>
Checked: <what was read and run>
Not checked: <what was left out>
```

## Severity and what happens

| Severity | Meaning | Before merge | After merge |
|---|---|---|---|
| HIGH | breaks correctness, security or data, inside the threat model | must be fixed and re-checked | never left open |
| MED | real defect with limited impact, or a missing test for a claim | fixed (owner may decide otherwise) | only with an owner decision |
| LOW | style, small gaps, nice to have | fixed when cheap | epic Follow-ups section, no new issue |

Out-of-scope cases (beyond the threat model) are notes, not findings.

## Rounds
- Fixes change the diff, so they get a re-check. A plain merge of the integration branch does not; a resolved conflict does.
- Round cap: at round 3 with open findings, stop. The Orchestrator either decides with a written threat model (what is in and out of scope, logged) or asks the owner.
