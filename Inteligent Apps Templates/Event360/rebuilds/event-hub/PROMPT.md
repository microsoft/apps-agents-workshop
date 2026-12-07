# Build Event Hub

Build the attendee-facing Event360 Event Hub on a Power Pages site the user
selects or provisions manually. This file is the complete starting brief.

## Start here: user setup checklist

First ask for the intended Power Pages site URL/website ID and environment
URL/ID. If setup is incomplete, show this checklist and wait for the missing
manual steps. Reuse supplied answers; do not infer targets from active profiles.

- [ ] Choose the intended environment with the existing Event360 backend.
  Provision a site manually, or explicitly select an existing site to edit.
  Provide its site URL and website/environment identities where not discoverable.
- [ ] Confirm that the site already has the intended identity provider,
  authenticated/anonymous access and table permissions configured. Do not give
  the agent credentials or broaden access just to get a build working.
- [ ] Confirm existing event/session/room catalog access and the existing
  `/_api/serverlogics/register-attendee` endpoint for caller registration,
  enrollment and pass data. Do not create endpoints, tables or test records.
- [ ] Have the Power Pages plugin and supported MCP/PAC authoring tools available
  with normal site authoring/download access. Complete normal sign-in/consent
  yourself. Supply existing configuration/bindings that cannot be discovered.

Canvas data-source attachment and Canvas coauthoring do not apply to this site.
Read this exact site's source/configuration before editing and verify real
schema/relationships, endpoint contracts and bindings using supported read tools.
Ask for missing manual prerequisites without opening a browser or changing auth.
Never use example/historical tenant, website, environment, connection, event or
record IDs as defaults. Resolve current identities from the selected target.

## Target, tools and boundaries

- Use the supplied existing site URL/website ID and environment URL/ID. Extract
  identifiers from the supplied URL where possible; ask only for missing target
  information. Do not infer targets from active profiles or create,
  provision or activate another site.
- Assume Dataverse tables/relationships/choices, identity configuration,
  permissions and registration server logic already exist. Do not create/extend
  the data model, server endpoints, flows, roles or identity providers. Missing
  prerequisites are blockers; do not fabricate replacement booking services.
- Use the relevant installed Power Pages skills and supported available MCP/PAC
  tools. Canvas Authoring MCP is not the authoring interface for this site.
  Read the exact site's current authoring/configuration baseline first.
- Do not use Playwright, browser automation, computer use, screenshots or site
  preview/playback. Do not launch, navigate or control a browser for setup,
  sign-in, testing or report inspection. The user prepares the existing
  authoring target; build through supported authoring tools only. Browser-based
  visual/runtime acceptance is outside this build. If tooling needs a manual
  setup action, state that concrete blocker rather than automating the browser.
- Edit only the supplied site and follow the recipient's normal platform and
  organization permissions. No owner questionnaire, emails or custom approval
  workflow. Preserve destination auth/access settings and existing content;
  resolve conflicting edits in this chat rather than overwriting them.
- Build the frontend only. Do not create, seed, edit or delete test/business
  records, including registrations, enrollments or users. Implement submission
  handlers but do not execute them during this build. Existing catalogs and
  caller projections may be read; transaction acceptance is out of scope.
- Work in this folder with one authoring writer.
  Keep applicable safety controls enabled. Do not copy original frontend source.
  Use this brief, existing backend metadata/contracts and supported docs.

## Experience

Use indigo branding, spacious cards, responsive navigation and light/dark themes.
This is an attendee website, not a venue console or a new registration service.
Routes are `/`, `/event/:id`, `/sessions`, `/registration`, `/confirmation`,
`/schedule` and `/pass`; `/events` redirects to Home. Preserve supported sign-in/
profile paths and direct-link refresh. Navigation offers Events, Sessions,
My Schedule and My Pass.

Show real event/session catalog, search/filter, full identities, schedule, room,
speaker and confirmed/waitlist/closed/unknown states. Resolve current room from
the existing authoritative Session Room relationship; reconcile legacy display
text in presentation without adding a field or changing records.
Return from sign-in to the intended event/session. Do not widen anonymous access
or create users/accounts to work around authentication failures.

## App runtime contracts (implement, do not execute submissions during build)

Registration is Sessions -> Review & consent -> Submit. Select 1-8 sessions;
retain exact event scope and drafts across Back/sign-in. Separate existing
enrollments from additions. Warn about overlaps without inventing a prohibition.
Require separate Terms and Privacy acknowledgments and accurate existing
policy destinations; do not invent legal content.

Verify/reuse `/_api/serverlogics/register-attendee`. GET projects the caller's
registrations, optionally by eventId. POST takes eventId, sessionIds and consent;
the server derives the caller. Use supported auth/anti-forgery handling, disable
duplicate submission and inspect nested/per-session outcomes. If this endpoint
is absent, stop that write slice and report the existing-backend prerequisite.
Do not implement it as part of this frontend build.

After submit, re-read registrations/enrollments. Show mixed confirmed/waitlisted/
rejected additions honestly, preserving successful additions and explaining
failures. Never claim atomicity, race-safe capacity or an operation receipt from
this captured direct-write endpoint. Counters are not browser-owned writable
fields. Adding/retrying a session must not create a second event admission.
Reconcile ambiguous completion before retrying.

My Schedule reconstructs actual caller enrollments and their event/time/room.
My Pass selects the correct event and uses the returned opaque token for QR,
backup code and print. Never generate a substitute token, log it, put it in a
URL or persist it in browser storage. A waitlisted pass does not grant admission;
staff check-in is authoritative. Missing pass and failed reads are different.

## Delivery and measurement

Build shell, real catalogs and complete registration-to-pass/readback handlers
before polishing. Trace consent errors, single/multiple/additional sessions,
same-session retry and partial outcomes through the source without submitting
registrations. Implement independent readback for runtime use. Do not create
fixtures or require live transactions to finish the build; mark them not tested.

Design for phone/desktop, light/dark, direct links and supported populated/empty/
loading/error states. Check responsive source for full identities, at least
44 px phone actions, accessible labels/focus and root-owned scrolling. Trace
schedule/pass refresh, expired/multiple-event cases and print styles in source.
Use existing local build/check commands without browser interaction. Mark
rendered visual, sign-in, navigation, print and runtime checks not tested;
do not block build completion or claim acceptance from source/build checks.
Cross-app pass-to-Crew arrival is separate integration acceptance, never assumed.

No automatic upload, publication, activation, auth-setting changes, commits,
pushes or generalized tooling. If blocked, report the concrete prerequisite
rather than expanding scope. Report built/saved state, acceptance gaps and
outstanding calls.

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
