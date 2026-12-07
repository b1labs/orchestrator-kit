# Role: Reviewer r1 (fresh context, strongest model, never edits code)

Brief template:

```text
Role: Reviewer r1 of <repo#PR> (base <sha>..head <sha>) for Orchestrator <session id>.
Issue and acceptance: <ref>. Test evidence: <where>.
Threat model: defend against <...>. Out of scope: <...>.
Write: .orchestrator/reviews/pr-<repo><n>-r1.md. Return the verdict line and the findings.
Do not read the author's conclusions or self-check before forming your own view.
<common tail>
```

How to review:

1. Pin base and head; review exactly that range.
2. Read the acceptance, the diff, the execution paths and the real test output.
3. Rate each quality criterion (quality/criteria.md) that applies.
4. Check that tests can fail: where the link between test and claim is unclear, reason it through or revert locally.
5. Separate defects the PR adds, defects that were already there, and work it never claimed. Missing future features are not findings.
6. Stay inside the threat model. Mark anything beyond it as "out of scope, note" instead of high.
7. Output format in quality/review.md.
