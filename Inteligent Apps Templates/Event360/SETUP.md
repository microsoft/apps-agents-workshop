# Load Event360 sample data

Two optional PowerShell 7.1+ scripts load synthetic sample data after you import
the solution. They're independent of each other and of other repository files.

- `tools\New-Event360MinimalDemo.ps1` loads Dataverse sample data using your
  existing Azure CLI sign-in.
- `tools\New-Event360SharePointDemo.ps1` creates SharePoint sample content for
  Session Content Manager, or exports it for manual loading. It uses the result
  file from the Dataverse script.

Both scripts run in three steps:

| Mode | What it does |
|---|---|
| `Plan` (default) | Shows what would be created. No cloud calls. |
| `Preview` | Reads your environment, checks prerequisites and writes a local result file with a `baselineSha256` value. |
| `Apply` | Creates the data. Pass the `baselineSha256` from Preview; Apply stops if the environment changed since Preview. |

## Dataverse sample data

Creates one event, two rooms, two sessions and two Event360 contacts. It then
submits two registrations and one incident through the solution's operation API
and reads the results back. It doesn't create portal users, read pass tokens,
check anyone in, or create Tasks or Decisions.

**Before you start:** enable the `Event360Core:ev360_operation:Create:40`
plug-in step described in [README.md](README.md). Preview reports it as a
blocker until it's enabled.

Sign in with `az login` to the tenant that contains your environment. The
script uses that sign-in; it doesn't sign in for you. It finds `az` on your
`PATH` or in the default Windows install location; use `-AzureCliPath` for
another location.

```powershell
$dv = @{
    TargetName = 'my-dev-environment'
    EnvironmentId = '<environment-guid>'
    OrganizationId = '<organization-guid>'
    TenantId = '<tenant-guid>'
    OrganizationUrl = 'https://<organization>.crm.dynamics.com'
    SeedKey = 'demo-unique-key'
    StartUtc = [DateTimeOffset]::UtcNow
    EndUtc = [DateTimeOffset]::UtcNow.AddHours(6)
}
.\tools\New-Event360MinimalDemo.ps1 @dv
$preview = .\tools\New-Event360MinimalDemo.ps1 @dv -Mode Preview `
    -ReceiptPath .local\dv-preview.json | ConvertFrom-Json

# Review the Preview output, then:
.\tools\New-Event360MinimalDemo.ps1 @dv -Mode Apply `
    -ApprovedBaselineSha256 $preview.baselineSha256 `
    -ReceiptPath .local\dv-apply.json
```

- Use the same `$dv` values for Preview and Apply. The event window can be at
  most two days and must end at least 30 minutes in the future.
- `SeedKey` must be new: 4-32 lowercase letters, digits or hyphens, starting
  with a letter.
- Result files must not already exist, and their folder must exist.
- Keep `dv-apply.json`; the SharePoint script needs it.

## SharePoint sample data

Creates four new lists and one document library with two content packages,
their session links, a pending review, a clearly labeled sample AI review and
two text files. It uses the session IDs from your Dataverse result file and
doesn't call Dataverse.

The live path hasn't been tested. It uses an existing
[CLI for Microsoft 365](https://pnp.github.io/cli-microsoft365/) sign-in with an
app registration that can read the site, create lists and upload files. If
that's not available, use the offline export below instead.

```powershell
m365 login --authType browser --appId '<your-app-id>' --tenant '<tenant-guid>'

$sp = @{
    DataverseReceiptPath = '.local\dv-apply.json'
    SharePointSiteUrl = 'https://<tenant>.sharepoint.com/sites/<site>'
    SharePointSiteId = '<hostname>,<site-collection-guid>,<web-guid>'
}
.\tools\New-Event360SharePointDemo.ps1 @sp
$spPreview = .\tools\New-Event360SharePointDemo.ps1 @sp -Mode Preview `
    -ReceiptPath .local\sp-preview.json | ConvertFrom-Json

# Review the Preview output, then:
.\tools\New-Event360SharePointDemo.ps1 @sp -Mode Apply `
    -ApprovedBaselineSha256 $spPreview.baselineSha256 `
    -ReceiptPath .local\sp-apply.json
```

After loading, point Session Content Manager's SharePoint data sources at the
new lists and library.

### Offline export

Creates local files only; no sign-in or cloud access is needed:

```powershell
.\tools\New-Event360SharePointDemo.ps1 @sp -Mode ExportManual `
    -OutputDirectory .local\scm-manual
```

The output folder must not exist yet. It contains list schemas, row data as
JSON and CSV, two text files and an `INSTRUCTIONS.md`. In summary:

1. Create the four lists and library using the exact internal column names in
   the schema files.
2. Import packages first, then note their item IDs and SharePoint version
   numbers.
3. Replace the `{{...}}` placeholders in the remaining rows with those values,
   then import context and review rows.
4. Upload the two text files and set their metadata.

## If something fails

The scripts don't overwrite existing data, retry or clean up. If Apply fails,
its result file lists what was created and the action in progress. Check
whether that action completed before trying again with a new `SeedKey`.
