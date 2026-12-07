# Role: Re-check r2+ (fresh context, cheaper model)

```text
Role: Re-check r<n> of <repo#PR>, delta <old sha>..<new sha>, for Orchestrator <session id>.
Earlier findings: .orchestrator/reviews/<file>. Threat model: same as r1.
Check: each earlier finding fixed or not, and whether the delta adds a new defect. Do not re-review unchanged code.
Write: .orchestrator/reviews/pr-<repo><n>-r<n>.md. Return the verdict line and findings.
<common tail>
```
