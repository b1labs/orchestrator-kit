# Common tail (append to every brief; the Orchestrator fills in the absolute workspace root)

- Orchestrator: <session id>. Ask it via send_message, never the owner. Message only when done or blocked, no progress pings. When a new Orchestrator introduces itself, check its id against .orchestrator/orchestrator.lock; send to the holder named there.
- Read first: AGENTS.md, .orchestrator/rules.md, your role file in .orchestrator/briefs/, the knowledge pages for the area you touch.
- One brief, one PR (or one result file). Do not widen scope; report extra findings instead.
- Times from `date`. No secrets in files, logs or messages.
- Your files go under .orchestrator/notes/<your name>/, never at the root. Never start, resume or restart other sessions.
- Locks: take only what the brief allows (`orch lock take <resource> --holder <your name>`); release them and say so in your report. Exception: lock/full-check is taken for you and released by the runner (briefs/coder.md). No test suites while lock/full-check (or another heavy-run lock) is held by someone else.
- Waiting: wait on a log line or exit file, never on a process-name match. Scratch and build output go under notes/<your name>/ or your worktree, never /tmp; delete them when done.
- Knowledge line in your report: what this work taught about the system or domain, and where you wrote it down (or "none").
- Context: check your own size about every 20 tool calls, from the last `usage` entry of your own transcript file (input plus cache read plus cache write tokens). get_session on yourself reported 0 during a session's first turn on the source project, so do not rely on it early; the Orchestrator's hourly check misses children in the middle of a turn. The line is CONTEXT_WARN_K in thousands of tokens: read it with `<workspace root>/.orchestrator/bin/orch conf` at every check, because it can change while you run. Never raise it yourself. When you reach it, hand over at the next step: write handoffs/YYYY-MM-DD/<your name>.md and ask the Orchestrator to start your successor (never start it yourself: each self-started successor adds one lineage depth). Before a wait longer than about 30 minutes, hand over instead of idling.
- Session titles: rename only your own session (set_session_title with your own id), never another one.
- Refusals: when a tool or safety layer refuses an action, stop and report it to the Orchestrator in one line. Never redo it with another tool, command or session.
- Reports: give the verdict line and exit code of every full check or run you report (for example `check: all steps passed`, exit 0); the Orchestrator reads only that.
- Tokens: quiet builds and tests (errors and summary only, full logs to notes/<your name>/), read line ranges, screenshots only as proof, at scale 1, cropped. Subagents you start get an explicit model, never Opus by inheritance.
