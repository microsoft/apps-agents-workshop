#Requires -Version 7.1
<#
.SYNOPSIS
Standalone SCM companion. Plan and ExportManual are offline. Live path is UNTESTED.
.DESCRIPTION
Consumes a completed Dataverse-only receipt. Uses an existing maker-owned m365
session only for Preview/Apply. Never signs in, reads tokens, calls Dataverse,
changes permissions/bindings, overwrites resources, retries, or cleans up cloud data.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$DataverseReceiptPath,
    [Parameter(Mandatory)][string]$SharePointSiteUrl,
    [Parameter(Mandatory)][string]$SharePointSiteId,
    [ValidateSet('Plan', 'Preview', 'Apply', 'ExportManual', IgnoreCase = $false)][string]$Mode = 'Plan',
    [string]$ReceiptPath,
    [string]$ApprovedBaselineSha256,
    [string]$OutputDirectory
)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
function Require([bool]$Condition, [string]$Message) {
    if (-not $Condition) { throw "EVENT360_SP_$Message" }
}
function Json($Value) { ConvertTo-Json -InputObject $Value -Depth 40 -Compress }
function CanonicalJson($Value) {
    if ($Value -is [DateTime] -or $Value -is [DateTimeOffset] -or
        ($Value -is [string] -and $Value -cmatch '^\d{4}-\d\d-\d\dT\d\d:\d\d:\d\d(?:\.\d+)?(?:Z|[+-]\d\d:\d\d)$')) {
        $timestamp = if ($Value -is [string]) {
            [DateTimeOffset]::Parse($Value, [Globalization.CultureInfo]::InvariantCulture)
        } else { [DateTimeOffset]$Value }
        return Json ($timestamp.ToUniversalTime().ToString('o'))
    }
    if ($Value -is [System.Collections.IDictionary]) {
        [string[]]$keys = @($Value.Keys)
        [Array]::Sort($keys, [StringComparer]::Ordinal)
        $parts = foreach ($key in $keys) { (Json $key) + ':' + (CanonicalJson $Value[$key]) }
        return '{' + ($parts -join ',') + '}'
    }
    if ($Value -is [System.Collections.IEnumerable] -and $Value -isnot [string]) {
        $parts = foreach ($item in $Value) { CanonicalJson $item }
        return '[' + ($parts -join ',') + ']'
    }
    Json $Value
}
function Hash($Value) {
    [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData(
        [Text.Encoding]::UTF8.GetBytes((CanonicalJson $Value)))).ToLowerInvariant()
}
function GuidText($Value) {
    $id = [Guid]::Parse($Value)
    Require ($id -ne [Guid]::Empty -and $Value -ceq $id.ToString('D')) 'DV_RECEIPT_GUID'
}
function Native([string[]]$Arguments) {
    $output = & m365 @Arguments 2>&1 | Out-String
    Require ($LASTEXITCODE -eq 0) "CLI_FAILED: $output"
    Require (-not [string]::IsNullOrWhiteSpace($output)) 'CLI_EMPTY_RESPONSE'
    ConvertFrom-Json -InputObject $output -AsHashtable
}
function Request([string]$Url, [string]$Resource, [string]$Method = 'get', $Body) {
    $uri = [Uri]$Url
    $sitePath = "/v1.0/sites/$SharePointSiteId"
    $allowed = ($uri.Host -ceq 'graph.microsoft.com' -and
        ($uri.AbsolutePath -ceq $sitePath -or $uri.AbsolutePath.StartsWith("$sitePath/") -or
        $uri.AbsolutePath -cin @('/v1.0/me', '/v1.0/organization'))) -or
        ($uri.Host -ceq $site.Host -and $uri.AbsolutePath.StartsWith("$($site.AbsolutePath.TrimEnd('/'))/_api/"))
    Require ($uri.Scheme -ceq 'https' -and $uri.IsDefaultPort -and -not $uri.UserInfo -and -not $uri.Fragment -and $allowed) 'REQUEST_OUTSIDE_SELECTED_TARGET'
    $arguments = @('request', '--url', $Url, '--resource', $Resource, '--method', $Method, '--output', 'json')
    if ($null -ne $Body) { $arguments += @('--body', (Json $Body)) }
    Native $arguments
}
function Graph([string]$Path, [string]$Method = 'get', $Body) {
    Request "$graph/$Path" 'https://graph.microsoft.com' $Method $Body
}
function Read-SharePoint([string]$Path) {
    $response = Request "$($site.AbsoluteUri.TrimEnd('/'))/_api/$Path" $site.GetLeftPart([UriPartial]::Authority)
    if ($response.ContainsKey('d')) { return $response.d }
    $response
}
function Collection([string]$Url) {
    $rows = [Collections.Generic.List[object]]::new()
    $pages = 0
    do {
        Require (++$pages -le 100) 'PAGING_LIMIT'
        $response = Request $Url 'https://graph.microsoft.com'
        Require ($response.ContainsKey('value')) 'COLLECTION_RESPONSE'
        foreach ($row in $response.value) { $rows.Add($row) }
        $Url = $response['@odata.nextLink']
    } while ($Url)
    $rows.ToArray()
}
function Columns([hashtable]$Groups) {
    foreach ($kind in ($Groups.Keys | Sort-Object)) {
        foreach ($name in $Groups[$kind].Split(' ', [StringSplitOptions]::RemoveEmptyEntries)) {
            $column = [ordered]@{name=$name; displayName=$name; required=$false}
            switch ($kind) {
                text { $column.text = @{allowMultipleLines=$false; maxLength=255} }
                multiline { $column.text = @{allowMultipleLines=$true; textType='plain'} }
                number { $column.number = @{decimalPlaces='automatic'} }
                boolean { $column.boolean = @{} }
                date { $column.dateTime = @{format='dateOnly'; displayAs='default'} }
                person { $column.personOrGroup = @{allowMultipleSelection=$false; chooseFromType='peopleOnly'} }
                choice { $column.choice = @{choices=@('Session'); allowTextEntry=$false; displayAs='dropDownMenu'} }
            }
            if ($name -ceq 'Package_x0020_Key') { $column.displayName = 'PackageKey'; $column.required=$true }
            if ($name -ceq 'ContentVersion0') { $column.displayName = 'ContentVersion' }
            if ($name -ceq 'Context_x0020_Type') { $column.displayName = 'ContextType'; $column.required=$true }
            if ($name -ceq 'Dataverse_x0020_Record_x0020_ID') { $column.displayName = 'DataverseRecordId'; $column.required=$true }
            $column
        }
    }
}
function Preflight {
    # Only projected public identity metadata, never status/token/cache output.
    $tenants = @(Collection 'https://graph.microsoft.com/v1.0/organization?$select=id')
    Require ($tenants.Count -eq 1 -and $tenants[0].id -eq $dv.plan.target.tenantId) 'TENANT_MISMATCH'
    $caller = Request 'https://graph.microsoft.com/v1.0/me?$select=id,userPrincipalName' 'https://graph.microsoft.com'
    GuidText $caller.id
    Require ([bool]$caller.userPrincipalName) 'MAKER_CALLER_REQUIRED'
    $observedSite = Graph '?$select=id,webUrl'
    Require ($observedSite.id -ceq $SharePointSiteId -and
        $observedSite.webUrl.TrimEnd('/') -ieq $site.AbsoluteUri.TrimEnd('/')) 'SHAREPOINT_SITE_MISMATCH'
    # Verify SharePoint REST access too, before any Graph list creation.
    $web = Read-SharePoint 'web?$select=Id,Url'
    Require ($web.Url.TrimEnd('/') -ieq $site.AbsoluteUri.TrimEnd('/') -and
        $web.Id -ieq $SharePointSiteId.Split(',')[2]) 'SHAREPOINT_WEB_MISMATCH'
    $lists = @(Collection "$graph/lists?`$select=id,displayName,webUrl,eTag,lastModifiedDateTime")
    foreach ($list in $lists) {
        Require (-not ($resources.name -icontains $list.displayName)) "EXISTING_SHAREPOINT_RESOURCE: $($list.displayName)"
    }
    @{tenantId=$tenants[0].id; caller=$caller; site=$observedSite; web=$web
        lists=@($lists | Sort-Object id); ready=$true}
}
function SaveReceipt {
    [IO.File]::WriteAllText($receiptFile, (ConvertTo-Json -InputObject $receipt -Depth 40), [Text.UTF8Encoding]::new($false))
}
function Pending([string]$Label, $Payload) {
    $receipt.pending = @{action=$Label; payloadSha256=(Hash $Payload)}
    SaveReceipt
}
function Completed([string]$Kind, [string]$Id, [string]$Label) {
    $receipt.created += @{kind=$Kind; id=$Id; label=$Label}
    $receipt.pending=$null
    SaveReceipt
}
function CheckFields($Actual, [System.Collections.IDictionary]$Expected) {
    foreach ($field in $Expected.Keys) {
        $value=$Actual[$field]; $expectedValue=$Expected[$field]
        if ($expectedValue -is [bool]) {
            Require ($value -is [bool] -and $value -eq $expectedValue) "READBACK_FIELD: $field"
        } elseif ($expectedValue -is [ValueType]) {
            Require ($null -ne $value -and $value -eq $expectedValue) "READBACK_FIELD: $field"
        } elseif ($expectedValue -match '^\d{4}-\d{2}-\d{2}T') {
            Require ($null -ne $value -and [DateTimeOffset]$value -eq [DateTimeOffset]$expectedValue) "READBACK_FIELD: $field"
        } else {
            Require ($null -ne $value -and [string]$value -ceq [string]$expectedValue) "READBACK_FIELD: $field"
        }
    }
}
function AddItem([string]$ListId, [hashtable]$Fields, [string]$Label) {
    Pending $Label $Fields
    $item=Graph "lists/$ListId/items" 'post' @{fields=$Fields}
    Require ([bool]$item.id) 'SHAREPOINT_ITEM_ID'
    CheckFields (Graph "lists/$ListId/items/$($item.id)?`$expand=fields").fields $Fields
    Completed 'sharepoint-item' "$ListId/$($item.id)" $Label
    $item.id
}

try {
    $dv = Get-Content -LiteralPath $DataverseReceiptPath -Raw | ConvertFrom-Json -AsHashtable
    $completionHash=$dv.completionSha256
    $dv.completionSha256=$null
    Require ($completionHash -cmatch '^[0-9a-f]{64}$' -and $completionHash -ceq (Hash $dv)) 'DV_RECEIPT_HASH'
    $dv.completionSha256=$completionHash
    Require ($dv.status -ceq 'DATAVERSE_ONLY_CREATED_AND_READ_BACK_APP_RUNTIME_NOT_ACCEPTED' -and
        $null -eq $dv.pending -and $null -eq $dv.error -and $dv.baseline.ready -and
        $dv.plan.scope -ceq 'DataverseOnly' -and $dv.created.Count -eq 10 -and
        $dv.registrations.Count -eq 2 -and $dv.plan.records.Count -eq 7 -and $dv.plan.operations.Count -eq 3) 'DV_RECEIPT_NOT_SUCCESSFUL'
    Require ($dv.planSha256 -ceq (Hash $dv.plan) -and
        $dv.baselineSha256 -ceq (Hash @{planSha256=$dv.planSha256; observed=$dv.baseline})) 'DV_RECEIPT_PLAN_HASH'
    foreach ($field in @('environmentId','organizationId','tenantId')) {
        GuidText $dv.plan.target[$field]
        Require ($dv.plan.target[$field] -ceq $dv.baseline[$field]) 'DV_RECEIPT_TARGET'
    }
    $dvOrg=[Uri]$dv.plan.target.organizationUrl
    Require ($dv.plan.target.name -and $dvOrg.Scheme -ceq 'https' -and
        $dvOrg.Host -match '\.crm\d*\.dynamics\.com$' -and $dvOrg.AbsolutePath -ceq '/' -and
        -not $dvOrg.UserInfo -and -not $dvOrg.Query -and -not $dvOrg.Fragment -and $dvOrg.IsDefaultPort) 'DV_RECEIPT_TARGET'
    $SeedKey=$dv.plan.seedKey
    Require ($SeedKey -cmatch '^[a-z][a-z0-9-]{3,31}$') 'DV_RECEIPT_SEED'
    $StartUtc=[DateTimeOffset]$dv.plan.startUtc
    $EndUtc=[DateTimeOffset]$dv.plan.endUtc
    Require ($StartUtc.Offset -eq [TimeSpan]::Zero -and $EndUtc.Offset -eq [TimeSpan]::Zero -and
        $EndUtc -gt $StartUtc -and ($EndUtc-$StartUtc).TotalDays -le 2 -and
        [DateTimeOffset]$dv.completedAtUtc -ge [DateTimeOffset]$dv.observedAtUtc) 'DV_RECEIPT_TIME'
    $ids=@{event=$dv.verifiedIdentities.eventId; session1=$dv.verifiedIdentities.session1Id; session2=$dv.verifiedIdentities.session2Id}
    Require (@($ids.Values | Sort-Object -Unique).Count -eq 3) 'DV_RECEIPT_IDENTITY_LINK'
    foreach ($label in @('event','contact1','contact2','room1','room2','session1','session2')) {
        $bytes=[Security.Cryptography.SHA256]::HashData([Text.Encoding]::UTF8.GetBytes("$($dv.plan.target.environmentId)/$SeedKey/$label"))
        $expectedId=([Guid]::new([byte[]]$bytes[0..15])).ToString('D')
        $record=@($dv.plan.records | Where-Object seedkey -CEQ "$SeedKey-$label")
        $created=@($dv.created | Where-Object label -CEQ "$SeedKey-$label")
        Require ($record.Count -eq 1 -and $created.Count -eq 1 -and $record[0].id -ceq $expectedId -and
            $created[0].id -ceq $expectedId -and $created[0].kind -ceq $record[0].table) 'DV_RECEIPT_IDENTITY_LINK'
        if ($ids.ContainsKey($label)) { Require ($ids[$label] -ceq $expectedId) 'DV_RECEIPT_IDENTITY_LINK' }
    }
    foreach ($operation in $dv.plan.operations) {
        $created=@($dv.created | Where-Object label -CEQ $operation.key)
        Require ($created.Count -eq 1 -and $created[0].kind -ceq 'ev360_operation') 'DV_RECEIPT_OPERATION_LINK'
        GuidText $created[0].id
    }
    foreach ($registration in $dv.registrations) { GuidText $registration.id; GuidText $registration.enrollmentId }
    GuidText $dv.issueId
} catch { throw "EVENT360_SP_INVALID_DV_RECEIPT: $($_.Exception.Message)" }
$site=[Uri]$SharePointSiteUrl
Require ($site.IsAbsoluteUri -and $site.Scheme -ceq 'https' -and $site.Host -match '^[a-z0-9-]+\.sharepoint\.com$' -and
    -not $site.UserInfo -and -not $site.Query -and -not $site.Fragment -and $site.IsDefaultPort -and
    $site.AbsolutePath.TrimEnd('/') -match '^(|/(sites|teams)/[a-zA-Z0-9_-]+)$') 'SHAREPOINT_URL'
Require ($SharePointSiteId -cmatch '^[a-z0-9-]+\.sharepoint\.com,[0-9a-fA-F-]{36},[0-9a-fA-F-]{36}$' -and
    $SharePointSiteId.Split(',')[0] -ceq $site.Host) 'SHAREPOINT_SITE_ID'
foreach ($part in $SharePointSiteId.Split(',')[1..2]) { GuidText $part.ToLowerInvariant() }
$graph="https://graph.microsoft.com/v1.0/sites/$SharePointSiteId"
$startDay=$StartUtc.ToString("yyyy-MM-dd'T'00:00:00'Z'", [Globalization.CultureInfo]::InvariantCulture)
$endDay=$EndUtc.ToString("yyyy-MM-dd'T'00:00:00'Z'", [Globalization.CultureInfo]::InvariantCulture)
$resources=@(
    @{key='packages'; name="$SeedKey Packages"; template='genericList'; variable='ev360_ScmContentPackages'; columns=@(Columns @{
        text='Package_x0020_Key ContentState PublicationStatus Event360SessionId SessionCode EventName AudienceLevel NextMilestone ApprovedVersion LastValidatedOperationalVersion'
        multiline='ShortDescription FullAbstract Audience LearningObjectives KeyTakeaways Outline DemoSummary'
        date='TargetReviewDate'; number='ReadinessPercentage ContentVersion0'; boolean='HasBlockingIssues'
    })},
    @{key='contexts'; name="$SeedKey Contexts"; template='genericList'; variable='ev360_ScmPackageContexts'; columns=@(Columns @{
        text='Package_x0020_Key Dataverse_x0020_Record_x0020_ID SessionId ContentId'; choice='Context_x0020_Type'
    })},
    @{key='reviews'; name="$SeedKey Reviews"; template='genericList'; variable='ev360_ScmContentReviews'; columns=@(Columns @{
        text='Package_x0020_Key ReviewType ReviewStatus Decision SubmittedContentVersion ReviewId Event360SessionId Event360ContentId'
        multiline='Findings BlockingFindings ResolutionNotes SubmittedAssetVersions'; person='Reviewer SubmittedBy'; date='DueDate CompletedOn SubmittedOn'
    })},
    @{key='ai'; name="$SeedKey Sample AI Reviews"; template='genericList'; variable='ev360_ScmAiContentReviews'; columns=@(Columns @{
        text='Package_x0020_Key ContentVersion0 AgentVersion ReviewType ReviewRunId Event360SessionId Event360ContentId'
        multiline='Summary FindingsJson BlockingCandidates Recommendations SourceReferences'; boolean='Resolved'; person='ResolvedBy'; date='ReviewDate ResolvedOn'
    })},
    @{key='files'; name="$SeedKey Files"; template='documentLibrary'; variable='ev360_ScmPackageFiles'; columns=@(Columns @{
        text='Package_x0020_Key ArtifactType ContentStage ReviewStatus VersionPurpose Event360SessionId RelatedReviewId'; person='Owner'; boolean='ApprovedForUse'
    })}
)
foreach ($column in $resources[3].columns) { if ($column.name -ceq 'ContentVersion0') { $column.displayName='Package Version' } }
$rows=@{packages=@(); contexts=@(); reviews=@(); ai=@(); files=@()}
for ($i=1; $i -le 2; $i++) {
    $rows.packages+=@{
        Title="Synthetic Demo Package $i"; Package_x0020_Key="$SeedKey-package-$i"; Event360SessionId=$ids["session$i"]
        SessionCode="DEMO-$i"; EventName="Synthetic Demo - $SeedKey"
        ContentState=$(if ($i -eq 1) {'Pending Human Review'} else {'Draft'})
        PublicationStatus='Not Ready'; ContentVersion0=1; ReadinessPercentage=$(if ($i -eq 1) {60} else {20})
        HasBlockingIssues=$false; AudienceLevel='Beginner'; Audience='Synthetic demonstration audience'
        ShortDescription='Synthetic installation-verification content'; FullAbstract='This is a canned sample, not production session content.'
        LearningObjectives='Explore the demo workflow'; KeyTakeaways='All records are synthetic'
        Outline='Introduction; demonstration; questions'; DemoSummary='Installation verification only'; NextMilestone='Human review'; TargetReviewDate=$startDay
    }
    $rows.contexts+=@{
        Title="Synthetic session link $i"; Package_x0020_Key="$SeedKey-package-$i"; Context_x0020_Type='Session'
        Dataverse_x0020_Record_x0020_ID=$ids["session$i"]; SessionId=$ids["session$i"]; ContentId="{{PACKAGE_${i}_ITEM_ID}}"
    }
    $fileFields=@{
        Title="Synthetic Demo Session $i"; Package_x0020_Key="$SeedKey-package-$i"; Event360SessionId=$ids["session$i"]
        ArtifactType='Demo notes'; ContentStage='Draft'; ReviewStatus='Not Reviewed'; VersionPurpose='Synthetic installation fixture'; ApprovedForUse=$false
    }
    if ($i -eq 1) { $fileFields.RelatedReviewId='{{REVIEW_1_ITEM_ID}}' }
    $rows.files+=@{name="synthetic-demo-session-$i.txt"; fields=$fileFields
        content="Synthetic Event360 sample for session $i ($($ids["session$i"])). Not production content."}
}
$rows.reviews+=@{
    Title='Synthetic pending human review'; Package_x0020_Key="$SeedKey-package-1"; Event360SessionId=$ids.session1
    Event360ContentId='{{PACKAGE_1_ITEM_ID}}'; ReviewId="$SeedKey-review-1"; ReviewType='Content'
    ReviewStatus='Submitted'; Decision='Pending'; SubmittedContentVersion='{{PACKAGE_1_NATIVE_VERSION}}'
    SubmittedOn=$startDay; DueDate=$endDay; Findings='Synthetic sample awaiting review. No human decision has been made.'; SubmittedAssetVersions='[]'
}
$rows.ai+=@{
    Title='Canned sample - not an AI evaluation'; Package_x0020_Key="$SeedKey-package-1"; Event360SessionId=$ids.session1
    Event360ContentId='{{PACKAGE_1_ITEM_ID}}'; ContentVersion0='{{PACKAGE_1_NATIVE_VERSION}}'; ReviewType='Synthetic sample'
    AgentVersion='canned-fixture-not-an-agent'; ReviewDate=$startDay; ReviewRunId="$SeedKey-sample-ai"
    Summary='Synthetic canned sample only. No AI evaluation was performed.'; FindingsJson='[]'; BlockingCandidates='[]'
    Recommendations='Perform a real review before publication.'; SourceReferences='[]'; Resolved=$false
}
$plan=[ordered]@{
    scope='SharePointOnly'; liveVerification='UNTESTED'; dataverseReceiptSha256=$completionHash
    target=@{dataverse=$dv.plan.target; sharePointSiteUrl=$site.AbsoluteUri.TrimEnd('/'); sharePointSiteId=$SharePointSiteId}
    seedKey=$SeedKey; startUtc=$dv.plan.startUtc; endUtc=$dv.plan.endUtc; verifiedIdentities=$dv.verifiedIdentities
    scriptSha256=(Get-FileHash -LiteralPath $PSCommandPath -Algorithm SHA256).Hash.ToLowerInvariant()
    resources=$resources; rows=$rows
    proposedBindings=@($resources | ForEach-Object {
        @{schemaName=$_.variable; value=('{{' + $_.key.ToUpperInvariant() + '_LIST_ID}}'); applied=$false}
    }) + @(@{schemaName='ev360_ScmSharePointSite'; value=$site.AbsoluteUri.TrimEnd('/'); applied=$false})
    unresolved=@('PACKAGE_1_ITEM_ID','PACKAGE_2_ITEM_ID','PACKAGE_1_NATIVE_VERSION','REVIEW_1_ITEM_ID')
    excluded=@('Dataverse calls','Person assignments','Authentication/access changes','Bindings writes','Overwrite/retry/cleanup')
}
$planHash=Hash $plan
if ($Mode -ceq 'Plan') {
    @{status='OFFLINE_PLAN'; liveVerification='UNTESTED'; cloudCalls=0; planSha256=$planHash; plan=$plan} | ConvertTo-Json -Depth 40
    return
}
if ($Mode -ceq 'ExportManual') {
    Require ([bool]$OutputDirectory) 'OUTPUT_DIRECTORY_REQUIRED'
    $out=[IO.Path]::GetFullPath($OutputDirectory)
    Require (-not (Test-Path -LiteralPath $out) -and [IO.Directory]::Exists([IO.Path]::GetDirectoryName($out))) 'NEW_OUTPUT_DIRECTORY_REQUIRED'
    $null=New-Item -ItemType Directory -Path $out -ErrorAction Stop
    $plan | ConvertTo-Json -Depth 40 | Set-Content -LiteralPath (Join-Path $out 'manifest.json') -Encoding utf8
    foreach ($resource in $resources) {
        $resource | ConvertTo-Json -Depth 20 | Set-Content -LiteralPath (Join-Path $out "$($resource.key)-schema.json") -Encoding utf8
        $exportRows=@($rows[$resource.key])
        if ($resource.key -ceq 'files') { $exportRows=@($exportRows | ForEach-Object { @{FileName=$_.name} + $_.fields }) }
        ConvertTo-Json -InputObject $exportRows -Depth 20 | Set-Content -LiteralPath (Join-Path $out "$($resource.key)-rows.json") -Encoding utf8
        $exportRows | ForEach-Object { [pscustomobject]$_ } | Export-Csv -LiteralPath (Join-Path $out "$($resource.key)-rows.csv") -NoTypeInformation -Encoding utf8
    }
    foreach ($file in $rows.files) { [IO.File]::WriteAllText((Join-Path $out $file.name), $file.content, [Text.UTF8Encoding]::new($false)) }
    @'
MANUAL ONLY. SP live automation is UNTESTED. Nothing is uploaded/imported automatically.
1. Human owner confirms manifest target/tenant and DV receipt. Coordinate one site writer.
2. Create NEW named four lists and document library using *-schema.json native internal
   names, types, display names and required flags. Title is the built-in Title column.
   Resolve the five {{*_LIST_ID}} proposed binding markers in manifest with the
   actual resulting list/library GUIDs. No bindings are applied by this export.
3. Import packages-rows first. ContentVersion0=1 is a business field, NOT a native
   SharePoint version. Record each resulting package item ID by PackageKey. Read the
   actual package item native OData__UIVersionString/version history after all edits.
4. Replace {{PACKAGE_1_ITEM_ID}} and {{PACKAGE_2_ITEM_ID}} with those actual item IDs
   in contexts/reviews/ai. Replace {{PACKAGE_1_NATIVE_VERSION}} in reviews and ai with
   the actual native version string. NEVER assume 1.0. No unresolved marker may import.
5. Import contexts, then pending human reviews and canned ai rows. Record the resulting
   human review item ID. Replace {{REVIEW_1_ITEM_ID}} in files metadata with that ID.
6. Upload the two synthetic-demo-session-*.txt files without overwrite into the new
   library. Apply files-rows metadata to their actual library item IDs (FileName is a
   local matching column, not a SharePoint field). Leave all person fields unassigned.
7. Independently read back schemas, all rows, session/package links, file metadata and
   actual native review versions. No human approval or real AI evaluation is claimed.
8. Connections and six SCM bindings (site URL plus five list GUIDs) are separately
   owner-approved work. Do not overwrite other site work. No Dataverse calls needed.
Makers choose their existing supported m365 appId/tenant interactive login and access
if using automation later. This export needs neither m365 nor Azure CLI/authentication.
The hashes detect accidental edits, not malicious forgery; retain the trusted original
successful DV receipt. Do not hand-edit its status or manufacture completion receipts.
'@ | Set-Content -LiteralPath (Join-Path $out 'INSTRUCTIONS.md') -Encoding utf8
    @{status='OFFLINE_MANUAL_EXPORT_ONLY'; liveVerification='UNTESTED'; cloudCalls=0; outputDirectory=$out; planSha256=$planHash} | ConvertTo-Json
    return
}
Require ([bool]$ReceiptPath -and [IO.Path]::GetExtension($ReceiptPath) -ieq '.json') 'RECEIPT_PATH'
$receiptFile=[IO.Path]::GetFullPath($ReceiptPath)
Require ([IO.Directory]::Exists([IO.Path]::GetDirectoryName($receiptFile)) -and -not (Test-Path -LiteralPath $receiptFile)) 'NEW_RECEIPT_REQUIRED'
if ($Mode -ceq 'Apply') { Require ($ApprovedBaselineSha256 -cmatch '^[0-9a-f]{64}$') 'BASELINE_APPROVAL_REQUIRED' }
$null=Get-Command m365 -ErrorAction Stop
$baseline=Preflight
$baselineHash=Hash @{planSha256=$planHash; observed=$baseline}
if ($Mode -ceq 'Apply') { Require ($baselineHash -ceq $ApprovedBaselineSha256) 'BASELINE_CHANGED_REVIEW_AND_RECONFIRM' }
$receipt=[ordered]@{status='READ_ONLY_PREVIEW'; liveVerification='UNTESTED'; observedAtUtc=[DateTimeOffset]::UtcNow.ToString('o')
    baselineSha256=$baselineHash; planSha256=$planHash; plan=$plan; baseline=$baseline; pending=$null; created=@(); bindings=@(); error=$null}
$stream=[IO.File]::Open($receiptFile,[IO.FileMode]::CreateNew,[IO.FileAccess]::Write,[IO.FileShare]::None)
$stream.Dispose()
SaveReceipt
if ($Mode -ceq 'Preview') {
    @{status=$receipt.status; liveVerification='UNTESTED'; ready=$true; baselineSha256=$baselineHash; receiptPath=$receiptFile} | ConvertTo-Json
    return
}
try {
    $receipt.status='APPLY_IN_PROGRESS'
    SaveReceipt
    # Keep the approved offline plan immutable while resolving destination item IDs.
    $rows=Json $rows | ConvertFrom-Json -AsHashtable
    $listIds=@{}
    foreach ($resource in $resources) {
        $body=@{displayName=$resource.name; description='Synthetic Event360 installation-verification fixture'
            list=@{template=$resource.template}; columns=$resource.columns}
        Pending $resource.name $body
        $list=Graph 'lists' 'post' $body
        Require ([bool]$list.id) 'SHAREPOINT_LIST_ID'
        $listIds[$resource.key]=$list.id
        Completed 'sharepoint-list' $list.id $resource.name
        $columns=@(Collection "$graph/lists/$($list.id)/columns")
        foreach ($column in $resource.columns) {
            $actual=@($columns | Where-Object name -CEQ $column.name)
            Require ($actual.Count -eq 1) "SHAREPOINT_INTERNAL_COLUMN: $($column.name)"
            $kind=@('text','number','boolean','dateTime','personOrGroup','choice') | Where-Object { $column.Contains($_) }
            Require ($actual[0].ContainsKey($kind)) "SHAREPOINT_COLUMN_TYPE: $($column.name)"
            CheckFields $actual[0] @{displayName=$column.displayName; required=$column.required}
            foreach ($facet in $column[$kind].Keys) {
                if ($column[$kind][$facet] -is [array]) {
                    Require ((Json $actual[0][$kind][$facet]) -ceq (Json $column[$kind][$facet])) "SHAREPOINT_COLUMN_FACET: $($column.name).$facet"
                } else {
                    CheckFields $actual[0][$kind] @{$facet=$column[$kind][$facet]}
                }
            }
        }
        $receipt.bindings+=@{schemaName=$resource.variable; value=$list.id; resourceName=$resource.name; webUrl=$list.webUrl; applied=$false}
        SaveReceipt
    }
    $receipt.bindings+=@{schemaName='ev360_ScmSharePointSite'; value=$site.AbsoluteUri.TrimEnd('/'); applied=$false}
    $packageIds=@{}; $versions=@{}
    for ($i=1; $i -le 2; $i++) {
        $itemId=AddItem $listIds.packages $rows.packages[$i-1] "$SeedKey-package-$i"
        $packageIds[$i]=[string]$itemId
        $version=Read-SharePoint "web/lists(guid'$($listIds.packages)')/items($itemId)?`$select=OData__UIVersionString"
        Require ($version.OData__UIVersionString -match '^\d+\.\d+$') 'SHAREPOINT_NATIVE_VERSION_UNAVAILABLE'
        $versions[$i]=$version.OData__UIVersionString
        $rows.contexts[$i-1].ContentId=[string]$itemId
        AddItem $listIds.contexts $rows.contexts[$i-1] "$SeedKey-context-$i" | Out-Null
    }
    foreach ($key in @('reviews','ai')) {
        $rows[$key][0].Event360ContentId=$packageIds[1]
    }
    $rows.reviews[0].SubmittedContentVersion=$versions[1]
    $rows.ai[0].ContentVersion0=$versions[1]
    $reviewId=AddItem $listIds.reviews $rows.reviews[0] "$SeedKey-review-1"
    AddItem $listIds.ai $rows.ai[0] "$SeedKey-sample-ai" | Out-Null
    $folder=(Read-SharePoint "web/lists(guid'$($listIds.files)')/RootFolder?`$select=ServerRelativeUrl").ServerRelativeUrl
    Require ($folder -and $folder.StartsWith("$($site.AbsolutePath.TrimEnd('/'))/") -and $folder -notmatch "['?#]") 'SHAREPOINT_LIBRARY_FOLDER'
    for ($i=1; $i -le 2; $i++) {
        $file=$rows.files[$i-1]
        $localFile=Join-Path ([IO.Path]::GetDirectoryName($receiptFile)) ([Guid]::NewGuid().ToString('N') + '.txt')
        try {
            [IO.File]::WriteAllText($localFile,$file.content,[Text.UTF8Encoding]::new($false))
            Pending "$SeedKey-file-$i" @{name=$file.name; folder=$folder; contentSha256=(Get-FileHash $localFile -Algorithm SHA256).Hash.ToLowerInvariant()}
            Native @('spo','file','add','--webUrl',$site.AbsoluteUri.TrimEnd('/'),'--folder',$folder,
                '--path',$localFile,'--fileName',$file.name,'--overwrite','false','--output','json') | Out-Null
            $fileItem=Read-SharePoint "web/GetFileByServerRelativeUrl('$folder/$($file.name)')/ListItemAllFields?`$select=Id"
            Require ([bool]$fileItem.Id) 'SHAREPOINT_FILE_ITEM'
            if ($i -eq 1) { $file.fields.RelatedReviewId=[string]$reviewId }
            Pending "$SeedKey-file-$i-metadata" $file.fields
            Graph "lists/$($listIds.files)/items/$($fileItem.Id)/fields" 'patch' $file.fields | Out-Null
            CheckFields (Graph "lists/$($listIds.files)/items/$($fileItem.Id)?`$expand=fields").fields $file.fields
            Completed 'sharepoint-file' "$($listIds.files)/$($fileItem.Id)" $file.name
        } finally { if ([IO.File]::Exists($localFile)) { [IO.File]::Delete($localFile) } }
    }
    $receipt.status='SHAREPOINT_CREATED_AND_READ_BACK_APP_RUNTIME_NOT_ACCEPTED'
    $receipt.completedAtUtc=[DateTimeOffset]::UtcNow.ToString('o')
    SaveReceipt
    @{status=$receipt.status; liveVerification='UNTESTED'; eventId=$ids.event; receiptPath=$receiptFile; bindingsApplied=$false} | ConvertTo-Json
} catch {
    $failure=$_
    $receipt.status='FAILED_PARTIAL_POSSIBLE_NO_AUTOMATIC_RETRY'
    $receipt.error=$failure.Exception.Message
    try { SaveReceipt } catch { Write-Warning "Failure receipt could not be saved: $($_.Exception.Message)" }
    throw $failure
}
