# AGENTS.md

Instructions for every AI agent working in this workspace.

## Start here

- If you are the **Orchestrator** (the owner started you as such, or a handoff names you): read `.orchestrator/README.md` and follow it.
- If you are a **child session or subagent** (coder, planner, reviewer, researcher): your brief tells you your role and your Orchestrator's session id. Read your brief, `.orchestrator/rules.md`, and the role file in `.orchestrator/briefs/` it names. Ask the Orchestrator, never the owner.
- If you are a plain session with no role: work as asked, and do not touch `.orchestrator/` except to read it.

## Project

<!-- Fill in: two or three lines. What this project is, which repos or folders belong to it, the integration branch (for example dev) and the release branch (main). -->

- Project: ...
- Repos or folders: ...
- Integration branch: `dev`. Release branch: `main` (owner only).

## Rules for everyone

- Owner rules in `.orchestrator/rules.md` win over defaults. This file's project section wins over generic advice.
- Quality and review criteria: `.orchestrator/quality/`.
- Never commit secrets. Never push to `main`. Never merge your own PR.
- Times come from `date`, never from memory.
