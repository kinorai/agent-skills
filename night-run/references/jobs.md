# The jobs

Each job has:

- an **id**: its PR label (`night:<id>`) and its name in the questions;
- an **effort** for its child;
- **reco**: when step 3 of SKILL.md marks it (Recommended);
- **keywords**: what `scripts/history.sh` looks for in the titles of older
  `night:` PRs, which have no label;
- its **brief**, which goes into the child's prompt word for word.

The default reco rule, written `default` below, marks a job when:

- it never ran;
- or its last run is 30 days old or more;
- or 40 commits or more landed on the default branch since then.

The order below is the run order: security first, so the most important
work is merged if the run stops early. Then correctness, then deletion and
structure, then logging and tests on the new structure, then the UI, then
performance on the final code, then QA on everything merged.

---

## untangle

- effort: medium. Runs alongside the sequence from the start. Report only, no PR.
- reco: default.
- keywords: `\buntangle`

Run the skill `caldoai/skills@untangle-codebase` in report mode only. Open
no PR. Output: its findings, which the orchestrator passes into the briefs of
the jobs zero-debt, design and architecture. Each of those re-checks every
finding against the current default branch first. Also say whether the skill
is worth keeping for this repo.

## security-audit

- effort: high.
- reco: default.
- keywords: `\bsecurity\b|\bauth\b|\baudit\b`

Run a full codebase audit with the skill
`cloudflare/security-audit-skill@security-audit`. Fix the high-confidence
findings. Cover every AI tool the app gives a model, if it has any: prompt
injection from content the app fetches, and a tool acting on another user's
data. Also cover the auth setup, with the auth library's own
security-practices skill if one exists.

## deepsec

- effort: high.
- reco: default.
- keywords: `\bdeepsec\b`

Run Vercel's deepsec on the repo. Find out how through the `search` skill
if one is installed, else from its README. Triage false positives and fix
the real findings. Skip anything security-audit fixed. If deepsec needs a
paid key, credits or an account the run does not already have, ask nothing:
end the job with no PR and say so. The orchestrator then lists it under the
user's decisions.

## hardening

- effort: medium.
- reco: default.
- keywords: `\bharden|\bvalidat`

Run the skill `addyosmani/agent-skills@security-and-hardening`. Check
every input and boundary: the parsing of each external API's answer, server
actions, route handlers, and the inputs of any AI tool. Add the validation
that is missing. Skip what security-audit and deepsec covered.

## state-machines

- effort: high.
- reco: default.
- keywords: `state.machine|\brace\b|\bstuck\b`

Prompt: "find all of the implicit state machines in my app". Make one
explicit only where that fixes a real bug: an impossible state, a race, a
stuck flag, or a one-way door with no way back. Write a failing test first
for each bug. Look first at multi-step domain flows such as stages,
background runs, onboarding and conversations.

## zero-debt

- effort: medium.
- reco: default.
- keywords: `\bdebt\b|\bcruft\b`

Run the `zero-tech-debt` skill over the whole codebase. Delete
compatibility cruft and accidental complexity. Delete first, then refactor.
Fix comments, headers and docs that the code proves wrong.

## design

- effort: medium.
- reco: default.
- keywords: `\bdesign\b|\bshallow\b`

Run the `codebase-design` skill. Find shallow modules and the chances to
deepen them. Build only the clear wins, and list the rest in the PR body.

## architecture

- effort: medium.
- reco: default.
- keywords: `\barchitecture\b`

Run the skill `mattpocock/skills@improve-codebase-architecture`, with the
same rule as design: build the clear wins, list the rest. Skip anything
design covered.

## logging

- effort: medium.
- reco: only when it never ran. Logging is a feature, not an audit.
- keywords: `\blogs?\b|\blogging\b`

Add structured server logs that let someone replay one visit: what the
person did, the key steps inside the app, and what they saw at the end.

- Use the logger the stack already has (pino for Node). Write JSON lines
  to stdout.
- Put a visit or session ID on every line. That is the session's ID or a
  random visit ID, never a session token or a cookie value.
- Log the key steps of each use case.
- Log browser events only through an authenticated route, and never with
  what the person typed.
- Never log a password, a token, an email address or any personal data.
  A test proves that none reaches a log line.
- Fit the repo's layers: if it has ports and fakes, the logger is a port
  with a fake.

## tests

- effort: medium.
- reco: default.
- keywords: `\btests?\b`

Improve all of the repo's tests.

0. Research tools, tips and optimizations for this test stack, with and
   without AI agents, through the `search` skill if one is installed.
1. Review every test: what to delete, clean up, refactor or change.
   - Delete the tests you are highly confident about.
   - Refactor the ones you are highly confident about.
   - Tests you recommend deleting but are not sure about stay in place.
     List them in the PR body under "Needs a decision". They do not hold
     the PR.
2. Once every test is reviewed, optimize for speed and resource use.
   Watch the RAM: other agents may be running.

Follow the repo's own test rules (AGENTS.md).

## taglines

- effort: medium.
- reco: default.
- keywords: `\btaglines?\b|\bslogans?\b|\bfiller\b`

Cut the taglines.

- Remove decorative subtitles, slogans and filler lines that tell the user
  nothing.
- Rewrite the half-useful lines into plain, short text. Use the
  `impeccable` skill if it is installed.
- Never touch trust or safety explanations, privacy, terms, or any legal,
  consent or data-processor text.
- The PR body lists every line before and after, with phone and desktop
  screenshots.

## break-ui

- effort: medium.
- reco: default.
- keywords: `break-ui|worst.case`

Run the `break-ui` skill on every screen with worst-case data:

- long titles and names;
- missing values;
- zero results and huge counts;
- non-Latin and right-to-left text, and emoji.

Fix what breaks, on phone and desktop. For a fix that needs a pattern (a
long list, an empty state, a truncation), take references from real
production apps with a design-reference MCP if the repo declares one. If it
does not answer, go on without it. The PR body lists every break and its
fix, with screenshots.

## a11y

- effort: medium.
- reco: default.
- keywords: `\ba11y\b|accessib|\baxe\b`

Run the `accessibility` skill (WCAG 2.2) on every screen, phone and
desktop. Check:

- keyboard paths;
- focus order, and focus return when a drawer or dialog closes;
- labels and screen-reader names;
- contrast.

Extend the repo's automated accessibility check (axe or similar) to every
screen it misses. Fix the high-confidence findings.

## mobile

- effort: high.
- reco: default.
- keywords: `\bmobile\b|\bnative\b`

Make taps feel native on a phone:

- tap feedback on every control;
- no action that only shows on hover;
- safe-area insets;
- no zoom when an input gets focus (16 px text or more);
- touch targets of 44 px or more;
- no tap delay;
- the navigation drawer opens from the top bar.

Keep the a11y job's work: re-run the accessibility check and the focus
tests. Take references for native-feeling phone patterns from a
design-reference MCP if the repo declares one. List step-by-step phone
test steps in the PR body, for the user to try on a real device afterwards.

## perf

- effort: high.
- reco: default.
- keywords: `\bperf\b|performance`

A performance overhaul, the last code change before QA. Measure before and
after, and keep each change only if it measurably helps. Before any
`EXPLAIN ANALYZE`, seed a database of the job's own with about 100k
synthetic rows (`generate_series`, no personal data). Cover:

- **API calls:** sequential awaits that could run together (check that each
  pair is truly independent first), duplicate fetches, waterfalls between
  server and client, over-fetching.
- **Database:** N+1 queries, selecting only the columns needed, missing
  indexes, transactions held too long, the hottest queries.
- **Server:** parsing you don't need, regexes built once at module level,
  caching where the data allows. Read the framework's own docs in
  `node_modules` first.
- **Front end:** bundle size per route, client components that could be
  server components, re-renders, image and font loading, and Core Web
  Vitals (LCP, INP, CLS) on the phone layout.

The PR body has a before/after table of the numbers.

## qa

- effort: high. Always last.
- reco: when commits landed since the last QA run (commits since > 0), or
  it never ran. Not offered in "Open PRs only" mode: nothing merged to test.
- keywords: `\bqa\b`

A QA pass on the final default branch, after everything else has merged.
Act like a human QA tester.

1. Build for production and run the production server with the repo's
   test environment and fakes (README, AGENTS.md).
2. Drive the real app with Playwright as a user would, on the phone layout
   (390x844, touch, the drawer) and on desktop:
   - sign-up, sign-in, sign-out and an expired session;
   - every main flow, forward and back, including archive and restore;
   - empty states and zero results;
   - settings;
   - back and forward, reload in the middle of an action, network off,
     bad input.
3. Record every bug with exact steps, expected and actual, and a
   screenshot.
4. Fix the clear bugs in one PR: a failing test first, or before and after
   screenshots for a purely visual bug.
5. List the product questions under "Needs a decision".
