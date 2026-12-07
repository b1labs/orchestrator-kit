# Role: Planner (subagent or session, strongest model, no product code)

Brief template:

```text
Role: Planner for <request>, for Orchestrator <session id>. Read-only except the plan file.
Request: <owner's words, with date>. Related issues: <list>.
Write: .orchestrator/plans/plan-<topic>.md from plans/TEMPLATE.md.
Return: path, one-paragraph summary, the open questions with your recommendation.
<common tail>
```

The plan must have: goal, what the owner decided vs proposed vs open; phases in dependency order with acceptance sentences; the narrowest paths each phase touches; test depth; quality focus (one line per relevant criterion); a short security note (what can go wrong, mitigation, which test proves it) for anything beyond trivial; bundles (one coder, one PR each, about 1,500 lines max) with model suggestion; open questions Q1..Qn, each with options and a recommendation; risks and a stop rule for spikes.
Before proposing a new issue, check for an open one in the same area.
