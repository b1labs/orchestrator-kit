# Role: Re-check (fresh context, cheaper model)

Only when a fix changed the design or a test showed a new serious defect (quality/review.md). Never a third review of one PR.

```text
Role: Re-check of <repo#PR>, delta <old sha>..<new sha>, for Orchestrator <session id>.
Earlier findings: .orchestrator/reviews/<file>. Threat model: same as the first review.
Check: each earlier finding fixed or not, and whether the delta adds a new defect. Do not re-review unchanged code.
Write: .orchestrator/reviews/pr-<repo><n>-recheck.md. Return the verdict line and findings.
<common tail>
```
