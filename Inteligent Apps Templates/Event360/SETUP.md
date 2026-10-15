# Minimal demo-data companions

**Draft candidate:** start with [README.md](README.md). The sanitized unmanaged
ZIP has not itself been imported; fixture evidence from its native source is
not acceptance of this repack. Review target configuration and bindings before
any separately approved import or write.

Two **standalone PowerShell 7 scripts** ship beside, not inside, the native ZIP.
Neither requires another repository script. Their default `Plan` is offline.

- `tools\New-Event360MinimalDemo.ps1`: **Dataverse only**, using an existing
  Azure CLI sign-in. No m365 installation, SharePoint parameters or SP access.
- `tools\New-Event360SharePointDemo.ps1`: SCM SharePoint only, using the
  **successful DV Apply receipt**. Its live path is **UNTESTED**. Makers choose
  the right existing m365 app ID and access; alternatively export offline and
  load the SharePoint data manually. SP authentication does not block DV.

## Dataverse

Creates the same seven foundation fixtures: one event, two rooms, two sessions
and two custom Event360 contacts. Two `RegisterAndEnroll` operations and one
`ReportIssue` go through `ev360_SubmitOperation`, followed by independent
registration/enrollment/issue/actor/link and allocation/sequence readback.
No direct transaction bypass, pass-token reads/exports, portal identities,
person assignments, Tasks, Decisions or check-ins are included.

Use supported existing Azure CLI authentication in the selected tenant.
The script checks `az account show` **metadata**, `WhoAmI` and
`RetrieveCurrentOrganization`; it never extracts tokens or signs in for you.
Executable discovery uses `Get-Command az`, then the standard installed path
`C:\Program Files\Microsoft SDKs\Azure\CLI2\wbin\az.cmd`. `-AzureCliPath` explicitly
selects another installed executable. No PATH/profile changes or SDK dependencies.
JSON bodies use UTF-8 `@file` arguments (including on Windows), removed after use.
For the Windows Azure CLI `.cmd` installation, its bundled Python CLI entry
point avoids `cmd.exe` interpreting OData parentheses and query separators.

```powershell
$dv = @{
    TargetName = 'my-selected-target'
    EnvironmentId = '<environment-guid>'
    OrganizationId = '<organization-guid>'
    TenantId = '<tenant-guid>'
    OrganizationUrl = 'https://<organization>.crm.dynamics.com'
    SeedKey = 'demo-unique-key'
    StartUtc = [DateTimeOffset]::UtcNow
    EndUtc = [DateTimeOffset]::UtcNow.AddHours(6)
    # Optional; default discovery also finds this existing installation:
    AzureCliPath = 'C:\Program Files\Microsoft SDKs\Azure\CLI2\wbin\az.cmd'
}
.\tools\New-Event360MinimalDemo.ps1 @dv
$preview = .\tools\New-Event360MinimalDemo.ps1 @dv -Mode Preview `
    -ReceiptPath .local\dv-preview.json | ConvertFrom-Json

# STOP: review target, script/plan hashes, baseline, proposed rows and blockers.
# Only after a ready Preview and explicit human approval of this exact baseline:
.\tools\New-Event360MinimalDemo.ps1 @dv -Mode Apply `
    -ApprovedBaselineSha256 $preview.baselineSha256 `
    -ReceiptPath .local\dv-apply.json
```

Keep the exact same UTC window for Preview/Apply: at most two days, with the end
at least 30 minutes in the future. Receipt parents must already exist; `.json`
receipt files must be new. Plan makes no cloud calls or file writes. Preview
only reads cloud state and writes its local receipt.

**Disabled processor gate:** CAB must be installed and its single synchronous
operation Create:40 processor enabled through a **separately approved operation**.
Inspect and enable only `Event360Core:ev360_operation:Create:40` in the explicitly
selected destination, then obtain a fresh ready Preview and Apply approval.
Do not enable all Core steps. These scripts never activate steps or delete them.
Enabled historical Event/Session/Contact Create:20 guards are incompatible
with this rich fixture and are reported as blockers. Do not disable/weaken
guards to run the loader. Each historical foundation guard must be absent
(the cleaned CAB) or present exactly once and disabled; duplicate registrations
also block the load. This is not a universal legacy Core loader.

In one development environment, the original native CAB import retained the
fixtures and APIs. The processor imported disabled and required separate
approval to enable only that step. Independent readback verified a subsequent
incident and duplicate-free exact-request replay. Those observations do not
prove destination activation or installation of this sanitized repack.

The imported Venue player received a read-only smoke check, not a save test or
full visual review; room issue counts displayed `Unknown`. Command Center
publication, SharePoint loading, Power Pages approval/activation and additional
destinations remain unverified. The API adapter requires UTC timestamps ending
in literal `Z`, which this loader emits.

DV completion is
`DATAVERSE_ONLY_CREATED_AND_READ_BACK_APP_RUNTIME_NOT_ACCEPTED`.
The receipt includes the canonical target, seed/window, created IDs and
`verifiedIdentities.eventId/session1Id/session2Id` for SP. It **does not** mean
SharePoint or app runtime acceptance. Preserve the original successful receipt;
SP checks its completion/plan/baseline hashes and complete identity linkage.
Hashes detect edits, not malicious forgery or current remote-state changes.
No receipt, Preview receipt, partial receipt or manually manufactured status is
a substitute for successful DV readback.

## SharePoint: maker-owned, live path UNTESTED

The second script never calls Dataverse. It uses the destination session GUIDs
in the DV receipt, not source fixture IDs or a newly generated dataset.
It proposes four **new isolated lists** and one document library with the
accepted SCM internal schema: two packages, two session contexts, a pending
human review, a clearly labeled canned AI sample and two text files. Optional
person columns remain unassigned. Native review versions are read from actual
SharePoint package items, never invented. Business `ContentVersion0=1` on a
package is not its native SharePoint version.

Makers own selection of an existing supported m365 client app ID and delegated
tenant access, for example through their approved interactive process:

```powershell
# MAKER ACTION ONLY, not needed for DV or offline export.
# Use an already approved app ID; no new registration/consent is implied.
m365 login --authType browser --appId '<maker-selected-existing-app-id>' `
    --tenant '<same-tenant-guid-as-DV-receipt>'

$sp = @{
    DataverseReceiptPath = '.local\dv-apply.json'
    SharePointSiteUrl = 'https://<tenant>.sharepoint.com/sites/<site>'
    SharePointSiteId = '<hostname>,<site-collection-guid>,<web-guid>'
}
.\tools\New-Event360SharePointDemo.ps1 @sp
$spPreview = .\tools\New-Event360SharePointDemo.ps1 @sp -Mode Preview `
    -ReceiptPath .local\sp-preview.json | ConvertFrom-Json

# Separate human approval of this site/resources/script/plan/remote baseline:
.\tools\New-Event360SharePointDemo.ps1 @sp -Mode Apply `
    -ApprovedBaselineSha256 $spPreview.baselineSha256 `
    -ReceiptPath .local\sp-apply.json
```

Preview verifies projected Graph organization tenant ID and `/me` caller,
Graph site ID/URL, SharePoint REST web ID/URL/access and paged list collisions.
The existing maker session must support those reads, list/schema creation and
file upload; access failures stop before writes. Scripts never auto-login,
switch users, inspect auth caches/status tokens, change permissions or bindings.
Observed Graph access alone does not prove SharePoint REST access. These
permissions and live commands have **not been accepted in the target tenant**;
this is a maker-validation path, not a claim that the tenant cannot support it.

## Offline manual SharePoint export

No m365, Azure CLI, authentication or cloud access is needed:

```powershell
.\tools\New-Event360SharePointDemo.ps1 @sp -Mode ExportManual `
    -OutputDirectory .local\scm-manual-new
```

The output directory must not exist and its parent must already exist.
The export only creates local assets: manifest, five readable schema JSONs,
five JSON/CSV row sets, two session-linked text files and `INSTRUCTIONS.md`.
Nothing is imported automatically.

1. Confirm the manifest's site/tenant and trusted successful DV receipt.
2. Create the four new lists and library using the schema's exact internal
   names/types/display names/required flags. `Title` is the built-in column.
   Record actual list/library GUIDs; do not guess them.
3. Import packages first, then record their resulting **item IDs** by package
   key and actual native version strings from SharePoint/version history.
4. Resolve `{{PACKAGE_1_ITEM_ID}}`, `{{PACKAGE_2_ITEM_ID}}` and
   `{{PACKAGE_1_NATIVE_VERSION}}` in contexts/reviews/AI before importing them.
   Never import unresolved markers or assume version `1.0`.
5. Import contexts and review rows. Record the resulting review item ID;
   resolve `{{REVIEW_1_ITEM_ID}}` in the files metadata.
6. Upload the two text files without overwrite; match `FileName` locally to
   actual library items and apply the other metadata fields. Do not create
   a `FileName` field or populate person assignments.
7. Independently verify schemas, all rows, package/session/file links and native
   review versions. Pending means no human decision; canned means no real AI run.

## Shared safety and verification limits

Both Apply paths reread their own approved baseline and fail on drift before
writing. DV approval is independent of SP state. Coordinate one writer per
component. Existing fixture IDs/seed keys/operation keys or SP resource names
fail closed: no overwrite, retry, automatic resume or cloud cleanup.
The partial-failure receipt records completed IDs and the pending action;
assume a failed request may have committed, reconcile manually and do not retry
an ambiguous transaction.

Six proposed SCM bindings (site URL plus five actual list GUIDs), connections,
publishing, website activation and destination access remain separately approved
operator work. Do not overwrite someone else's site. Crew supports the explicit
`eventContext=explicit&eventId=<verified-event-guid>` launch.

The scripts were exercised with offline mocks, but those checks do not establish
live SharePoint, UI, persona or cross-tenant acceptance. Internal verification
harnesses are not dependencies of this standalone delivery folder.
