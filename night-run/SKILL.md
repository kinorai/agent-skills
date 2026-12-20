---
name: night-run
description: Plan and start an unattended night run on the current repo. It asks which audit and overhaul jobs to run, marking as (Recommended) the jobs the repo's history says are due. The jobs are security, state machines, tech debt, design, logging, tests, copy, break-ui, accessibility, mobile, performance and QA. It then runs each job as a child that opens, reviews and merges its own PR. It asks the remaining decisions at the end, each with its recommended option. User-invoked only.
disable-model-invocation: true
argument-hint: "[job ids…] [--no-merge]"
---

# Night run

The user typed `/night-run` (or `$night-run`). Ask which jobs to run, build
one self-contained orchestrator prompt from `references/`, then start it
now or schedule it. The run itself asks nothing until its report. Each
step has a **Done when** line; reach it before moving on.

```
1 tools ─► 2 repo facts ─► 3 history ─► 4 ask: jobs ─► 5 ask: merge, when ─► 6 build prompt ─► 7 start or schedule
```

Arguments: `$ARGUMENTS` (a client that does not substitute it passes them
as the plain text after the command).

- Job ids (from `references/jobs.md`) pick the jobs and skip step 4. If
  one is not a job id, say so, list the ids, and ask step 4 instead.
- `--no-merge` sets the merge mode and skips that question.

## 1. Find the tools

Find out what this session can do. Do not guess, and do not install
anything.

- **Children.** The run needs children that work in their own worktrees
  and wake the orchestrator when they finish.
  - In a T3 Code thread with Orchestrator V2: `delegate_task` with
    `isolation: "worktree"`. Call `orchestrator_capabilities` once and
    note the models you may use.
  - In Claude Code: the `Agent` tool with `isolation: "worktree"`.
  - With neither: say that the run needs one of them, and stop.
- **Questions.** The question tool: `AskUserQuestion` in Claude Code, or
  the client's equivalent. Without one, ask in plain text with numbered
  options, and wait for the answer.
- **Scheduling.** A tool that starts a prompt later, in its own thread, on
  this machine, in this repo's project: `schedule_task` in T3 Code. Only
  with one does step 5 offer "tonight". A cloud scheduler does not count:
  it has none of this machine's worktrees, databases or fakes. Neither
  does a timer that fires only while this session stays open.
- **Review.** The review the children run once per PR:
  `/code-review medium --fix` in Claude Code, else the client's own review
  command. With none, children skip it, and the orchestrator reviews each
  PR's diff itself before the merge.
- **Unattended.** The run merges, pushes and force-pushes its own branches
  with no one there. If this session asks permission for such commands, a
  "Now" run stalls at the first one. Say so, and offer "Tonight" or a
  mode that allows them.
- **Commands.** `gh` (signed in), `git` and `jq`.

**Done when:** you know the child tool, the question tool, the review,
whether a schedule tool exists, and whether the session can run
unattended.

## 2. Read the repo facts

Read AGENTS.md (or CLAUDE.md), README.md and the CI workflow. Note each fact
below, in a line or two. Write "none" for a fact the repo does not have.
Never guess a command.

- the repo (`owner/name`) and its default branch;
- the setup in a fresh worktree: install, env file, codegen;
- the checks (types, lint, unit tests) and the e2e command;
- how a job gets a database of its own;
- what a merge releases or deploys, and where its health shows;
- how to read the memory free for agents, if the docs name a limit, else
  `free -h`;
- the commit and PR trailers this session must add, and the repo's merge
  method (default: rebase, delete the branch).

The repo's rules win over this skill's. Copy the ones that touch PRs,
pushes and merges into the facts.

**Done when:** every fact has a value or "none".

## 3. Read the history

Run `<this skill's folder>/scripts/history.sh` from inside the repo. It prints each job's last run:
its PR, the day it merged, and the days and commits since.

Mark each job (Recommended) by its **reco** line in `references/jobs.md`.
When the repo's state makes a job pointless, drop its mark and say why:
logging that already exists, a mobile job on a repo with no UI, deepsec on
a repo with no code it reads. untangle and deepsec usually open no PR, so
the history shows them as never run. Mark them as the rule says anyway:
a run that finds nothing opens no PR and costs only its child's time.

Show the user the table (job, last run, days, commits since, recommended)
in one message before you ask. Put it in a message the user can read in
full while the question is open.

**Done when:** every job has a mark or none, and the user can see why.

## 4. Ask which jobs

Skip this step if `$ARGUMENTS` named the jobs.

Make one call to the question tool with 4 questions. Each question has
`multiSelect: true` and 4 options. Group the jobs in run order, with these
headers (12 characters at most):

1. `Security`: untangle, security-audit, deepsec, hardening
2. `Structure`: state-machines, zero-debt, design, architecture
3. `Logs & tests`: logging, tests, taglines, break-ui
4. `UI & QA`: a11y, mobile, perf, qa

Write each option as follows:

- **Label:** the job id, plus " (Recommended)" when it is marked.
- **Description:** what the job does in a few words, then its last run,
  for example "last: #88, 15 days, 196 commits" or "never ran".

Each question's text says that the (Recommended) ones are the history's
picks, and that picking none in a group skips that group.

If the user picks no job at all, say so and stop.

**Done when:** you have the list of jobs to run.

## 5. Ask how and when

Make one more call to the question tool, with only the questions that
apply. Skip the call when none does.

- **Merge:** skip it if `--no-merge` was given. With no CI on the repo,
  skip it too and use "Open PRs only": local checks alone never merge.
  Options:
  - "Merge each PR (Recommended)": each PR merges after green CI and one
    review, so it releases and deploys if the repo does, for up to 26
    hours, into the next working day;
  - "Open PRs only": the run opens, checks and reviews its PRs and merges
    nothing. The jobs then all start from today's default branch and do
    not build on each other. qa does not run. You merge in run order,
    rebasing as you go.
- **When:** only if a schedule tool exists. Options:
  - "Now (Recommended)": this thread runs it;
  - "Tonight 20:00": scheduled, in the user's time zone if you know it,
    else "Tonight 20:00 UTC". Once 20:00 has passed, offer "Tomorrow
    20:00". The automatic "Other" answer takes another time.

If "Open PRs only" and qa was picked, drop qa and say why.

The run's time limits count from its start (the scheduled time for a
scheduled run):

- last job start at +18 h;
- no merge after +26 h.

**Done when:** you know the merge mode and when the run starts.

## 6. Build the prompt

1. Fill in `references/orchestrator.md`, every field:

   | Field | Value |
   | --- | --- |
   | `REPO`, `DEFAULT_BRANCH`, `SETUP`, `CHECKS`, `E2E`, `OWN_DB`, `MEMORY_CHECK` | the repo facts of step 2 |
   | `REPO_FACTS` | all of step 2's facts, as a short list |
   | `COMMIT_TRAILER`, `PR_TRAILER` | the session's trailers; delete the bullet if there are none |
   | `CHILD_TOOL`, `REVIEW`, `QUESTION_TOOL` | step 1, as tool names with their settings (worktree isolation, model, effort) |
   | `MERGE_WORDS` | "merge them" or "leave them open for the user to merge" |
   | `START`, `LAST_JOB_AT`, `NO_MERGE_AT` | ISO 8601 times with their zone: the start, +18 h, +26 h |
   | `RUN_DIR` | the folder of step 4 below |
   | `SEQUENCE` | the picked job ids in run order, joined by " → ", untangle left out (it runs alongside) |
   | `BRIEFS` | step 2 below |
   | `MERGE_SECTION` | step 3 below |

   When a fact is "none", replace its whole bullet with "This repo has no
   <fact>: skip it." Never leave a sentence like "Run none".
2. Add the picked jobs' briefs from `references/jobs.md`, in run order. Each
   brief goes in word for word, with its id and effort.
3. Fill the merge section:
   - **Merge each PR:**
     - Merge a PR only when all of these hold:
       - CI is green on its head, or CI ignores all its files;
       - the one review ran on the head that first went green, and
         anything after it only adds that review's fixes or a clean
         rebase;
       - the diff holds no "needs a decision" change. If it does, a child
         takes that change out.
     - Before each merge, `git fetch`. If the default branch moved, a child
       rebases the branch and runs `git push --force-with-lease`. A rebase
       with conflicts needs green CI and the review again. A clean rebase
       needs only green CI again.
     - Merge with the repo's merge method, as
       `gh pr merge <n> -R <owner/name>`. Never squash unless the repo says
       so. With `-R`, gh works on GitHub only and leaves alone the local
       branch, which a child's worktree may still hold.
     - After each merge, read the default branch's CI and its logs for
       errors, warnings and flaky tests. Then check the release and the
       deploy's logs as the repo facts say.
     - If the branch goes red or the deploy logs errors, stop. A child
       fixes it forward before the next job starts.
   - **Open PRs only:** the orchestrator leaves every PR open, green and
     reviewed, and lists them in the report in run order. Each job starts
     from the default branch as it is, so jobs do not build on each other.
     Replace the Order section's first bullet with that.
4. Write the prompt to the run's file:

```bash
RUN_DIR="$(git rev-parse --path-format=absolute --git-common-dir)/night-run"
mkdir -p "$RUN_DIR"   # inside .git: never committed, readable from every worktree
```

Name the file `<YYYY-MM-DD-HHMM>.md`. Show the user its path.

Before you go on, read the prompt once as the orchestrator would see it,
with nothing else. Every `{{…}}` must be filled in. Every command must come
from the repo facts.

**Done when:** the file holds the whole prompt, with no field left empty.

## 7. Start it

- **Now:** this thread becomes the orchestrator. Follow the file's prompt
  from its first line. Re-read the file after any compaction: the file is
  the truth, not your memory.
- **Tonight:** schedule the file's whole text as the prompt of a one-time
  task at that time, in this repo's project. Say when it starts and how to
  cancel it (the scheduled task's id).

**Done when:** the run is going, or it is scheduled and the user has its
id.

## Why it works this way

- **One job, one child, one PR.** A child's context holds one job. If the
  run stops early, everything merged so far is whole.
- **Jobs in sequence.** Each job builds on the merged result of the last.
  Security goes first, because if the run stops, the most important work is
  in. QA goes last, on everything merged.
- **Split, don't hold.** A change that needs the user is kept out of its
  PR, so one question never blocks a night of work.
- **Questions with the pick marked, at the end.** An unattended run cannot
  ask. Asking at the end, one question per decision with the recommended
  option first, means a short "go" can never be misread.
