# Build Session Content Manager

Build the Event360 Session Content Manager Canvas app in a blank app the user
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
  from that environment: `ev360_event` and `ev360_session`.
  Sessions must be Event360 sessions, not another table with the same label.
- [ ] Add SharePoint connections to the existing content packages, session/context
  links, human reviews, AI evidence and session document library. Provide their
  actual site URL and list/library names or URLs; do not assume sample names.
  Do not create lists, libraries, records, files or review evidence.
- [ ] In Studio Settings > Updates, enable Coauthoring. Save the app and leave
  its Studio tab open for the entire build.
- [ ] Provide the full Studio edit URL, not a player URL. Supply environment
  URL/ID only if the agent cannot determine it from that target. Complete normal
  Dataverse/SharePoint sign-in and connection consent yourself; never share secrets.

Check that the Canvas plugin and Authoring MCP are available. If absent, give
the user the missing installation/configuration step; do not launch a browser.
Once ready, connect to exactly the supplied app and immediately sync, then
inspect source schemas, actual SharePoint internal names and relationships.
Logical table names above identify the backend contract, not fixed app IDs or
formula aliases. A matching display name alone is not proof of the correct
source. Ask for missing attachments/bindings, then resync and recheck.
Never use example/historical tenant, app, environment, SharePoint site,
connection, event or record IDs as defaults.

## Target, tools and boundaries

- Use the existing Canvas app's supplied Studio URL/app ID and environment ID.
  Extract IDs from the supplied URL; ask only for missing target information or
  existing SharePoint site/list/library bindings that cannot be discovered.
  Do not infer targets from active profiles.
- The user creates/selects the app manually. Dataverse schema, SharePoint lists/library,
  relationships, permissions and review infrastructure already exist. Do not
  create an app, import a solution, provision resources, extend the data model,
  add flows/APIs/roles or manufacture AI/review evidence. Missing prerequisites
  are blockers; do not build a replacement content platform.
- Use the installed Canvas skill and Canvas Authoring MCP: connect to the exact
  supplied app's existing coauthoring session and immediately sync into
  `.local\canvas`, a source-only folder containing `.pa.yaml` files. Proceed only
  after the user completes the setup checklist. Do not open/reopen Studio or
  create a new app/session. If connection or an attached source is missing,
  state the concrete blocker and request only the necessary manual action.
  Do not bypass normal connection consent.
- Do not use Playwright, browser automation, computer use, screenshots or app
  preview/playback. Do not launch, navigate or control a browser for setup,
  sign-in, testing or report inspection. Build through authoring tools only;
  browser-based visual/runtime acceptance is outside this build.
- Edit only the supplied app and follow the recipient's normal platform and
  organization permissions. No owner questionnaire, emails or custom approval
  workflow. Preserve existing work; if another writer changes the app, resync
  and resolve conflicting edits in this chat rather than overwriting them.
- Build the app only. Do not create, seed, edit or delete test/business records,
  packages, context links, assets, reviews or AI evidence. Implement mutation
  handlers but do not execute them during this build. Existing data may be read
  for UI checks; transaction acceptance is a separate, out-of-scope exercise.
- Keep applicable safety controls enabled. Do not read/copy the original
  implementation. Use this brief, real backend metadata and supported tool
  documentation.

## Experience and authorities

Use plum navigation, evergreen actions, warm neutral cards and a distinct
AI-evidence accent. Navigation is Home, Sessions, Packages and Review Queue.
Surfaces: ContentCommandCenter, SessionsList, SessionDetail, ContentPackages,
ContentPackageDetail, ContentPackageEdit and Reviews.

Dataverse `ev360_event` and `ev360_session` supply read-only operational context.
Show the session's existing `Room name` value; a separate Rooms data source is
not required. Existing SharePoint packages, context links, document
library, human reviews and AI evidence remain their own authorities.
Do not migrate content records into Dataverse.

Support explicit All events and selected-event scope. Healthy means one linked
package, zero means Missing, multiple competing mappings mean Conflict and
block ambiguous writes. A failed read is not Missing. Counts and drilldowns
must agree. Use responsive parent widths: do not copy the historical 159 px
metric/overlay defect or obscure View/navigation actions.

## App runtime contracts (implement, do not execute during build)

Select a real session to create a package with required title and a unique
PackageKey generated once. Create/verify context using actual package ID,
Session GUID, PackageKey, DataverseRecordId and ContextType Session. Discover
existing internal names, including Package_x0020_Key,
Dataverse_x0020_Record_x0020_ID and Context_x0020_Type. If link creation fails,
retain the package ID and offer Retry link, never create another package.
Cancel creation does not write.

Package detail retains session identity, actual files and AI/human evidence.
Edit title/description on the existing package ID; compare readback with the
returned Patch revision and preserve identity/workflow. Cancel does not write.
Files are session-scoped SharePoint library items matched through
Event360SessionId, not package attachments. Open the actual library/document;
edit only supported asset metadata. Do not promise native file upload or
package-specific ownership/removal absent that model.

Keep ContentVersion0 (nullable numeric business version), SubmittedContentVersion
(review text version) and native SharePoint item revision distinct. Blank
business version stays blank; do not invent version 1 or compare business version
to native revision.

Show actual current/stale AI evidence. Re-read the exact pending review/package
pair before decisions; require valid nonblank matching business versions.
Approval completes/verifies the review, then verifies package Approved/Ready and
ApprovedVersion. Request Changes requires findings and verifies corresponding
package state. This is a cross-list sequence: display partial completion, not
imaginary atomicity. Do not manufacture a pending review or AI result.

## Delivery and measurement

Build shell, real scoped reads and complete package/context/edit/review handlers
before polishing. Trace creation, link retry, metadata edit and version-aligned
decisions through the formulas without executing mutations. Implement readback
of SharePoint IDs, links, values and revisions for runtime use. Do not create
fixtures or require live transactions to finish the build; mark them not tested.

Design all screens for phone (360-390 px) and desktop/tablet widths, including
supported populated/empty/loading/error states. Check layout formulas, full
identity, control bounds and at least 44 px actions from source; avoid clipped
cards, overlays and nested scrollers. Compile incrementally; use MCP App Checker/
accessibility checks without browser interaction. Mark rendered visual, pointer,
workflow/device/persona and runtime checks not tested; do not block build
completion or claim visual acceptance from source/compile checks.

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
