# Build Venue Response

Build the Event360 Venue Response operational Canvas app in a blank app the user
selects or creates manually. This file is the complete starting brief.

## Start here: user setup checklist

First ask for the intended app's full Studio edit URL and whether this checklist
is complete. If not, show it and wait for the missing manual steps; do not
assume an app, attached data sources or coauthoring already exists. Reuse answers
already supplied instead of asking again.

- [ ] Choose the intended Power Platform environment with the existing Event360
  backend and permission to edit an app. Create and save a blank Canvas app there,
  or identify the app you explicitly want this agent to build in.
- [ ] In Studio, use Data > Add data to attach these existing Dataverse tables
  from that environment: `ev360_event`, `ev360_issue`, `ev360_session`,
  `ev360_room` and `systemuser` (Users). Do not create tables or records.
  Sessions must be Event360 `ev360_session`, not Omnichannel `msdyn_ocsession`.
- [ ] In Studio Settings > Updates, enable Coauthoring. Save the app and leave
  its Studio tab open for the entire build.
- [ ] Provide the full Studio edit URL, not a player URL. Supply environment
  URL/ID only if the agent cannot determine it from that target. Complete normal
  sign-in/connection consent yourself; never share credentials or tokens.

Check that the Canvas plugin and Authoring MCP are available. If absent, give
the user the missing installation/configuration step; do not launch a browser.
Once ready, connect to exactly the supplied app and immediately sync, then
inspect attached source schemas before building. Logical table names above
identify the backend contract, not fixed app IDs or formula aliases.
Confirm actual primary keys/relationships; a matching display name alone is not
proof of the correct source. Ask for missing attachments, then resync and
recheck. Never use example/historical tenant, app, environment, connection,
event or record IDs as defaults.

## Target, tools and boundaries

- Use the existing app's supplied Studio URL/app ID and environment ID. Extract
  IDs from the supplied URL; ask only for missing target information. Do not
  infer a target from the active profile, create an app, import a solution or
  overwrite the original Venue Response app.
- Assume the Dataverse data model, relationships, choices, permissions and
  backend already exist. Discover real metadata; do not create/recreate/extend
  schema, flows, APIs, roles, identity providers or fixtures. Missing backend
  prerequisites are blockers, not requests to build replacements.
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
  including incidents, rooms or session assignments. Implement mutation handlers
  but do not execute them during this build. Existing data may be read for UI
  checks; transaction acceptance is a separate, out-of-scope exercise.
- Keep applicable safety controls enabled. Do not read/copy reference
  implementation. Work from this brief, existing backend metadata and supported
  tool documentation.

## Experience

Use navy shell, cool gray/white cards and teal actions. Navigation is Home,
Incidents and Rooms, retaining context on details. Surfaces are Home, Incidents,
IncidentCreate, IssueDetails, Rooms, RoomDetails, RoomComparison and
SessionAssignments.

Reuse existing Dataverse `ev360_event`, `ev360_issue`, `ev360_session`,
`ev360_room` and `systemuser`. This is not a SharePoint incident app.
Scope all records by one selected Event GUID. Preserve stable-ID detail selection,
validated deep links and truthful loading/empty/error/unknown states.
Home shows actual urgent incidents and room readiness with full identity/View
actions. Never treat missing readiness or counts as green/zero.

## Three main app actions (implement, do not execute during build)

1. Create an incident with required title/description/response notes, actual
   severity/status, selected event, optional same-event session and authenticated
   reporter. Use existing native creation semantics: Photo status NotSupplied,
   Decision required No. Edit existing description, mitigation-state/response
   notes, severity and status on that GUID. Cancel makes no write; verify actual
   stored identity and fields.
2. Edit one room's capacity, availability, display/audio/seating, requirements and
   operational/equipment notes. Show linked incidents/sessions. Capacity is a
   whole number 0-100000 through a touch-sized numeric text input. Re-read stable
   identity/version before saving. Keep returned identity if verification fails
   and show Written-unverified, not success.
3. Change one explicitly selected Session Room lookup. If the source room holds
   several sessions, require exact-session selection. A replacement must be a
   different same-event room, Available, with sufficient capacity for a known
   positive session requirement, display/audio/seating Yes and known zero open
   issues. Unknown facts fail eligibility. Refresh/re-evaluate immediately before
   confirmation; changed source assignment invalidates the proposal.

Confirmation names session, old room and new room. Change only that Session Room
lookup and verify refreshed identity/version independently in Dataverse or native
Command Center. Preserve guarded assignment/clear actions. Do not claim booking,
incident resolution, allocation-counter updates or multi-record atomicity.
Any runtime rollback needs a fresh unchanged written baseline and explicit
end-user confirmation.

Build remaining search/filter/detail and responsive surfaces after these
handlers are wired. Incident/room search and filters use genuine choice values.
Photo display does not imply upload is supported; show honest unavailable-upload
messaging rather than inventing a service or extending the model.

## Delivery and measurement

Trace incident creation/edit, room edit and session reassignment through the
formulas without executing mutations. Implement stable-ID readback and
ambiguous-write reconciliation for runtime use. Do not create fixtures or
require live transactions to finish the build; mark them not tested.
Design every surface for phone (360-390 px) and desktop/tablet widths, including
supported populated/empty/loading/error states. Check layout formulas and control
bounds from source, keeping full identities/actions reachable, actions at least
44 px high and root-owned scrolling. Compile incrementally; use MCP App Checker/
accessibility checks without browser interaction. Mark rendered visual,
pointer, persona/photo/rollback and runtime checks not tested; do not block
build completion or claim visual acceptance from source/compile checks.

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
