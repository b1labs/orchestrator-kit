# Models, effort and token budget

Default policy: the cheapest model that does the job at the needed quality. Sonnet where possible, Opus where needed. Owner rules in `rules.md` override every line here (see "Overrides").

Prices are relative (official pricing, 5.5 models, checked 2026-12-08, <https://platform.claude.com/docs/en/about-claude/pricing>): Opus costs 2x Sonnet per token. Cache reads cost 0.05x of normal input, a 1 hour cache write 2x, output 5x. In a long agent session most of the cost is re-reading the context on every turn, so **session length matters more than the model**.

## Routing

| Role | Default | Effort | Escalate to Opus when |
|---|---|---|---|
| Orchestrator | Opus | medium | always Opus (coordination needs the strongest model) |
| Planner | Opus | medium | default; Sonnet for small, single-area plans |
| Plan review | Opus | medium | default |
| Final code review | Sonnet | medium | security, auth, concurrency, data migration, public API, architecture, or a diff over ~500 lines |
| Re-check (rare) | Sonnet | low | never; same reviewer model as the first review if that was Opus |
| Coder | Sonnet | medium | security, concurrency, cross-cutting design, or Sonnet failed twice on the same task (log why) |
| Analyst (stalled PR) | Opus | medium | default |
| Executor | Sonnet | medium | same rule as the coder |
| UX audit or design check on a running app | Sonnet drives the app and saves cropped screenshots at scale 1 | medium | Opus judges only the saved shots, in a fresh short session; every screenshot stays in the context, and an Opus UX audit on the source project reached 381k and 16 USD in about 35 minutes |
| Triage, research, reading logs and docs | Sonnet or Haiku | low | evaluation that a decision depends on: Opus checks the result |
| Asker (owner questions) | Sonnet | low | never |
| Starter (starts Orchestrators) | Sonnet | low | never |
| Merge clerk (merge pipeline after review) | Sonnet | medium | never |
| Improver (daily usage and process check, proposals only) | Opus | medium | never; the script does the counting, the model only judges |
| Built-in search subagents (Explore and similar) | Sonnet or Haiku | low | never; they must not inherit Opus |

Notes:

- Subagents inherit the parent's model unless told otherwise. An Opus Orchestrator therefore starts Opus subagents by default. Set the model per call, define the subagents with a `model:` field, or set `CLAUDE_CODE_SUBAGENT_MODEL` (<https://code.claude.com/docs/en/sub-agents>).
- An escalation is a new session (or a handoff) on the stronger model, not a model switch inside a session: every switch starts a cold cache (<https://code.claude.com/docs/en/prompt-caching>).
- Optional, experimental: a Sonnet coder with an Opus advisor (`/advisor opus`, <https://code.claude.com/docs/en/advisor>) instead of an Opus coder. Try it on one bundle and compare before making it a rule.
- Keep effort per session fixed. `high` and above only with an owner rule.

## Context limits (absolute tokens, not percent)

Percent limits mislead on large windows: 50 percent of a 1M window is 500k tokens per turn.

A session does not start empty. System prompt, tools and CLAUDE.md come to about 60k tokens before the first word; reading the brief, rules, handoff and docs adds another 30 to 40k. So a fresh session works from about 100k. The sizes are keys in `orch.conf`, in thousands of tokens; `orch conf` prints them (ORCHESTRATOR.md, Handover):

| Session | Hand over or end at |
|---|---|
| Orchestrator | `CONTEXT_WARN_K`; from `CONTEXT_STOP_K` on only the handover steps. Start target: `CONTEXT_START_K` |
| Coder, executor | `CONTEXT_WARN_K`, at the next step; one PR per session, the session ends at merge |
| Starter, merge clerk | `CONTEXT_HELPER_K` |
| Improver | ends with its report, at the latest at `CONTEXT_HELPER_K` |
| Reviewer, planner, analyst | one result per session; no second task |

On the source project coders ran to 650k to 960k. A replay of their real token logs, with a 100k start for every fresh session and the handover cost included, showed savings of about 18 to 19 percent for limits between 250k and 300k, and less above that (14 percent at 400k). Lower limits do not save more, because each handover pays the start again. That replay used older models. Measure again with `usage-report` before you ask the owner for another value.

Keep the start small: every token in CLAUDE.md, AGENTS.md, rules.md and the brief is paid again on every turn of every session. A rules.md of 64 KB is about 16k tokens in each of them.

Long waits (a full check, a lock, an owner answer): when a large session would sit idle for more than about 30 minutes, write a handoff and end it. After the cache expires, the next turn rewrites the whole context at 2x.

## Never save on verification

Live tests in a real environment, design comparisons (approved mockup next to the build) and the final review are where quality comes from. They are not cut to save tokens. Make them cheap to carry instead: test output goes to a file and only the result enters the context; a comparison is one side-by-side image at scale 1, looked at once, with the verdict written down; a long verification run happens in its own short session, not at the end of a 500k one.

## Token hygiene (for every brief)

- Quiet builds and tests: errors and the summary only (`-q`, `| tail -n 80`, a log file plus `grep`). Full logs go to `notes/<name>/`, not into the context.
- Read line ranges and `grep` hits, not whole files. Review the diff, not the repo.
- Screenshots: only when they prove something, at scale 1, cropped to the area. Every image stays in the context for all later turns.
- Briefs link plans and files instead of copying them. Subagents return a path and a summary of at most about 2,000 tokens.
- No polling loops; wait on events or end the session.

## Overrides

The owner can change any of this at any time. Write it in `rules.md` as one line, newest wins:

```text
2026-12-10 09:00 OWNER: all coders on Opus until 2026-12-12 (release week).
2026-12-10 09:05 OWNER: reviews of <area> always Opus.
2026-12-11 18:00 OWNER: usage mode saving until reset (Sonnet everywhere except the Orchestrator).
```

Rules:

- A temporary rule carries `until <date or condition>`. `orch check` reports expired ones; the Orchestrator removes them at the next handover and logs it.
- A permanent change to the routing table is folded into this file after about a week and deleted from `rules.md`.
- The Orchestrator asks before an Opus coder only if `rules.md` says so; otherwise it decides by the table and logs the reason in one line.

## Measuring

- `bin/usage-report` reads the local Claude Code session logs (and Codex logs, tokens only) and prints cost and tokens by day, hour, role and session, Orchestrator lifetimes, and merges per hour and cost per merge (`--repos`, from GitHub). `report --compare` adds the previous window and findings; `--json` is the stable form the improver reads. Each API request counts once, also when a transcript exists twice.
- Log the cost of each archived session when the tools show it.
