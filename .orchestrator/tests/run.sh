#!/usr/bin/env bash
# run.sh: tests for bin/orch and the hooks (plain bash, no bats needed).
#
# Usage: .orchestrator/tests/run.sh   (exit 0 when all pass)
set -uo pipefail

HERE="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)"
SRC="$(cd "$HERE/.." && pwd)"
# Run git without the host's global and system config (global hook paths, signing, identity).
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1
export GIT_AUTHOR_NAME=test GIT_AUTHOR_EMAIL=test@example.invalid GIT_COMMITTER_NAME=test GIT_COMMITTER_EMAIL=test@example.invalid
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
PASS=0
FAIL=0
# A stand-in for gh: no test may ask the network. It answers GH_ANSWER, or fails like an offline gh.
export GH_ANSWER=""
mkdir "$TMP/stub"
# shellcheck disable=SC2016 # expands when the stub runs
printf '#!/bin/sh\n[ "$GH_ANSWER" != LEAK ] || case "$*" in *leak*) GH_ANSWER=PUBLIC ;; *) GH_ANSWER=PRIVATE ;; esac\n[ -n "$GH_ANSWER" ] && echo "$GH_ANSWER"\n' >"$TMP/stub/gh"
chmod +x "$TMP/stub/gh"
PATH="$TMP/stub:$PATH"

ok() {
  PASS=$((PASS + 1))
  echo "ok   $1"
}
bad() {
  FAIL=$((FAIL + 1))
  echo "FAIL $1"
  [[ -n "${2:-}" ]] && echo "     $2"
}
# expect <name> <expected exit> <cmd...>; output kept in $OUT
expect() {
  local name="$1" want="$2"
  shift 2
  OUT="$("$@" 2>&1)"
  local got=$?
  if ((got == want)); then ok "$name"; else bad "$name" "exit $got, wanted $want: $OUT"; fi
}
has() { # has <name> <text>: $OUT contains text
  if grep -qF -- "$2" <<<"$OUT"; then ok "$1"; else bad "$1" "missing '$2' in: $OUT"; fi
}
hasnt() {
  if grep -qF -- "$2" <<<"$OUT"; then bad "$1" "unexpected '$2' in: $OUT"; else ok "$1"; fi
}

# Fresh fixture: a copy of the kit folder (no git, so git checks stay out of the way).
fixture() {
  F="$TMP/fx$RANDOM$RANDOM/.orchestrator"
  mkdir -p "$F"
  cp -a "$SRC/." "$F/"
  rm -rf "$F/tests" "$F/.git"
  mkdir -p "$F/tests"
  O="$F/bin/orch"
}

# 1. clean fixture
fixture
expect "clean fixture passes check --strict" 0 "$O" check --strict --no-git
expect "clean --brief is silent" 0 "$O" check --brief --no-git
if [[ -z "$OUT" ]]; then ok "brief output empty"; else bad "brief output empty" "$OUT"; fi
expect "--help prints usage" 0 "$O" --help
has "help has Usage:" "Usage:"
expect "check --help" 0 "$O" check --help
has "check --help lists check" "orch check"

# 2. oversized rules
fixture
for i in $(seq 1 160); do echo "- 2026-01-01 00:00 ASK: filler rule $i" >>"$F/rules.md"; done
expect "oversized rules fails --strict" 1 "$O" check --strict --no-git
has "rules size reported" "rules.md has"
expect "oversized rules without --strict exits 0" 0 "$O" check

# 2b. rules.md end line (a cut-off start read must be visible)
fixture
expect "status names the rules end line" 0 "$O" status
has "status shows end line" "the last line is 'End of rules.md.'"
grep -v '^End of rules.md.$' "$F/rules.md" >"$F/rules.tmp" && mv "$F/rules.tmp" "$F/rules.md"
expect "missing end line fails --strict" 1 "$O" check --strict --no-git
has "end line reported" "does not end with 'End of rules.md.'"

# 3. expired until, long rule
fixture
echo "- 2026-01-01 00:00 ASK: old rule until 2020-01-01" >>"$F/rules.md"
echo "- 2026-01-01 00:00 ASK: future rule until 2999-01-01" >>"$F/rules.md"
expect "expired until reported" 1 "$O" check --strict --no-git
has "expired rule named" "expired (until 2020-01-01)"
hasnt "future rule not reported" "2999"
expect "compact rules lists expired" 0 "$O" compact rules
has "compact shows expired" "old rule until 2020-01-01"
long="$(printf 'x%.0s' $(seq 1 320))"
echo "- $long" >>"$F/rules.md"
expect "overlong rule reported" 1 "$O" check --strict --no-git
has "overlong named" "over 300 chars"

# 4. bad locks, root entry
fixture
echo "garbage" >"$F/lock/db"
expect "bad lock format reported" 1 "$O" check --strict --no-git
has "bad lock named" "lock/db has a bad format"
echo "free" >"$F/lock/db"
echo "holder=x" >"$F/orchestrator.lock"
expect "bad orchestrator.lock reported" 1 "$O" check --strict --no-git
has "orchestrator.lock named" "orchestrator.lock has a bad format"
echo "holder=sess_1; since=2026-12-01T10:00:00+01:00" >"$F/orchestrator.lock"
expect "good orchestrator.lock passes" 0 "$O" check --strict --no-git
mkdir "$F/junk-dump"
expect "unexpected root entry reported" 1 "$O" check --strict --no-git
has "root entry named" "junk-dump"
rmdir "$F/junk-dump"
head -c 9000 /dev/zero | tr '\0' x >"$F/handoffs/2026-01-01-old.md"
touch -t 202001010000 "$F/handoffs/2026-01-01-old.md"
echo "short" >"$F/handoffs/2026-01-02-new.md"
expect "older big handoff is ignored" 0 "$O" check --strict --no-git
cp "$F/handoffs/2026-01-01-old.md" "$F/handoffs/2026-01-03-newest.md"
expect "oversized newest handoff reported" 1 "$O" check --strict --no-git
has "handoff named with size" "newest handoff handoffs/2026-01-03-newest.md is 9000 bytes"
rm -f "$F"/handoffs/2026-01-0*.md

# 5. lock take / conflict / release, log
fixture
echo free >"$F/lock/db"
expect "lock take" 0 "$O" lock take db --holder a1 --issue repo#1
has "take writes holder" "holder=a1; issue=repo#1; since="
expect "lock file valid" 0 "$O" check --strict --no-git
expect "lock conflict fails" 1 "$O" lock take db --holder b2 --issue repo#2
has "conflict names holder" "held"
expect "release by other fails" 1 "$O" lock release db --holder b2
expect "lock show" 0 "$O" lock show db
has "show holder" "holder=a1"
expect "take dry-run changes nothing" 0 "$O" lock release db --holder a1 --dry-run
has "dry-run says would" "would write"
expect "still held after dry-run" 0 "$O" lock show db
has "still held" "holder=a1"
expect "lock release" 0 "$O" lock release db --holder a1
expect "free after release" 0 "$O" lock show db
has "shows free" "db: free"
expect "bad resource name rejected" 1 "$O" lock take ../x --holder a --issue i
expect "session-id holder rejected" 1 "$O" lock take db --holder Sess_01ABC --issue repo#3
has "holder rule named" "short lowercase name"
LOGF="$F/log/$(date +%F).md"
if grep -qE '^- [0-9]{2}:[0-9]{2} Lock db taken by a1' "$LOGF"; then ok "lock change logged"; else bad "lock change logged" "$(cat "$LOGF" 2>/dev/null)"; fi
rm -f "$LOGF"
expect "log command" 0 "$O" log "hello world"
if [[ "$(head -n1 "$LOGF")" == "# Log $(date +%F)" ]]; then ok "log header created"; else bad "log header created" "$(head -n1 "$LOGF")"; fi
if grep -qE '^- [0-9]{2}:[0-9]{2} hello world$' "$LOGF"; then ok "log line format"; else bad "log line format" "$(cat "$LOGF")"; fi

# 6. clean
fixture
mkdir -p "$F/notes"
echo "old" >"$F/notes/old-unref.md"
echo "old" >"$F/notes/old-ref.md"
touch "$F/notes/red-baseline.md"
echo "x" >"$F/notes/flaky-tests.md"
touch -t 202001010000 "$F/notes/flaky-tests.md" "$F/notes/old-unref.md" "$F/notes/old-ref.md" "$F/notes/red-baseline.md" "$F/notes/README.md"
echo "- see notes/old-ref.md" >>"$F/state.md"
mkdir -p "$F/notes/active-child" "$F/notes/stale-child"
echo "new" >"$F/notes/active-child/today.md"
echo "old" >"$F/notes/stale-child/old.md"
touch -t 202001010000 "$F/notes/active-child" "$F/notes/stale-child/old.md" "$F/notes/stale-child"
expect "clean --dry-run" 0 "$O" clean --dry-run
hasnt "keeps old folder with recent content" "would delete: notes/active-child"
has "lists folder with only old content" "would delete: notes/stale-child"
has "lists old unreferenced" "would delete: notes/old-unref.md"
hasnt "does not list referenced" "would delete: notes/old-ref.md"
hasnt "does not list red-baseline" "red-baseline"
hasnt "does not list flaky-tests" "flaky-tests"
if [[ -e "$F/notes/old-unref.md" ]]; then ok "dry-run deleted nothing"; else bad "dry-run deleted nothing"; fi
expect "clean deletes" 0 "$O" clean
if [[ ! -e "$F/notes/old-unref.md" && -e "$F/notes/old-ref.md" && -e "$F/notes/red-baseline.md" && -e "$F/notes/README.md" ]]; then
  ok "clean kept referenced and protected"
else
  bad "clean kept referenced and protected"
fi
if grep -q 'Notes cleanup' "$F/log/$(date +%F).md"; then ok "clean logged"; else bad "clean logged"; fi

# 7. inbox
fixture
cat >>"$F/inbox.md" <<'EOT'
## I-0001 first (2026-12-01 10:00, OWNER)
> make it fast
- combine-with:
- needs:
- size:
- status: new

## I-0002 second (2026-12-01 10:05, OWNER)
> fix the thing
- combine-with: none
- needs: none
- size: small
- status: triaged

## I-0003 third (2026-12-01 10:06, OWNER)
> more
- combine-with: none
- needs: web
- size:
- status: triaged
EOT
expect "inbox check" 1 "$O" check --strict --no-git
has "new item waits" "I-0001 waits for triage"
has "missing size reported" "I-0003 (triaged) is missing triage fields: size"
hasnt "complete item fine" "I-0002"
expect "status" 0 "$O" status
has "status counts waiting" "inbox: 2 item(s) waiting"

# 8. handover (.orchestrator is its own repository, with a bare remote)
own_repo() { # own_repo: turn the fixture into the normal layout, its own repository plus a remote
  git init -q --bare "$F/../remote.git"
  git -C "$F" init -q
  git -C "$F" symbolic-ref HEAD refs/heads/main
  git -C "$F" config user.name t
  git -C "$F" config user.email t@example.invalid
  git -C "$F" remote add origin "$F/../remote.git"
}
fixture
expect "handover without git is blocked" 1 "$O" handover --dry-run
has "no git means no backup" "nothing is backed up"
own_repo
git -C "$F" remote remove origin
expect "handover without a remote is blocked" 1 "$O" handover
git -C "$F" remote add origin "$F/../remote.git"
expect "handover --dry-run (git)" 0 "$O" handover --dry-run
has "dry-run shows commit" "would run: git commit"
has "dry-run shows push" "would run: git push"
if [[ -z "$(git -C "$F" log --oneline 2>/dev/null)" ]]; then ok "dry-run committed nothing"; else bad "dry-run committed nothing"; fi
"$O" setup >/dev/null
cp -a "$SRC/tests/." "$F/tests/"          # as in a real install: the hook scans the test suite too
touch "$F/.DS_Store" "$F/notes/.DS_Store" # macOS Finder
expect "handover commits and pushes, with the hook" 0 "$O" handover
if git -C "$F/../remote.git" ls-tree -r --name-only main | grep -q DS_Store; then bad "Finder files stay out"; else ok "Finder files stay out"; fi
if git -C "$F/../remote.git" log --oneline main 2>/dev/null | grep -q 'chore(orch): handover'; then ok "remote has handover commit"; else bad "remote has handover commit"; fi
if git -C "$F/../remote.git" ls-tree -r --name-only main | grep -qx 'workspace/.claude/settings.json'; then ok "workspace originals are backed up"; else bad "workspace originals are backed up"; fi
expect "own repository passes the full check" 0 "$O" check --strict
if [[ -z "$OUT" ]]; then ok "full check is silent"; else bad "full check is silent" "$OUT"; fi
echo "garbage" >"$F/lock/bad"
expect "handover blocked by check" 1 "$O" handover
has "blocked message" "handover blocked:"
echo free >"$F/lock/bad"
echo "k = ghp_$(printf 'aB3%.0s' $(seq 1 12))" >"$F/notes/leak.md"
expect "handover blocked by the secret scan" 1 "$O" handover
has "secret named" "possible secret in notes/leak.md:1"

# 8b. remote: missing or public
fixture
own_repo
"$O" setup >/dev/null
"$O" handover >/dev/null
GH_ANSWER=PUBLIC
expect "public remote fails the check" 1 "$O" check --strict
has "public remote reported" "is PUBLIC"
expect "public remote: brief check does not ask GitHub" 0 "$O" check --brief
hasnt "brief is offline" "PUBLIC"
echo "- note" >>"$F/notes/README.md"
expect "handover to a public remote is blocked" 1 "$O" handover
if [[ "$(git -C "$F" rev-list --count HEAD)" == 1 ]]; then ok "blocked before the commit"; else bad "blocked before the commit"; fi
GH_ANSWER=PRIVATE
git -C "$F" remote set-url origin "$F/../gone.git"
expect "handover stops when the push fails" 1 "$O" handover
has "push failure named" "git push failed"
expect "check reports the commit that was not pushed" 1 "$O" check --strict --brief
has "unpushed commit counted" "1 commit(s) in .orchestrator are not pushed"
git -C "$F" remote set-url origin "$F/../remote.git"
expect "private remote hands over" 0 "$O" handover
expect "check is clean after the push" 0 "$O" check --strict
# Only the URL that contains "leak" is public: a second push URL, a second remote, a push URL of its own.
GH_ANSWER=LEAK
expect "all remotes private" 0 "$O" handover
git -C "$F" remote add other "https://me:tok123@example.invalid/leak.git"
expect "public second remote is blocked" 1 "$O" handover
has "names the remote" "the remote other (https://example.invalid/leak.git) is PUBLIC"
hasnt "no credentials in the message" "tok123"
git -C "$F" remote remove other
git -C "$F" remote set-url --push origin "$F/../leak.git"
expect "public push URL is blocked" 1 "$O" handover
git -C "$F" remote set-url --push origin "$F/../remote.git"
git -C "$F" remote set-url --add --push origin "$F/../leak.git"
expect "public second push URL is blocked" 1 "$O" handover
git -C "$F" switch -q -c other
expect "a branch without upstream warns" 1 "$O" check --strict --brief
has "missing upstream named" "has no upstream"
git -C "$F" switch -q --detach
expect "detached HEAD warns" 1 "$O" check --strict --brief
has "detached HEAD named" "detached HEAD"
git -C "$F" switch -q main
git -C "$F" remote remove origin
expect "missing remote warns" 1 "$O" check --strict --brief
has "missing remote reported" "no git remote"

# 9. pre-commit secret scan
fixture
R="$F/.."
git -C "$R" init -q -b dev 2>/dev/null
git -C "$R" config user.name t
git -C "$R" config user.email t@example.invalid
ln -s ../../.orchestrator/hooks/pre-commit "$R/.git/hooks/pre-commit"
fake="ghp_$(printf 'aB3%.0s' $(seq 1 12))"
echo "token = $fake" >"$R/app.txt"
git -C "$R" add app.txt
expect "pre-commit flags ghp_ token" 1 git -C "$R" commit -q -m "test"
has "finding has file and line" "app.txt:1"
hasnt "value is masked" "$fake"
git -C "$R" reset -q
{
  echo "session: session_01AbCdEfGhIjKlMnOpQrStUvWx"
  echo "commit: 4f9c2ab and 4f9c2ab7d1e0c3a5b6978f0e1d2c3b4a5f6e7d8c"
  echo "at 2026-12-01T10:00:00+01:00 task-force-something-very-long-name"
} >"$R/app.txt"
git -C "$R" add app.txt
expect "pre-commit passes session id, sha, ISO time" 0 git -C "$R" commit -q -m "test"
printf 'k=%s\n' "AKIA$(printf 'ABCD%.0s' 1 2 3 4)" >"$R/b.txt"
printf 'k=%s\n' "-----""BEGIN RSA PRIVATE KEY-----" >"$R/c.txt"
git -C "$R" add b.txt c.txt
expect "pre-commit flags AKIA and private key" 1 git -C "$R" commit -q -m "test2"
has "AKIA flagged" "b.txt:1"
has "key flagged" "c.txt:1"

# 10. post-edit.sh
fixture
H="$F/hooks/post-edit.sh"
run_hook() { printf '%s' "$1" | "$H"; }
expect "post-edit ignores unrelated path" 0 run_hook '{"tool_input":{"file_path":"/x/src/app.py"}}'
if [[ -z "$OUT" ]]; then ok "ignored path prints nothing"; else bad "ignored path prints nothing" "$OUT"; fi
expect "post-edit ignores garbage input" 0 run_hook 'not json'
expect "post-edit clean rules is silent" 0 run_hook "{\"tool_input\":{\"file_path\":\"$F/rules.md\"}}"
if [[ -z "$OUT" ]]; then ok "clean edit prints nothing"; else bad "clean edit prints nothing" "$OUT"; fi
echo "- 2026-01-01 00:00 ASK: old until 2020-01-01" >>"$F/rules.md"
expect "post-edit warns on expired rule, exit 0" 0 run_hook "{\"tool_input\":{\"file_path\":\"$F/rules.md\"}}"
has "emits additionalContext" "additionalContext"
has "emits finding" "expired"
if command -v jq >/dev/null && jq -e '.hookSpecificOutput.hookEventName == "PostToolUse"' <<<"$OUT" >/dev/null; then ok "output is valid hook JSON"; else bad "output is valid hook JSON" "$OUT"; fi

# 11. Claude Code settings are valid JSON
if python3 -m json.tool "$SRC/workspace/.claude/settings.json" >/dev/null 2>&1; then ok "settings are valid JSON"; else bad "settings are valid JSON"; fi

# 12. setup
fixture
W="$(dirname "$F")"
expect "setup without git" 0 "$O" setup --dry-run
has "asks for git init" "not a git repository yet"
own_repo
expect "setup --dry-run" 0 "$O" setup --dry-run
has "dry-run names hooksPath" "would run: git config core.hooksPath hooks"
has "dry-run names the links" "would link: "
if [[ ! -e "$W/.claude" && ! -e "$W/AGENTS.md" ]]; then ok "dry-run linked nothing"; else bad "dry-run linked nothing"; fi
expect "missing links fail the check" 1 "$O" check --strict
has "missing link reported" "CLAUDE.md in $(cd "$W" && pwd -P) is not linked"
expect "setup" 0 "$O" setup
if [[ "$(git -C "$F" config --get core.hooksPath)" == "hooks" ]]; then ok "hooksPath set"; else bad "hooksPath set"; fi
if grep -q 'orch status' "$W/.claude/settings.json"; then ok "settings linked"; else bad "settings linked"; fi
if cmp -s "$W/AGENTS.md" "$F/workspace/AGENTS.md" && [[ "$(readlink "$W/AGENTS.md")" == ".orchestrator/workspace/AGENTS.md" ]]; then ok "AGENTS.md is a relative link"; else bad "AGENTS.md is a relative link"; fi
expect "setup again is idempotent" 0 "$O" setup
has "reports registered" "already registered"
has "reports links present" "link .claude/settings.json present"
hasnt "nothing to warn about" "WARN"
mv "$W" "$W-moved"
F="$W-moved/.orchestrator" O="$W-moved/.orchestrator/bin/orch"
expect "links survive moving the workspace" 0 "$O" setup
hasnt "still linked" "WARN"
rm "$W-moved/AGENTS.md" && echo "own" >"$W-moved/AGENTS.md"
expect "a file in place of a link is kept" 0 "$O" setup
has "own file reported" "Merge it into workspace/AGENTS.md"
if [[ "$(cat "$W-moved/AGENTS.md")" == own ]]; then ok "own file unchanged"; else bad "own file unchanged"; fi
fixture
own_repo
git -C "$F" config core.hooksPath .husky
expect "setup keeps a foreign hooks path" 0 "$O" setup
has "warns on foreign hooksPath" "not changed"
if [[ "$(git -C "$F" config --get core.hooksPath)" == ".husky" ]]; then ok "foreign hooksPath kept"; else bad "foreign hooksPath kept"; fi
fixture
W="$(dirname "$F")"
git init -q "$W"
expect "setup refuses a folder inside a product repository" 1 "$O" setup
has "names the way out" "its own private repository"
if [[ ! -e "$W/AGENTS.md" && -z "$(git -C "$W" config --get core.hooksPath)" ]]; then ok "product repository untouched"; else bad "product repository untouched"; fi
git -C "$W" init -q --bare "$W/product.git"
git -C "$W" remote add origin "$W/product.git"
git -C "$W" config user.name t
git -C "$W" config user.email t@example.invalid
expect "handover inside a product repository is blocked" 1 "$O" handover
if [[ -z "$(git -C "$W/product.git" for-each-ref)" ]]; then ok "nothing pushed to the product remote"; else bad "nothing pushed to the product remote"; fi
git -C "$W" commit -q --allow-empty -m product
expect "check reports it too" 1 "$O" check --strict
has "part of a repository" "is part of the repository"
hasnt "no push advice for a product repository" "orch handover"

fixture
own_repo
W="$(dirname "$F")"
mkdir "$TMP/elsewhere" && ln -s "$TMP/elsewhere" "$W/.claude"
ln -s nowhere "$W/CLAUDE.md"
expect "setup with a linked .claude folder" 0 "$O" setup
has "linked .claude reported" "is a link to another folder"
if [[ -z "$(ls -A "$TMP/elsewhere")" ]]; then ok "nothing written behind the link"; else bad "nothing written behind the link"; fi
has "dangling link kept and reported" "CLAUDE.md exists and is not the kit's link"
mkdir "$TMP/ws2" && ln -s "$F" "$TMP/ws2/.orchestrator"
expect "setup refuses a linked .orchestrator" 1 "$TMP/ws2/.orchestrator/bin/orch" setup
has "says why" "is a link: clone the repository"
fixture
own_repo
git init -q "$(dirname "$F")"
expect "setup in a workspace that is a repository" 0 "$O" setup
has "workspace repository reported" "lies in the repository"

# 13. roadmap
fixture
TODAY="$(date +%F)"
expect "template roadmap passes check --strict" 0 "$O" check --strict --no-git
expect "status shows roadmap line" 0 "$O" status
has "status roadmap rows" "roadmap: 0 rows in Next"
set_update() { # set_update <HH:MM>: replace the Last update line of the fixture roadmap
  grep -v '^Last update:' "$F/roadmap.md" >"$F/roadmap.tmp"
  echo "Last update: $TODAY $1 (test)" >>"$F/roadmap.tmp"
  mv "$F/roadmap.tmp" "$F/roadmap.md"
}
set_update 10:00
printf '# Log %s\n\n- 09:00 Merged #11 into dev.\n' "$TODAY" >"$F/log/$TODAY.md"
expect "roadmap newer than the merge line is fine" 0 "$O" check --strict --no-git
echo "- 11:00 Merged #12 into dev." >>"$F/log/$TODAY.md"
expect "roadmap older than a merge line is stale" 1 "$O" check --strict --no-git
has "stale reported" "roadmap.md is stale"
set_update 11:05
expect "updating the roadmap clears the stale warning" 0 "$O" check --strict --no-git
grep -v '^Last update:' "$F/roadmap.md" >"$F/roadmap.tmp" && mv "$F/roadmap.tmp" "$F/roadmap.md"
expect "no Last update line today with a dispatch warns" 1 "$O" check --strict --no-git
has "missing update reported" "no 'Last update:' for today"
echo "- 12:00 Started coder f1 (issue #3)." >>"$F/log/$TODAY.md"
set_update 11:30
expect "a dispatch line also makes the roadmap stale" 1 "$O" check --strict --no-git
fixture
for i in $(seq 1 110); do echo "Filler line $i." >>"$F/roadmap.md"; done
expect "oversized roadmap warns" 1 "$O" check --strict --no-git
has "roadmap size reported" "roadmap.md has"
fixture
echo '| 1 | #5 | export | app | none | sonnet | Done last week |' >>"$F/roadmap.md"
expect "row marked done warns" 1 "$O" check --strict --no-git
has "done row reported" "marked done or merged"
fixture
awk '/^## Then/ && !d { print "| 1 | #5 | export | app | none | sonnet | first |"; print "| 2 | #6 | import | app | #5 | sonnet | second |"; print ""; d = 1 } { print }' "$F/roadmap.md" >"$F/roadmap.tmp"
mv "$F/roadmap.tmp" "$F/roadmap.md"
expect "status counts Next rows" 0 "$O" status
has "two rows in Next" "roadmap: 2 rows in Next"
rm "$F/roadmap.md"
expect "missing roadmap is fine" 0 "$O" check --strict --no-git
expect "status without roadmap" 0 "$O" status
has "status says no roadmap" "roadmap: no roadmap"

# 14. roadmap-html
RH="$SRC/bin/roadmap-html"
expect "roadmap-html --help" 0 python3 "$RH" --help
has "roadmap-html help has Usage:" "Usage:"
expect "roadmap-html renders the template" 0 python3 "$RH" --in "$SRC/roadmap.md"
has "html has a table" "<table>"
has "html has a heading" "<h2>Next</h2>"
expect "roadmap-html --out writes a file" 0 python3 "$RH" --in "$SRC/roadmap.md" --out "$TMP/r.html"
if grep -q '<!doctype html>' "$TMP/r.html"; then ok "out file is a full page"; else bad "out file is a full page"; fi
expect "roadmap-html fails on a missing file" 1 python3 "$RH" --in "$TMP/none.md"

# 14a. session titles
fixture
expect "title coder" 0 "$O" title coder sf2 --state review --ref studio#247 --pr 248 --task "test race"
has "title format, PR replaces issue" "coder sf2 · review · studio#248 · test race"
expect "title asker without ref" 0 "$O" title ask w2 --state wait-owner --task "new project window"
has "asker title" "ask w2 · wait-owner · new project window"
expect "title pr with repo" 0 "$O" title review rv7 --state review --pr lib#723
has "pr repo shown" "review rv7 · review · lib#723"
expect "title tags" 0 "$O" title coder sf2 --state code --ref studio#247 --tags
has "tags json" '["role:coder", "repo:studio"]'
expect "starter role" 0 "$O" title starter s1 --state idle
has "starter title" "starter s1 · idle"
expect "clerk role" 0 "$O" title clerk c1 --state idle --task "merges after review"
has "clerk title" "clerk c1 · idle · merges after review"
echo "TITLE_PROJECT='acme'" >>"$F/orch.conf"
expect "project stays out of the title" 0 "$O" title orch l3 --state working --task "4 coders"
has "no project in title" "orch l3 · working · 4 coders"
hasnt "project not shown" "acme"
expect "project in tags" 0 "$O" title coder sf2 --state code --ref api#1 --tags
has "project tag" '["acme", "role:coder", "repo:api"]'
echo "TITLE_STYLE=minimal" >>"$F/orch.conf"
expect "minimal title" 0 "$O" title coder sf2 --state review --ref studio#247 --pr 248 --task "test race"
has "minimal format" "sf2 review studio#248"
hasnt "minimal has no task" "test race"
echo "TITLE_STYLE=wide" >>"$F/orch.conf"
expect "unknown style refused" 1 "$O" title coder sf2 --state code
expect "unknown role refused" 1 "$O" title boss x1 --state code
expect "unknown state refused" 1 "$O" title coder x1 --state lazy
expect "session id as name refused" 1 "$O" title coder Session_01X --state code
expect "separator in task refused" 1 "$O" title coder x1 --state code --task "a · b"
expect "overlong title refused" 1 "$O" title coder x1 --state code --task "$(printf 'w%.0s' $(seq 1 120))"
expect "title needs a state" 2 "$O" title coder x1
fixture
a42="$(printf 'a%.0s' $(seq 1 42))"
expect "60-char title fits" 0 "$O" title coder x1 --state code --task "$a42"
expect "60 chars also under LC_ALL=C" 0 env LC_ALL=C "$O" title coder x1 --state code --task "$a42"
expect "61-char title refused" 1 "$O" title coder x1 --state code --task "${a42}a"
expect "umlauts count once under LC_ALL=C" 0 env LC_ALL=C "$O" title coder x1 --state code --task "$(printf 'ä%.0s' $(seq 1 42))"
expect "ref and pr from different repos refused" 1 "$O" title coder x1 --state code --ref studio#1 --pr lib#2
expect "pr repo matching ref accepted" 0 "$O" title coder x1 --state code --ref studio#1 --pr studio#2
has "matching repos shown once" "coder x1 · code · studio#2"
expect "lowercase session id as name refused" 1 "$O" title coder session_01abc --state code
expect "session id as lock holder refused" 1 "$O" lock take db --holder local_abc --issue repo#1
echo "TITLE_PROJECT='my \"x'" >>"$F/orch.conf"
expect "project tag with a quote refused" 1 "$O" title coder x1 --state code --tags

# 14a2. context sizes in orch.conf
fixture
expect "conf prints the sizes" 0 "$O" conf
has "conf shows warn" "CONTEXT_WARN_K=330"
has "conf shows start" "CONTEXT_START_K=100"
expect "conf prints one bare value" 0 "$O" conf CONTEXT_HELPER_K
if [[ "$OUT" == 200 ]]; then ok "bare value"; else bad "bare value" "$OUT"; fi
cp "$F/orch.conf" "$TMP/conf.before"
expect "conf set --dry-run" 0 "$O" conf set CONTEXT_WARN_K 300 --reason "test" --dry-run
expect "conf set needs a reason" 2 "$O" conf set CONTEXT_WARN_K 300
for v in 0 -5 30k 3.5 0300 99999 380 'x;id'; do
  "$O" conf set CONTEXT_WARN_K "$v" --reason "test" >/dev/null 2>&1 && bad "conf set refuses '$v'"
done
expect "conf set refuses stop below warn" 1 "$O" conf set CONTEXT_STOP_K 330 --reason "test"
expect "conf set refuses other keys" 1 "$O" conf set RULES_MAX_LINES 500 --reason "test"
if cmp -s "$F/orch.conf" "$TMP/conf.before"; then ok "refused values and dry run change nothing"; else bad "refused values and dry run change nothing"; fi
chmod 640 "$F/orch.conf"
expect "conf set" 0 "$O" conf set CONTEXT_WARN_K 300 --reason "owner: shorter sessions"
if [[ "$("$O" conf CONTEXT_WARN_K)" == 300 ]]; then ok "new value counts at once"; else bad "new value counts at once"; fi
OUT="$(diff "$TMP/conf.before" "$F/orch.conf")"
if [[ "$(grep -c '^[<>]' <<<"$OUT")" == 2 ]]; then ok "conf set changes one line"; else bad "conf set changes one line" "$OUT"; fi
has "comment kept" "> CONTEXT_WARN_K=300   # Orchestrator"
OUT="$(cat "$F/log/$(date +%F).md")"
if [[ -n "$(find "$F/orch.conf" -perm 640)" ]]; then ok "conf set keeps the file mode"; else bad "conf set keeps the file mode"; fi
has "conf set is logged" "Config CONTEXT_WARN_K 330 -> 300: owner: shorter sessions"
expect "check accepts the new value" 0 "$O" check --strict --no-git
grep -v '^CONTEXT_STOP_K' "$F/orch.conf" >"$F/orch.tmp" && mv "$F/orch.tmp" "$F/orch.conf"
expect "conf set adds a missing key" 0 "$O" conf set CONTEXT_STOP_K 400 --reason "test"
if [[ "$("$O" conf CONTEXT_STOP_K)" == 400 ]]; then ok "missing key added"; else bad "missing key added"; fi
echo "CONTEXT_WARN_K=500" >>"$F/orch.conf"
expect "check reports warn above stop" 1 "$O" check --strict --no-git
has "context sizes reported" "CONTEXT_WARN_K (500) must be below CONTEXT_STOP_K (400)"
expect "conf set repairs a double key" 0 "$O" conf set CONTEXT_WARN_K 310 --reason "test"
if [[ "$(grep -c '^CONTEXT_WARN_K=' "$F/orch.conf")" == 1 && "$("$O" conf CONTEXT_WARN_K)" == 310 ]]; then ok "double key removed"; else bad "double key removed"; fi
mv "$F/orch.conf" "$TMP/conf.real" && ln -s "$TMP/conf.real" "$F/orch.conf"
expect "conf set through a link" 0 "$O" conf set CONTEXT_WARN_K 305 --reason "test"
if [[ -L "$F/orch.conf" ]] && grep -q '^CONTEXT_WARN_K=305' "$TMP/conf.real"; then ok "link kept, real file changed"; else bad "link kept, real file changed"; fi
rm "$F/orch.conf" && mv "$TMP/conf.real" "$F/orch.conf"
if ((EUID != 0)); then # root may write everything
  chmod 444 "$F/orch.conf"
  expect "conf set refuses a read-only file" 1 "$O" conf set CONTEXT_WARN_K 306 --reason "test"
  has "read-only named" "is read-only"
  if [[ -z "$(find "$F" -name 'orch.conf.*')" ]]; then ok "no copy left behind"; else bad "no copy left behind"; fi
  chmod 644 "$F/orch.conf"
fi
cp "$F/orch.conf" "$TMP/conf.before"
echo "CONTEXT_WARN_K=300 CONTEXT_STOP_K=390" >>"$F/orch.conf"
expect "conf set refuses two keys on one line" 1 "$O" conf set CONTEXT_WARN_K 320 --reason "test"
if [[ "$("$O" conf CONTEXT_STOP_K)" == 390 ]]; then ok "second key kept"; else bad "second key kept"; fi
grep '^CONTEXT_' "$SRC/orch.conf" | sed 's/ *#.*//' >"$TMP/conf.shipped"
grep -v '^CONTEXT_' "$SRC/orch.conf" >"$F/orch.conf"
if [[ "$("$O" conf)" == "$(cat "$TMP/conf.shipped")" ]]; then ok "defaults match the shipped orch.conf"; else bad "defaults match the shipped orch.conf"; fi

# 14b. usage-report: Orchestrator start prompts with a project name
fixture
UR="$SRC/bin/usage-report"
orch_role() { # orch_role <prompt>: prints True when usage-report would count it as the Orchestrator
  python3 -I -c 'import re,sys; s=open(sys.argv[1]).read(); p=re.search(r"ORCH_RE = re.compile\(r\"(.*)\"\)", s).group(1); print(bool(re.search(p, sys.argv[2])))' "$UR" "$1"
}
for t in "you are the new orchestrator. read" "you are the new acme orchestrator, level 0" "you are the orchestrator"; do
  if [[ "$(orch_role "$t")" == True ]]; then ok "orchestrator prompt: $t"; else bad "orchestrator prompt: $t"; fi
done
for t in "you are the coder for the orchestrator" "role: coder c1"; do
  if [[ "$(orch_role "$t")" == False ]]; then ok "not orchestrator: $t"; else bad "not orchestrator: $t"; fi
done

# 14c. usage-report: roles from brief files, subagents, remote-control copies counted once
UP="$F/projects/ws"
mkdir -p "$UP/o1/subagents" "$UP/c1/remote-control" "$F/briefs"
printf 'Role: Coder c1 (sonnet)\n' >"$F/briefs/c1.txt"
ts="$(python3 -I -c 'import datetime; print((datetime.datetime.now(datetime.timezone.utc)-datetime.timedelta(hours=1)).strftime("%Y-%m-%dT%H:%M:%S.000Z"))')"
ur_line() { # ur_line <request id> <model>: one assistant line with 1000 output tokens
  printf '{"type":"assistant","requestId":"%s","timestamp":"%s","message":{"model":"%s","usage":{"input_tokens":0,"output_tokens":1000}}}\n' "$1" "$ts" "$2"
}
ur_user() { printf '{"type":"user","message":{"content":"%s"}}\n' "$1"; }
{
  ur_user "You are the new acme Orchestrator. Read the README."
  ur_line r1 claude-opus-5-5
} >"$UP/o1.jsonl"
{
  ur_user "Summarise the log."
  ur_line r2 claude-sonnet-5-5
} >"$UP/o1/subagents/agent-a1.jsonl"
{
  ur_user "Read your brief $F/briefs/c1.txt and follow it."
  ur_line r3 claude-sonnet-5-5
} >"$UP/c1.jsonl"
cp "$UP/c1.jsonl" "$UP/c1/remote-control/c1.jsonl"
UJ="$(python3 -I "$UR" report --projects "$F/projects" --codex "$F/none" --log "$F/none" --from "$(date +%Y-%m-%d)" --json 2>&1 || true)"
ur_get() { python3 -I -c 'import json,sys; d=json.loads(sys.argv[1]); print(eval(sys.argv[2]))' "$UJ" "$1"; }
if [[ "$(ur_get 'd["roles"]["orchestrator"]["calls"]')" == 1 ]]; then ok "usage-report: orchestrator from its prompt"; else bad "usage-report: orchestrator from its prompt ($UJ)"; fi
if [[ "$(ur_get 'd["roles"]["coder"]["calls"]')" == 1 ]]; then ok "usage-report: coder from its brief file, remote-control copy counted once"; else bad "usage-report: coder from brief ($UJ)"; fi
if [[ "$(ur_get 'd["roles"]["orchestrator (subagents)"]["calls"]')" == 1 ]]; then ok "usage-report: subagent without a role listed under its parent"; else bad "usage-report: subagent parent ($UJ)"; fi
if [[ "$(ur_get 'd["cost"]')" == "0.04" ]]; then ok "usage-report: cost from list prices"; else bad "usage-report: cost ($UJ)"; fi

UJ="$(python3 -I "$UR" report --compare --projects "$F/projects" --codex "$F/none" --log "$F/none" --from "$(date +%Y-%m-%d)" --json 2>&1 || true)"
if [[ "$(ur_get 'sorted(d["metrics"]) == sorted(d["previous"]) and "orch_calls_per_hour" in d["metrics"]')" == True ]]; then ok "usage-report: --compare gives metrics for both windows"; else bad "usage-report: --compare ($UJ)"; fi
if [[ "$(ur_get 'isinstance(d["findings"], list)')" == True ]]; then ok "usage-report: findings list"; else bad "usage-report: findings ($UJ)"; fi

# The handover lines come from orch.conf: one session of 150k, first below and then above the line.
printf '{"type":"assistant","requestId":"r4","timestamp":"%s","message":{"model":"claude-sonnet-5-5","usage":{"input_tokens":150000,"output_tokens":1}}}\n' "$ts" >>"$UP/c1.jsonl"
ur_warn() { # ur_warn: children over the warn line, with the usage-report of the fixture
  UJ="$(python3 -I "$F/bin/usage-report" report --projects "$F/projects" --codex "$F/none" --log "$F/none" --from "$(date +%Y-%m-%d)" --json 2>&1 || true)"
  ur_get 'd["metrics"]["children_over_warn"], d["metrics"]["children_over_stop"], d["context_lines_k"]["warn"], d["context_lines_k"]["stop"]'
}
if [[ "$(ur_warn)" == "(0, 0, 330, 380)" ]]; then ok "usage-report: handover line from orch.conf"; else bad "usage-report: handover line ($UJ)"; fi
"$O" conf set CONTEXT_WARN_K 120 --reason "test" >/dev/null
if [[ "$(ur_warn)" == "(1, 0, 120, 380)" ]]; then ok "usage-report: follows a changed warn line"; else bad "usage-report: changed warn line ($UJ)"; fi
"$O" conf set CONTEXT_STOP_K 140 --reason "test" >/dev/null
if [[ "$(ur_warn)" == "(1, 1, 120, 140)" ]]; then ok "usage-report: follows a changed stop line"; else bad "usage-report: changed stop line ($UJ)"; fi
"$O" conf set CONTEXT_STOP_K 200 --reason "test" >/dev/null
OUT="$(python3 -I "$F/bin/usage-report" report --projects "$F/projects" --codex "$F/none" --log "$F/none" --from "$(date +%Y-%m-%d)")"
has "usage-report: text names both lines" "Sessions over 120k context: 1 of 2, over 200k: 0"
grep -v '^CONTEXT_' "$SRC/orch.conf" >"$F/orch.conf"
if [[ "$(ur_warn)" == "(0, 0, 330, 380)" ]]; then ok "usage-report: defaults match the shipped orch.conf"; else bad "usage-report: defaults ($UJ)"; fi

# 15. static checks
if command -v shellcheck >/dev/null 2>&1; then
  if shellcheck -x "$SRC/bin/orch" "$SRC/hooks/post-edit.sh" "$SRC/hooks/pre-commit" "$SRC/tests/run.sh"; then ok "shellcheck clean"; else bad "shellcheck clean"; fi
else
  echo "skip shellcheck not installed"
fi

echo
echo "passed: $PASS, failed: $FAIL"
((FAIL == 0))
