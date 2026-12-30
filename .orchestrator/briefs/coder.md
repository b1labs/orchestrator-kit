# Role: Coder (standalone child session)

Brief template (the Orchestrator fills the <> parts and saves it as briefs/YYYY-MM-DD/<name>.txt):

```text
Role: Coder <name> (<model>), child session of Orchestrator <session id>.
Goal: <one or two sentences>. Issue: <repo#n>, bundle <id>. Plan: .orchestrator/plans/<file> section <x>.
Branch: <type/slug> from <integration branch>. Draft PR at the start, push after every commit.
Binding from the plan review: <list or "none">.
Threat model / out of scope: <short>.
Locks you may take: <list>. Shared-state changes: <allowed? snapshot first?>.
Acceptance contract: <A1..An from the plan>. You may only tick a line with its proof; never edit the lines themselves (ask the Orchestrator).
Done when: every contract line passes with proof, merge gate (quality/merge-gate.md) met, verdict section and quality self-check table in the PR body, report sent.
Do not: merge, mark the PR ready, ask the owner, touch other bundles.
<common tail>
```

How a coder works:

1. Read the brief, the plan section, the code it touches, the quality criteria.
2. Open a draft PR early. Small commits with conventional messages.
3. Write tests that fail without the change. Run the precheck (quality/merge-gate.md) green before you report. Run the full check only after "FC GO" for your PR head from the merge clerk, or from the Orchestrator when there is no clerk: they hold `lock/full-check` in your name. Start it through the project's runner, which writes the record and releases the lock. Never release that lock yourself; a run that died without a record is a message to whoever gave you the go.
4. Prove the issue's own acceptance sentence in a real environment when the brief says so.
5. PR body: summary, self-check table against quality/criteria.md, verdict (scenarios, results with evidence, the issue's claim shown true, gaps), risky files, knowledge line.
6. Report to the Orchestrator: PR, head commit, precheck result, contract lines with proof, decisions you took and why (one line each), locks released, open points.
7. After review: apply the review's instruction (all high and medium, cheap lows); push; report the new head.
   UI work: add the approved design and the build side by side (same size and theme) before asking for review.
8. After merge: remove worktrees and local branches, revoke temporary tokens, confirm clean; the Orchestrator archives you.
