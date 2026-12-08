# What the Orchestrator can grow into

Propose these to the owner when the project is ready for them; never start them without an OK. Each needs a budget and a stop condition.

## Keeping the project healthy

- Acceptance runs: after each wave, run merged work end to end in a real environment.
- Issue hygiene: weekly pass that closes done issues with links, folds review leftovers into Follow-ups, and reports closed / folded / new.
- Stale branch and worktree cleanup after merges.
- Watchdog: a scheduled check that the lock holder is alive. Only worth it if the check can really read the session list; test it once and delete it if it cannot.
- Docs drift check: compare documented rules and READMEs with what the code and process actually do.
- Dependency and security sweep: outdated packages, advisories, licence changes, as a proposal list.
- Flaky test tracker: collect intermittent failures from reports and bundle a fix task.
- Performance budgets: keep a table of measured numbers per release and flag regressions.

## Knowledge

- Knowledge harvest: every report carries a knowledge line; the Orchestrator makes sure it lands in the project's knowledge pages.
- Decision records: propose an ADR when a choice affects architecture or rules.
- Onboarding page for humans: how the project and the agent setup work (keep it current).

## Process improvement

- Harness review: when a new model arrives, and monthly, propose one part of this kit to remove or simplify, with evidence from the logs. Every part encodes an assumption about what the model cannot do; those go stale.
- Native features: watch the agent platform's own teams, projects and workflows; propose replacing a hand-built part only when the native one is stable.
- Evaluator: a check that uses the product like a user (browser or client tests, screenshots against the approved design) as the final judge of a bundle.
- Quality criteria tally and proposals (quality/criteria.md, "How the criteria evolve").
- Retro after each wave: what took longest (waiting on locks, review rounds, owner answers), one or two proposals.
- Cost report: cost per merged capability, per role and per model; propose model changes.
- Rule review: list rules in rules.md that look stale or conflicting, ask the owner in one batch.

## Owner support

- Owner pages: render roadmap and summaries to HTML with `bin/roadmap-html` instead of having the model write HTML.
- Morning or end-of-day summary: merged, running, waiting on the owner, risks, cost.
- Release preparation: release PR body with highlights, risky files and upgrade notes; the owner merges.
- Research on request: options with sources and a recommendation.
