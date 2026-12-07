# Build Event Command Center

Build the Event360 Command Center experience in a model-driven app the user
selects or creates manually, using existing Dataverse tables/forms/views.
This is the complete starting brief; the agent must not create another app or backend.

## Start here: user setup checklist

First ask for the intended model-driven app URL/ID and environment URL/ID.
If setup is incomplete, show this checklist and wait for the missing manual
steps. Reuse supplied answers; do not infer the target from an active profile.

- [ ] Choose the intended environment with the existing Event360 backend.
  Create/save a model-driven app manually, or explicitly select an app to edit.
  Provide its authoring/app URL and environment details, not a sample app ID.
- [ ] Make existing Event, Registration, Issue, Session and Room tables available
  in that app's native navigation with their existing forms/views.
- [ ] Confirm access to the existing page-binding tables: `ev360_event`,
  `ev360_session`, `ev360_issue`, `ev360_task`, `ev360_decision`,
  `ev360_snapshot`, `savedquery` and `userquery`. These are logical table names,
  not fixed target IDs. No new tables, forms or records are required.
- [ ] Have the supported model-driven/GenPage plugin and MCP/PAC tools available
  with normal maker permissions. Complete any normal sign-in/consent yourself;
  never share credentials or tokens.

Canvas data-source attachment and Canvas coauthoring do not apply to this app.
Inspect the supplied app's actual metadata, sitemap, forms/views and page
bindings before edits. If access or tooling is missing, request the concrete
manual step, not browser automation or a replacement backend.
Never use example/historical tenant, app, environment, connection, event or
record IDs as defaults. Resolve current identities from the selected target.

## Target, tools and boundaries

- Use the supplied existing app URL/ID and environment URL/ID. Extract IDs from
  the supplied URL; ask only for missing target information. Discover existing
  table/form/view membership. Do not infer targets from an active profile.
- Assume schema, choices, relationships, permissions, native forms/views and
  backend already exist. Discover genuine metadata. Do not create/extend tables,
  columns, APIs, flows, roles, identity providers or fixtures; do not import a
  solution or change shared native forms.
- Use supported model-driven app/GenPage skills and available MCP/PAC authoring
  tools. Canvas Authoring MCP is not the authoring interface for this app.
  Inspect the exact existing app sitemap, selected forms/views and page bindings
  before edits. Work locally in this folder.
- Do not use Playwright, browser automation, computer use, screenshots or app
  preview/playback. Do not launch, navigate or control a browser for setup,
  sign-in, testing or report inspection. The user prepares the existing
  authoring target; build through supported authoring tools only. Browser-based
  visual/runtime acceptance is outside this build. If tooling needs a manual
  setup action, state that concrete blocker rather than automating the browser.
- Edit only the supplied app and follow the recipient's normal platform and
  organization permissions. No owner questionnaire, emails or custom approval
  workflow. Preserve existing work; resolve conflicting edits in this chat.
  GenPage upload publishes immediately: explain that effect and follow the
  recipient's publication policy. Otherwise deliver local built page source.
  Do not publish a whole solution as a shortcut.
- Build the app only. Do not create, seed, edit or delete test/business records.
  Read existing data for UI checks; do not require fixtures or live business
  transactions to finish the build. Do not execute personal-view creation as a
  test; implement that runtime behavior and mark unexecuted paths not tested.
- Use one writer and keep applicable safety controls enabled. Do not copy
  original React/source. Use this brief, existing backend metadata/runtime
  contracts and supported docs.

## Native shell and pages

Retain the model-driven host, native record forms/grids and Fluent design; do not
build a replacement Canvas or Vite shell. Arrange the existing Event,
Registration/Arrival, Issue, Session and Room surfaces using native navigation.
Do not add operational approval/execution workflows.

Build Event Readiness and an Events Overview entry inside that host. Start the
overview with genuine accessible events and Open Event/Open Readiness actions,
using real event identities, lifecycle and dates, plus loading/empty/error
states. This is a minimal usable overview requirement, not a claim of exact
parity with an uncaptured historical EventsOverview page. Record that limitation
and preserve any existing overview unless replacement was requested.

Reuse supported GenPage runtime and discovered RuntimeTypes/DataAPI contracts.
Event Readiness's existing eight bindings are `ev360_event`, `ev360_session`,
`ev360_issue`, `ev360_task`, `ev360_decision`, `ev360_snapshot`, `savedquery` and
`userquery`. Configure only the necessary page bindings to these existing tables;
missing permissions/backend/runtime are blockers, not requests for new APIs.

## Readiness and native handoff

One selected Event GUID scopes header, dates and five cards: Capacity &
allocation, Sessions, Open issues, Pending validation and Pending decisions.
Pending decisions means open Issues with Decision required Yes and no approval
lookup, not the count of historical Decision rows. Resolve actual choice values;
unknown is not a reassuring zero.

Show operational attention, session context, validation tasks, recorded decision
history and supporting snapshots, all with full identity and native Open actions.
Normalize valid Date/ISO values and format browser-local dates; invalid/missing
expiry stays Unknown. Distinguish stale evidence from current verification.
Follow paging or label partial counts and disable misleading drilldowns.
Guard late reads/event switches so old results cannot overwrite new scope.

Metric drilldowns open genuinely event/metric-filtered native grids. Reuse
existing saved-view layouts and caller-owned marked personal views, awaiting
the returned view ID. Creating/updating userquery metadata is a real write and
is app runtime behavior, not a build test or schema creation.
If unavailable, show an actionable error, not an unrelated default grid.
Record Open actions use actual entity name/GUID and supported host navigation.

## Delivery and measurement

Build native navigation and one selected-event read/drilldown slice before
polishing other panels. Check source logic and metadata for metrics, event
switching, empty/stale/partial states, local dates and native grid/record
destinations. Use supported non-browser read tools where available; do not
launch the app to test navigation or require business mutations.

Design for phone and desktop/tablet, pointer/keyboard and supported loading/error
states. Check responsive source for stacked panels, root scrolling, wrapped
identities and at least 44 px selector/card/Open targets. Build/check supported
page source without browser interaction. Mark rendered visual, navigation and
runtime checks not tested; do not block build completion or equate compilation
or upload with acceptance.

Do not auto-publish, commit, push or create generalized tooling. If blocked,
report the concrete prerequisite rather than expanding scope. Report local/
saved/published state distinctly, plus outstanding calls and acceptance gaps.

## Report (complete instructions; no companion files required)

Before building, record start time and any available opening AI-credit reading.
At handoff, record end time, actual models and closing usage if exposed. Use
supported session telemetry only if it explicitly reports AI credits (AIC).
Copilot CLI's `/usage` displays session usage; it is not a shell command and may
be accessible only to the user. If you cannot read AIC, finish with AIC marked
"Awaiting user-provided /usage reading" and tell the user to run `/usage` and
provide its AIC value after execution. Do not block or rebuild for metrics.
When the user supplies a reading, update only the report.

Use the difference between comparable opening/closing AIC readings when known.
Include retries and subagents once, without double-counting child usage.
Do not infer AIC from tokens, premium requests or pricing multipliers. Keep
report preparation separate; if a reading includes it or earlier work, label
the number as a broader session total, not build-only AIC. Unknown is not zero.

Generate `BUILD-REPORT.html` alongside this `PROMPT.md`, even if blocked.
Create a polished standalone page with inline CSS, responsive layout and print
styles, aiming for a two-minute read. Four cards show AIC, elapsed build time,
actual models and delivered state. Use just three main sections:
1. Cost & effort: usage source/window, start/end, main effort drivers and waits.
   Include a small phase/time/AIC table only if already measured.
2. Delivery & decisions: what was built, saved/local/published state, key repairs
   or decisions and remaining gaps. Distinguish source checks from untested runtime.
3. Future savings: two or three practical improvements, not invented percentages.

In collapsed "Build prompt" details, embed the full text of this `PROMPT.md`,
HTML-escaped, so the report is readable without other files. This file is the
prompt to report, not the user's chat/startup message. Do not include chat
transcripts or follow-up prompts; summarize meaningful decisions instead.
Preserve this prompt unchanged. No parent-directory files or shared templates
are needed. The handoff pair is `PROMPT.md` and `BUILD-REPORT.html` in this folder.
No dollars, conversions, hashes, release bookkeeping, required JSON or long
ledgers. Keep sensitive targets, tokens, identities and raw evidence out of the
report; raw evidence belongs in `.local`. Use static local checks only: no
browser, Playwright, previews, app changes or test data for report generation.

End your final handoff with this user-facing instruction:
"Run /usage in Copilot CLI to see session usage details. Share the reported AIC
value here so I can add it to BUILD-REPORT.html."
