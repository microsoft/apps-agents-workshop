# Event360 CAB demo candidate

**Draft delivery checkpoint - October 15, 2026.** This is a small event-operations
demo, not a completed workshop lab or a generally accepted installation package.
Power Pages owner approval and full destination UI/persona testing are pending;
another solution update is expected before final release.

| File | Purpose |
|---|---|
| `Event360CABDemo_1_0_0_3_unmanaged.zip` | Sanitized native unmanaged solution candidate: Command Center, three Canvas apps, Event Hub components, schema/APIs and runtime 0.1.0.15 |
| `tools\New-Event360MinimalDemo.ps1` | Standalone Dataverse fixtures using an existing Azure CLI session |
| `tools\New-Event360SharePointDemo.ps1` | Separate maker-owned SCM companion; offline manual export supported, live path untested |
| [SETUP.md](SETUP.md) | Explicit-target setup boundaries and fixture workflow |
| `release-manifest.json` | Candidate/script hashes, unchanged embedded-payload hashes and acceptance limits |

The native source package from which this candidate was captured imported
successfully into one personal development environment. Dataverse readback
verified minimal fixtures, a subsequent incident and duplicate-free exact-request
replay. The imported Venue player received a read-only smoke check only.
**This sanitized repack is a different ZIP and has not itself been imported.**
Packing and offline checks do not establish installation or live-app acceptance.

## Before any import

Use an explicitly selected, isolated maker-owned environment. Confirm its
environment/organization IDs and URL, component scope, current remote baseline
and package hash with the component owner. Do not import over another person's
work or use an active CLI profile as target selection.

The candidate omits destination-owned organization settings, Canvas
consent-policy properties and the website hostname. Retain/compose destination
configuration and review access/bindings before import; omissions are not
requests to reset authentication, access or site settings. The native documents
retain captured Dataverse and SharePoint connection references as authored
provenance, not usable connections, access grants or target defaults. Explicit
destination connection/list/site binding is still required.

Do not assume import enables processing. Inspect the destination and, under
separate approval, enable only the synchronous operation processor
`Event360Core:ev360_operation:Create:40`. The 117 unused disabled CoreGuard
registrations were removed from the cleaned capture; do not reactivate historical
steps or weaken guards to make fixtures load. The scripts do not change step
state, roles, bindings, app publication or site activation.

## Demonstration scope

After an approved import/configuration review, follow [SETUP.md](SETUP.md) from
this folder. Dataverse and SharePoint are intentionally independent.

The Dataverse companion proposes one event, two rooms, two sessions and two custom
Event360 contacts, then uses governed APIs for two registrations/enrollments and
one incident. It reads results and links back independently. It does not create
portal users, assign people, reveal pass tokens, check in attendees, create Tasks
or Decisions, or certify intended-persona access.

The SharePoint companion consumes the successful Dataverse receipt. Makers must
provide an already approved client app/access path or use offline manual export.
It proposes isolated SCM lists/library and clearly labeled canned content, not
real AI output. It does not rebind the captured app automatically.

Command Center publication, responsive/full-state visual review, save actions,
SharePoint end-to-end behavior, Power Pages approval/activation and additional
environments remain unaccepted. A successful fixture receipt is not a statement
that those surfaces are ready.

This folder deliberately excludes internal runtime branches, tests, historical
handoffs, raw exports, logs, credentials, local targets and private receipts.
