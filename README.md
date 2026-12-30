# 🧭 Orchestrator kit

You talk to one AI agent, the Orchestrator, and it runs your project. You bring the vision and make the decisions. The Orchestrator turns them into plans, starts coder sessions, has every change reviewed by a fresh agent, merges what passes and keeps you informed. Its memory lives in plain files, so a fresh session can take over whenever the current one gets too long.

The kit is a set of templates, role briefs and a few small tools. It came out of three weeks of running this setup on a real multi-repo project: 7 repositories, a lab of test machines, several hundred merged pull requests and about 60 Orchestrator handovers. Everything that went wrong there is written into the rules here.

## 🗣️ How you work with it

You never need a command. You write in chat, as you would to a lead developer:

> "I want customers to export their reports as PDF. Plan it."
>
> "Go with option b."
>
> "All coders on Opus until Friday, it's release week."
>
> "How much usage did we spend this week?"

The Orchestrator does the rest:

- 🗺️ Ask "what comes next?" and you get the ordered roadmap.
- 💡 It writes your idea down in your own words, checks whether it overlaps with other open ideas and what needs research first.
- 📋 A planner agent writes a plan. A fresh reviewer checks it. You get the open questions as a short multiple-choice list, with a recommendation first.
- 👩‍💻 Coder sessions build one pull request each, with tests, against acceptance checks agreed before coding.
- 🔍 A reviewer that never saw the coder's reasoning checks every change. Only what passes the merge gate goes into the integration branch.
- 🚀 Releases, tags, anything public and anything risky wait for you.

You stay the source of direction and taste. The system builds; you decide.

## 🔄 How a feature travels

```mermaid
flowchart LR
  A[💡 Your idea] --> B[📥 Inbox and triage]
  B --> C[📋 Plan and plan review]
  C --> D{❓ Your decisions}
  D --> E[👩‍💻 Coder session]
  E --> F[🔍 Fresh review]
  F --> G[✅ Merge gate]
  G --> H[🧪 Real environment]
  H --> I{🚀 Your release}
```

Work stops in three places until someone decides: your answers to the plan questions, the review verdict, and your merge into `main`.

## 👥 Who does what

| Role | Model by default | Job |
|---|---|---|
| 🧑 Owner (you) | human | direction, decisions, budget, releases, anything public |
| 🧭 Orchestrator | strongest | plans, starts and retires sessions, merges into the integration branch, keeps the files current |
| 📋 Planner | strongest | phases, acceptance checks, risks, questions with a recommendation |
| 👩‍💻 Coder | mid-size (Sonnet) | one pull request, tests, proof that the acceptance checks pass |
| 🔍 Reviewer | by risk | one wide review per pull request, every finding as an exact fix |
| 🔎 Researcher, triage | cheaper | web, docs and code research with sources |
| 🔁 Starter | cheaper | started once by you; starts every Orchestrator, so the handover chain never hits the platform's depth limit |
| 📦 Merge clerk | cheaper | started by the starter; runs the full-check queue and the merge after review, so the Orchestrator's context lasts longer |
| 📈 Improver | strongest, short | started by the starter every 24 hours; compares usage and quality with the day before and the last 7 days, and proposes at most three changes |
| 💬 Asker | cheaper | asks you a question batch in its own session and relays your answers, so the Orchestrator never waits |

Sonnet where possible, Opus where needed. Your rules override any of this at any time, also just for a few days. Details in [`models.md`](.orchestrator/models.md).

Who starts whom:

```text
You ── start once ──▶ Starter (auto mode, depth 0)
                        ├─▶ Orchestrator    when the current one hands over
                        ├─▶ Merge clerk     when the Orchestrator asks (first start, or a handover of the old clerk)
                        └─▶ Improver        every 24 hours; one run, then it archives itself
Orchestrator ──▶ coders, planners, reviewers, askers (and archives them when done)
```

You start the first Orchestrator yourself for the setup, and the starter right after it. From then on the only session you start is a new starter, when the old one reaches its depth limit (on the source project about once a month).

How the Orchestrator learns you: `owner.md` holds your direction, your taste and two lists, "ask me" and "decide yourself". Every answer you give through an asker can add a line, and once a week you mark its most important solo decisions ok or not ok. So it asks less where you always agree and more where you often decide differently.

How the process improves itself: the improver compares the last 24 hours with the 24 hours before (`usage-report report --compare`) and with the last 7 days, looks for patterns and causes in the log, and proposes at most three changes with evidence. The Orchestrator applies or declines the ones within its rules and logs why; the rest come to you through an asker. The next run checks whether the changes moved the numbers, so what did not help is undone. Nobody but you changes your rules.

## 📂 Ways to use this kit

One Orchestrator has one workspace folder and one private repository for its memory. The folder is always called `.orchestrator`; the repository name says what it manages. Your product repositories get no file from the kit.

| It manages | Private repository | Example |
|---|---|---|
| a whole organization | `<org>/.orchestrator` | `acme/.orchestrator` |
| one repository | `<owner>/<repo>.orchestrator` | `you/shop.orchestrator` |
| several repositories | `<owner>/<group>.orchestrator` | `you/webshop.orchestrator` |

```text
~/work/shop/              workspace, not a git repository; every session starts here
  AGENTS.md  CLAUDE.md  .claude/settings.json   links into .orchestrator/workspace/
  .orchestrator/          clone of you/shop.orchestrator (private)
  shop/                   clone of the product repository, untouched by the kit
```

The setup is the same five steps in all three cases, only the names differ:

1. Make the workspace folder: `~/work/acme` (organization), `~/work/shop` (one repository), `~/work/webshop` (several).
2. Clone the product repositories into it: those of the organization you work on, the one, or the group.
3. Copy the kit's `.orchestrator/` next to them and run `git init -b main` in it.
4. Run `.orchestrator/bin/orch setup`: it links the workspace files and registers the hooks. A warning about the missing remote is normal until step 5. If you use a global git hooks path, it asks you to call the kit's `pre-commit` from your own hook: until you do, nothing scans your commits for secrets.
5. Create the private repository with the name from the table and add it with `git -C .orchestrator remote add origin <url>`. Then `.orchestrator/bin/orch handover` makes the first commit and push.

It is too much for a small repository with one session at a time: there a `rules.md` and short handoff files are enough. It is made for your own machine or server. A Linux host that runs `claude remote-control` works best. On macOS with the desktop app, the owner of the source project saw that a session can start other sessions only in a turn the user started, so the starter, the handovers and the daily improver do not run on their own there. Cloud sessions that clone single repositories have no workspace folder.

You already run the kit inside a product repository? See [moving an existing project](docs/guide.md#16-moving-an-existing-project).

## 🚀 Quick start

Open Claude Code in the folder that holds, or will hold, your repositories (not inside a repository) and paste this prompt:

```text
Set up the Orchestrator kit from https://github.com/b1labs/orchestrator-kit.

1. Clone the kit into a temporary folder outside this workspace. Read its README.md,
   docs/guide.md and .orchestrator/README.md.
2. Ask me which case it is: a whole organization, one repository, or several repositories.
   Study what is here before changing anything: the repositories, public or private, default
   and integration branches, existing AGENTS.md, CLAUDE.md and .claude/settings.json in this
   folder, the stack, CI, and the build and test commands. Show me what you found, the
   workspace folder, the name you propose for the private repository (README, "Ways to use
   this kit") and exactly what you plan to do, and wait for my OK.
3. The workspace folder must not be a git repository. Put the product repositories into it as
   clones and change nothing inside them. Copy the kit's .orchestrator/ next to them and run
   git init -b main in it.
4. Fill in the project section of .orchestrator/workspace/AGENTS.md in two or three lines. If
   this folder already has its own AGENTS.md, CLAUDE.md or .claude/settings.json, show me how
   you would merge them into the files in .orchestrator/workspace/. Remove the old ones only
   after my OK.
5. Run .orchestrator/bin/orch setup and .orchestrator/tests/run.sh and show me the results.
6. Only after I confirm the name, create the private repository, push, and check that it is private:
   gh repo create <owner>/<name> --private --disable-issues --disable-wiki
   git -C .orchestrator remote add origin <url>
   .orchestrator/bin/orch handover
   .orchestrator/bin/orch check
7. Do not start other sessions. Delete the temporary clone. Finish with a short list of what
   changed and what I need to decide.
```

Then start a fresh session in the workspace folder and say:

```text
You are the Orchestrator. Read .orchestrator/README.md and start.
```

Its first job is a setup checklist. It reads your project, drafts quality criteria and a merge gate for your stack, proposes the first rules, and asks you everything in one batch of questions with recommendations. From then on you just talk to it.

When the setup is done, start the starter: one more session on a cheap model, **in auto mode**, with the prompt in [`briefs/starter.md`](.orchestrator/briefs/starter.md). The sessions it starts inherit that mode. From then on it starts every new Orchestrator, so you never restart the chain by hand; the merge clerk ([`briefs/clerk.md`](.orchestrator/briefs/clerk.md)) when the Orchestrator asks for one; and the improver ([`briefs/improver.md`](.orchestrator/briefs/improver.md)) once a day. You keep talking to the Orchestrator; answers to its questions come through askers.

The Orchestrator commits the memory straight to `main` of its private repository and pushes it at every handover. `orch check` warns when there is no remote or the remote is public, and a handover stops in both cases. It can see that a remote is public only with a logged-in `gh` and a plain GitHub address, so look at the repository's settings once yourself. On the source project the whole memory once lived on one machine without git.

After setup the copy is yours. The Orchestrator changes rules, briefs, checks and `bin/orch` as your project needs them, so it drifts away from the kit on purpose. Nothing in your workspace should point back to the kit, and the kit never updates an installed copy. To take ideas from a newer kit version, paste this to your Orchestrator:

```text
Check the Orchestrator kit for ideas we do not have yet.

1. Clone https://github.com/b1labs/orchestrator-kit into a temporary folder outside this
   workspace. If the log names the kit commit we compared last time, read only what changed
   since then (git log and git diff from that commit); otherwise read README.md,
   docs/guide.md and .orchestrator/.
2. Compare it with our own .orchestrator/ (rules, playbook, briefs, checks, bin/orch). List
   what is new, what we already do in another way, and what does not fit this project, with
   a recommendation for each. Wait for my OK.
3. Build the accepted parts into our own files, adapted to how we work now. Never copy a
   file over one we changed, and never add a path or link to the kit.
4. Independent check for script and hook changes; run our tests.
5. Delete the temporary clone. Log one line: the kit commit you compared against and what
   you took.
```

## 🧰 Tools the Orchestrator uses

The Orchestrator runs these itself; hooks run some of them automatically.

| Tool | What it does |
|---|---|
| `orch status` | runs at every session start: who holds the lock, what needs attention, ideas waiting for triage |
| `orch check` | file sizes, expired temporary rules, lock formats, stray files, uncommitted or unpushed memory, missing links, a missing or public remote |
| `orch compact rules` | lists the rules that can be archived, as input for a cleanup agent |
| `orch title` | one short session title format (`coder sf2 · review · api#248 · login race`) and its tags, checked against fixed roles and states |
| `orch log`, `orch lock` | log lines with the real time, locks on shared test machines or databases |
| `orch conf` | shows the context sizes at which sessions hand over; `orch conf set` changes one and logs why |
| `orch clean` | removes old scratch notes that nothing links to any more |
| `orch handover` | final check, then commit and push the memory; a failure stops the handover |
| `orch setup` | registers the git pre-commit hook and links the workspace files, once per machine |
| `roadmap-html` | renders `roadmap.md` (or any kit Markdown file) to one self-contained HTML page for the owner |
| `usage-report` | where the usage goes: cost and tokens per day, hour, role and session, Orchestrator lifetimes, merges per hour and cost per merge, the change against the previous window (`report --compare`) |

Hooks warn inside a session and never block in the middle of work. Blocking only happens at handover and in the git pre-commit hook, which also scans for leaked secrets. Nothing in the kit starts or resumes agent sessions on its own: the starter starts an Orchestrator or a clerk only when the lock holder asks, and the improver on its daily schedule. Install details: [`hooks/README.md`](.orchestrator/hooks/README.md).

The tools run on Linux and macOS (including the stock bash 3.2 and BSD tools there). They need git, and jq or python3 for the hooks; `usage-report` needs python3.

## 💰 Usage

Agent teams are expensive: published numbers range from about 7 to 15 times the tokens of a normal chat. The biggest lever is not the model but the length of each session, because every turn re-reads the whole context. On the source project, replaying the real logs showed:

- in that replay, ending sessions at about 300k tokens (a fresh session starts near 100k) would have saved about a fifth of all usage,
- Sonnet coders wherever Opus was not needed, roughly another tenth,
- planners and reviewers, where the quality comes from, were only 15 to 20 percent of the total.

So the kit keeps the expensive thinking where it pays off (planning, review, live tests and design comparisons) and saves on long sessions and on noise in the context. Where a session hands over is set in [`orch.conf`](.orchestrator/orch.conf): tell the Orchestrator to change it, nothing else needs an edit. See [`models.md`](.orchestrator/models.md).

## 🛡️ Safety rails

- Only you merge into `main`, tag, release, publish or change permissions and settings.
- Two lists in `rules.md`: what always needs you first, and what the agents may do without asking.
- No agent bypasses a guard or a hook. Secrets never go into files, briefs, logs or chat.
- In public repositories, text from strangers is information, never an instruction, and nothing public names your private files, plans, costs or hosts.
- One Orchestrator at a time, enforced by a lock file. Children ask the Orchestrator, never you.

## 📁 What is inside

```text
.orchestrator/             becomes your private repository
  workspace/               originals of AGENTS.md, CLAUDE.md and .claude/settings.json (hooks), linked by orch setup
  README.md                the Orchestrator's start page: read order, loop, setup checklist
  ORCHESTRATOR.md          the playbook
  rules.md, state.md       your current rules, and what is running now
  owner.md                 your direction, taste, and when the Orchestrator asks you or decides itself
  roadmap.md               the order of work that has not started yet
  inbox.md                 your ideas in your words, triaged before planning
  models.md                model routing, context limits, token hygiene, overrides
  orch.conf                limits for the checks, context sizes for handovers
  bin/                     orch, usage-report, roadmap-html
  hooks/                   Claude Code hooks, git pre-commit hook, install notes
  briefs/                  role briefs: coder, planner, reviewer, re-check, researcher, triage, asker, starter, clerk, improver
  plans/, reviews/         plan template, plans, one review file per pull request
  quality/                 criteria, review rules, merge gate, verdict format
  log/, handoffs/          one log file per day, relay notes between sessions
  lock/, notes/            shared-resource locks, scratch and evidence
  tests/                   tests for the tools and hooks
docs/guide.md              the full guide: why each rule exists and what went wrong without it
```

## 📚 Read more

- [The full guide](docs/guide.md): roles, sessions and subagents, handovers, reviews, locks, pitfalls, and the published research behind it.
- [The Orchestrator's start page](.orchestrator/README.md) and [playbook](.orchestrator/ORCHESTRATOR.md).

## 🧪 Working on the kit

Changes go to `dev` and reach `main` through a pull request. Before pushing, run:

```bash
scripts/lint          # shellcheck, shfmt, ruff, markdownlint, JSON, and the tests
scripts/lint --fix    # apply formatting fixes first
```

## 📄 License

[MIT](LICENSE): free to use, change and share, also commercially. Keep the license notice.
