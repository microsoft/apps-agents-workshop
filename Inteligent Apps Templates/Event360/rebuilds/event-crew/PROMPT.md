# Build Event Crew

Build the Event360 Event Crew mobile Canvas app in a blank app the user selects
or creates manually. This file is the complete starting brief.

## Start here: user setup checklist

First ask for the intended app's full Studio edit URL and whether this checklist
is complete. If not, show it and wait for the missing manual steps; do not
assume an app, attached data sources or coauthoring already exists. Reuse answers
already supplied instead of asking again.

- [ ] Choose the intended Power Platform environment with the existing Event360
  backend and permission to edit an app. Create and save a blank Canvas app there,
  or identify the app you explicitly want this agent to build in.
- [ ] In Studio, use Data > Add data to attach these existing Dataverse tables
  from that environment: `ev360_event`, `ev360_session`, `ev360_registration`,
  `ev360_contact`, `ev360_enrollment`, `ev360_checkin`, `ev360_issue`,
  `ev360_operation` and `systemuser` (Users). Do not create tables or records.
- [ ] Make the existing `ev360_RecordCheckIn` action available through the
  app's supported Dataverse action binding. The agent will inspect its actual
  signature; if unavailable, supply the existing binding, not a replacement API.
- [ ] In Studio Settings > Updates, enable Coauthoring. Save the app and leave
  its Studio tab open for the entire build.
- [ ] Provide the full Studio edit URL, not a player URL. Supply environment
  URL/ID only if the agent cannot determine it from that target. Complete normal
  sign-in/connection consent yourself; never share credentials or tokens.

Check that the Canvas plugin and Authoring MCP are available. If absent, give
the user the missing installation/configuration step; do not launch a browser.
Once ready, connect to exactly the supplied app and immediately sync, then
inspect attached source schemas and APIs before building. Logical table names
above identify the backend contract, not fixed app IDs or formula aliases.
Confirm actual primary keys/relationships and action parameter types; a matching
display name alone is not proof of the correct source. Ask for missing
attachments, then resync and recheck. Never use example/historical tenant, app,
environment, connection, event or record IDs as defaults.

## Target, tools and boundaries

- Use the existing app's supplied Studio URL/app ID and environment ID. Extract
  IDs from the supplied URL; ask only for missing target information. Do not
  infer a target from the active profile, create an app, import a solution or
  overwrite the original Event Crew app.
- Assume the Dataverse data model, relationships, choices, permissions and
  backend APIs already exist. Discover their real metadata. Do not create,
  recreate or extend schema, flows, APIs, roles, identity providers or fixtures.
  Missing backend prerequisites are blockers, not requests to build replacements.
- Use the installed Canvas skill and Canvas Authoring MCP: connect to the exact
  supplied app's existing coauthoring session and immediately sync into
  `.local\canvas`, a source-only folder containing `.pa.yaml` files. Proceed only
  after the user completes the setup checklist. Do not open/reopen Studio or
  create a new app/session. If connection or an attached source is missing,
  state the concrete blocker and request only the necessary manual action.
- Do not use Playwright, browser automation, computer use, screenshots or app
  preview/playback. Do not launch, navigate or control a browser for setup,
  sign-in, testing or report inspection. Build through authoring tools only;
  browser-based visual/runtime acceptance is outside this build.
- Edit only the supplied app and follow the recipient's normal platform and
  organization permissions. No owner questionnaire, emails or custom approval
  workflow. Preserve existing work; if another writer changes the app, resync
  and resolve conflicting edits in this chat rather than overwriting them.
- Build the app only. Do not create, seed, edit or delete test/business records,
  including check-ins, incidents or attendee data. Implement mutation handlers
  but do not execute them during this build. Existing data may be read for UI
  checks; transaction acceptance is a separate, out-of-scope exercise.
- Work in this folder. Keep applicable safety controls enabled. Do not read/copy
  the reference app's implementation. Use this brief, existing backend metadata
  and supported tool documentation. Disclose additional source/component reuse.

## Experience

Use calm teal branding, white cards and pale neutral backgrounds. Design for
360-390 px phones and desktop/tablet. Shared header/event context and bottom
navigation offer Home, Attendees, Scan and Issues.

Provide HomeScreen, CrewReadOnly, ScanScreen, CheckInConfirm, CheckInResult and
IssuesReadOnly. CrewReadOnly includes attendee and report-issue modes; report
issue need not be a separate screen.

One selected Event GUID scopes all reads/actions. Show real event identity and
registration/check-in/issue/session totals. Failed reads are not zeros. Changing
event clears stale attendee, issue and scan selections.

Attendee search starts automatically after two trimmed characters. Do not show
the entire roster by default. Support Not checked in, Checked in and Waitlisted;
cap suggestions at 25 and show the cap. Detail/enrollments use the selected
registration GUID, never gallery focus.

Use native barcode-reader table output with reachable manual entry. The existing
pass format is 64 lowercase hexadecimal characters. Never log/export tokens.
Scan/lookup does not write. Show attendee/event and masked token before explicit
confirmation.

## App runtime contracts (implement, do not execute during build)

Reuse `ev360_event`, `ev360_session`, `ev360_registration`, `ev360_contact`,
`ev360_enrollment`, `ev360_checkin`, `ev360_issue`, `ev360_operation` and
`systemuser`, verifying actual source aliases and metadata.

Use existing `Environment.ev360_RecordCheckIn` after verifying this contract:
RequestKey String, EventId Guid, PassToken String, OccurredOn DateTime;
ReceiptId Guid, CheckInId Guid, Result String, Detail String, Replayed Boolean.
No caller-supplied actor or direct Check-In Patch fallback. Retry the same intent
with the same key and occurrence time. Read back returned receipt/check-in
identity before final success. Distinguish new arrival, already checked in,
replay, expired/rejected pass and written-but-unverified outcomes.

Issues retain full identity, filters, inline detail and actual photo if present.
Report issue offers four visible priorities (Medium, High, Critical, Low),
default High, trimmed required title <=100 and description <=4000, optional
session and photo. Cancel/reset does not write. Use existing native Issue
creation with authenticated reporter and genuine choice/image metadata.
Current semantics are Open, with Decision required No for Low and Yes otherwise.
Capture the returned Issue GUID and verify saved values/photo status. Do not
invent an upload service; device capture/upload remains unverified until tested.

## Delivery and measurement

Build navigation, real reads and complete check-in/issue handlers before
polishing. Trace new arrival, duplicate, same-key replay, rejection and issue
creation through the formulas without executing mutations. Implement stable-ID
readback and ambiguous-write reconciliation for runtime use. Do not create
fixtures or require live transactions to finish the build; mark them not tested.

Design every screen for phone and desktop/tablet widths and supported
populated/empty/loading/error states. Check layout formulas and control bounds
from source, keeping identities/actions reachable, actions at least 44 px high
and root-owned scrolling. Compile incrementally; use MCP App Checker/
accessibility checks without browser interaction. Mark rendered visual,
pointer, device and runtime checks not tested; do not block build completion
or claim visual acceptance from source/compile checks.

Save the app; publishing, commits, pushes and generalized tooling are outside
this build. If blocked, report the concrete prerequisite rather than expanding
scope. Report built/saved state, limitations and outstanding calls.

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
