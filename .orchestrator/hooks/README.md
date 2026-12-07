# Hooks

Two hooks keep the state files healthy. Design rule: hooks warn inside a session and never block mid-work. Blocking happens only at `orch handover` and in the git pre-commit hook. No hook or script starts or resumes agent sessions.

| Hook | When | What it does | Blocks? |
|---|---|---|---|
| `post-edit.sh` | Claude Code, after Write or Edit of `rules.md`, `state.md` or `inbox.md` | runs `orch check --brief` and hands the findings to the model as context | never (always exit 0) |
| `bin/orch status` | Claude Code, at session start | prints lock holder, brief check, inbox items to triage, log lines today | never |
| `pre-commit` | git commit | `orch check --strict --no-git` when files under `.orchestrator/` are staged, plus a secret scan of all staged additions | yes (exit 1) |

## Install

1. Claude Code: merge `claude-settings.example.json` into `.claude/settings.json` of the workspace (or copy it if the file does not exist). The commands use `$CLAUDE_PROJECT_DIR`, so the workspace root must be the folder that contains `.orchestrator/`.
2. Git, in the repo that versions `.orchestrator/`: `ln -s ../../.orchestrator/hooks/pre-commit .git/hooks/pre-commit`. If `.orchestrator/` is its own repo: `ln -s ../../hooks/pre-commit .git/hooks/pre-commit`. If a pre-commit hook already exists, call this one from it.
3. Check: `.orchestrator/tests/run.sh`.

Needs `bash`, `git`, `awk`, `grep`, and `jq` or `python3` (post-edit.sh uses jq if present).

## Secret scan

Staged added lines are matched for: private key headers, `gh[pousr]_` tokens, `github_pat_`, `sk-` style keys (20+ chars with at least one digit), `AKIA` + 16 chars, `xox[bap]-` tokens. Session ids, commit SHAs and ISO times are not flagged. A hit prints file, line and a masked value, and blocks the commit. Fix the file; never bypass the hook.

## Claude Code hook facts

Source: https://code.claude.com/docs/en/hooks (fetched 2026-12-08).

- Settings nest as event, then matcher group, then handler list: `{"hooks": {"PostToolUse": [{"matcher": "Edit|Write", "hooks": [{"type": "command", "command": "..."}]}]}}`.
- Matcher: letters, digits, `_`, `-`, `,`, `|` only means an exact tool name or a list (`Edit|Write`); any other character makes it a regular expression. `SessionStart` needs no matcher (matches startup, resume, clear, compact, fork).
- Command hooks get JSON on stdin with `session_id`, `cwd`, `hook_event_name`, `tool_name`, `tool_input` and, for PostToolUse, `tool_response`. File tools carry `tool_input.file_path` (Write example in the docs).
- `CLAUDE_PROJECT_DIR` is exported to the hook process.
- Adding context after a tool ran: print JSON `{"hookSpecificOutput": {"hookEventName": "PostToolUse", "additionalContext": "..."}}` and exit 0. This is what `post-edit.sh` does.
- SessionStart: plain stdout of an exit-0 hook is added to the model context (so `orch status` needs no JSON). `additionalContext` also works there.
- Exit codes: 0 means success (stderr is never shown to Claude); 2 is a blocking error, but after PostToolUse the tool already ran, so it only shows stderr to Claude. We use 0 only.
- Unverified: whether a `MultiEdit` tool exists. The docs page lists `Edit` and `Write` only. The matcher `Write|Edit|MultiEdit` is harmless if it does not exist.
- Unverified: whether plain stdout of a PostToolUse hook reaches the model. We use the JSON field instead.

## Codex

Codex documents hooks at https://learn.chatgpt.com/docs/hooks (fetched 2026-12-08; https://developers.openai.com/codex/hooks redirects there). Summary of that page: hooks are on by default, configured in `~/.codex/hooks.json`, `.codex/hooks.json` (trusted projects) or `[hooks]` in `config.toml`; events include SessionStart, PostToolUse and PreToolUse; `additionalContext` is supported; non-managed hooks must be trusted via `/hooks` first. Unverified: the exact JSON schema, tool names and stdin fields. This kit ships no Codex config. Until verified, Codex sessions run `orch status` and `orch check` by hand, and the git pre-commit hook works for any agent.
