# Quality criteria

Status: GENERIC STARTER. The Orchestrator replaces this with project-specific criteria during setup (README.md, setup checklist) and proposes changes over time. Each criterion needs a concrete check a reviewer can apply.

| # | Criterion | Check |
|---|-----------|-------|
| 1 | Correctness | The change does what the issue says; edge cases and error paths are handled |
| 2 | Tests prove the claim | Each acceptance line has a test that fails without the change; the issue's own sentence is shown true |
| 3 | Security and privacy | No injection from input, no secrets or personal data in code, logs or fixtures, permissions checked where needed, threat model for security-relevant work |
| 4 | Simplicity | The smallest change that solves it; no speculative features |
| 5 | No duplication | Existing helpers, builders and base classes are reused or extended, not copied |
| 6 | Consistency | Looks and behaves like the rest of the codebase: naming, structure, error handling, UI |
| 7 | Readability | Clear names, small functions, comments say why |
| 8 | Performance | No obvious waste on hot paths; measured against budgets where the project has them |
| 9 | Errors and logs | Failures handled and logged with context; users see a clear message |
| 10 | Docs | Public APIs documented; user docs and decisions updated with the change |
| 11 | Dependencies | New dependencies checked: maintained, latest stable, no known advisories, licence fits |
| 12 | Operability | Config, migrations and rollback considered where relevant |
| 13 | Matches the design | UI: approved mockup and build side by side, same size and theme; a visible gap is a defect, not polish |

## Project-specific criteria

(Orchestrator: add after researching the project: language and framework rules, architecture layers, data rules, platform constraints, budgets.)

## How the criteria evolve

- The Orchestrator keeps a tally in the log of which criteria reviews actually find defects under.
- Every few weeks (or when asked) it proposes to the owner: new criteria for repeated defect kinds, sharper checks for vague ones, removal of ones that never find anything.
- Accepted changes are recorded in rules.md (date, source) and here.
