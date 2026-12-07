#Requires -Version 7.1
<#
.SYNOPSIS
Creates one small synthetic Dataverse-only dataset. Plan is offline; Preview is read-only.
.DESCRIPTION
Self-contained companion to the native solution ZIP. Requires an existing Azure CLI
session. Never signs in, changes access, enables plug-ins, publishes, sets environment
variables, reads tokens, overwrites existing fixtures, or seeds portal identities.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$TargetName,
    [Parameter(Mandatory)][Guid]$EnvironmentId,
    [Parameter(Mandatory)][Guid]$OrganizationId,
    [Parameter(Mandatory)][Guid]$TenantId,
    [Parameter(Mandatory)][string]$OrganizationUrl,
    [Parameter(Mandatory)][ValidatePattern('^[a-z][a-z0-9-]{3,31}$', Options = 'None')][string]$SeedKey,
    [Parameter(Mandatory)][DateTimeOffset]$StartUtc,
    [Parameter(Mandatory)][DateTimeOffset]$EndUtc,
    [ValidateSet('Plan', 'Preview', 'Apply', IgnoreCase = $false)][string]$Mode = 'Plan',
    [string]$ReceiptPath,
    [string]$ApprovedBaselineSha256,
    [string]$AzureCliPath
)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

function Require([bool]$Condition, [string]$Message) {
    if (-not $Condition) { throw "EVENT360_SEED_$Message" }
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
function FixtureId([string]$Label) {
    $bytes = [Security.Cryptography.SHA256]::HashData(
        [Text.Encoding]::UTF8.GetBytes("$EnvironmentId/$SeedKey/$Label"))
    ([Guid]::new([byte[]]$bytes[0..15])).ToString('D')
}
function Native([string[]]$Arguments, [switch]$AllowEmpty) {
    $executable = $script:azExecutable
    $prefix = @()
    if ([IO.Path]::GetExtension($executable) -ieq '.cmd') {
        $python = [IO.Path]::GetFullPath((Join-Path (Split-Path $executable) '..\python.exe'))
        if (Test-Path -LiteralPath $python -PathType Leaf) {
            # Use the installed launcher's own entry point without cmd.exe interpreting OData URLs.
            $executable = $python
            $prefix = @('-IBm', 'azure.cli')
        }
    }
    $output = & $executable @prefix @Arguments 2>&1 | Out-String
    Require ($LASTEXITCODE -eq 0) "CLI_FAILED: $output"
    if ([string]::IsNullOrWhiteSpace($output)) {
        Require $AllowEmpty.IsPresent 'CLI_EMPTY_RESPONSE'
        return
    }
    $value = ConvertFrom-Json -InputObject $output -AsHashtable
    if ($null -eq $value) { Require $AllowEmpty.IsPresent 'CLI_EMPTY_RESPONSE' }
    $value
}
function Request([string]$Url, [string]$Resource, [string]$Method = 'get', $Body, [switch]$AllowEmpty) {
    $uri = [Uri]$Url
    $allowed = $uri.Host -ceq $org.Host -and $uri.IsDefaultPort -and -not $uri.UserInfo -and
        -not $uri.Fragment -and $uri.AbsolutePath.StartsWith('/api/data/v9.2/')
    Require ($uri.Scheme -ceq 'https' -and $allowed) 'REQUEST_OUTSIDE_SELECTED_TARGET'
    $arguments = @('rest', '--url', $Url, '--resource', $Resource, '--method', $Method,
        '--output', 'json', '--only-show-errors', '--headers', 'Content-Type=application/json')
    # @file preserves JSON quotes across native CLI launchers.
    $bodyFile = $null
    try {
        if ($null -ne $Body) {
            $bodyFile = Join-Path ([IO.Path]::GetDirectoryName($receiptFile)) ([Guid]::NewGuid().ToString('N') + '.json')
            $stream = [IO.File]::Open($bodyFile, [IO.FileMode]::CreateNew)
            $stream.Dispose()
            [IO.File]::WriteAllText($bodyFile, (Json $Body), [Text.UTF8Encoding]::new($false))
            $arguments += @('--body', "@$bodyFile")
        }
        Native $arguments -AllowEmpty:$AllowEmpty
    } finally {
        if ($bodyFile -and [IO.File]::Exists($bodyFile)) { [IO.File]::Delete($bodyFile) }
    }
}
function DV([string]$Path, [string]$Method = 'get', $Body, [switch]$AllowEmpty) {
    Request "$api/$Path" $org.AbsoluteUri.TrimEnd('/') $Method $Body -AllowEmpty:$AllowEmpty
}
function Collection([string]$Url, [string]$Resource) {
    $rows = [Collections.Generic.List[object]]::new()
    $pages = 0
    do {
        Require (++$pages -le 100) 'PAGING_LIMIT'
        $response = Request $Url $Resource
        Require ($response.ContainsKey('value')) 'COLLECTION_RESPONSE'
        foreach ($row in $response.value) { $rows.Add($row) }
        $Url = $response['@odata.nextLink']
    } while ($Url)
    return $rows.ToArray()
}
function Preflight {
    $account = Native @('account', 'show', '--output', 'json', '--only-show-errors')
    Require ($account.tenantId -eq $TenantId.ToString('D') -and $account.user.name) 'AZURE_TENANT_MISMATCH'
    $who = DV 'WhoAmI'
    $detail = (DV "RetrieveCurrentOrganization(AccessType=Microsoft.Dynamics.CRM.EndpointAccessType'Default')").Detail
    Require ($detail.EnvironmentId -eq $EnvironmentId.ToString('D') -and
        $detail.OrganizationId -eq $OrganizationId.ToString('D') -and
        $detail.TenantId -eq $TenantId.ToString('D') -and
        $who.OrganizationId -eq $OrganizationId.ToString('D')) 'TARGET_IDENTITY_MISMATCH'
    $cab = @(Collection "$api/solutions?`$select=solutionid,version&`$filter=uniquename eq 'Event360CABDemo'" $org.AbsoluteUri.TrimEnd('/'))
    Require ($cab.Count -eq 1) 'CAB_SOLUTION_NOT_INSTALLED'
    $customApi = @(Collection "$api/customapis?`$select=customapiid,uniquename,bindingtype,isfunction,_plugintypeid_value&`$filter=uniquename eq 'ev360_SubmitOperation'" $org.AbsoluteUri.TrimEnd('/'))
    Require ($customApi.Count -eq 1 -and $customApi[0].bindingtype -eq 0 -and
        -not $customApi[0].isfunction -and $customApi[0]._plugintypeid_value) 'TRANSACTION_API_NOT_READY'
    $inputs = @(Collection "$api/customapirequestparameters?`$select=uniquename,type,isoptional&`$filter=_customapiid_value eq $($customApi[0].customapiid)" $org.AbsoluteUri.TrimEnd('/'))
    Require ($inputs.Count -eq 1 -and $inputs[0].uniquename -ceq 'RequestJson' -and
        $inputs[0].type -eq 10 -and -not $inputs[0].isoptional) 'TRANSACTION_API_INPUT'
    $outputs = @(Collection "$api/customapiresponseproperties?`$select=uniquename,type&`$filter=_customapiid_value eq $($customApi[0].customapiid)" $org.AbsoluteUri.TrimEnd('/'))
    foreach ($name in @('OperationId', 'Result', 'Detail', 'Replayed')) {
        $output = @($outputs | Where-Object uniquename -CEQ $name)
        $type = if ($name -ceq 'Replayed') { 0 } else { 10 }
        Require ($output.Count -eq 1 -and $output[0].type -eq $type) "TRANSACTION_API_OUTPUT: $name"
    }
    $steps = @(Collection "$api/sdkmessageprocessingsteps?`$select=sdkmessageprocessingstepid,name,statecode,stage,mode&`$filter=startswith(name,'Event360Core:')" $org.AbsoluteUri.TrimEnd('/'))
    $blockers = [Collections.Generic.List[string]]::new()
    $processor = @($steps | Where-Object name -CEQ 'Event360Core:ev360_operation:Create:40')
    if ($processor.Count -ne 1 -or $processor[0].statecode -ne 0 -or $processor[0].mode -ne 0 -or $processor[0].stage -ne 40) {
        $blockers.Add('The single synchronous ev360_operation Create:40 processor must be enabled separately.')
    }
    foreach ($table in @('ev360_event', 'ev360_session', 'ev360_contact')) {
        $guard = @($steps | Where-Object name -CEQ "Event360Core:${table}:Create:20")
        if ($guard.Count -gt 1 -or ($guard.Count -eq 1 -and $guard[0].statecode -ne 1)) {
            $blockers.Add("The imported $table Create:20 foundation contract is incompatible with this rich fixture. Do not weaken/disable a guard to run this loader.")
        }
    }
    $metadata = [ordered]@{}
    foreach ($table in $required.Keys) {
        $entity = DV "EntityDefinitions(LogicalName='$table')?`$select=EntitySetName,PrimaryIdAttribute&`$expand=Attributes(`$select=LogicalName),ManyToOneRelationships(`$select=ReferencingAttribute,ReferencingEntityNavigationPropertyName,ReferencedEntity)"
        foreach ($attribute in $required[$table].Split(' ')) {
            Require (@($entity.Attributes | Where-Object LogicalName -CEQ $attribute).Count -eq 1) "MISSING_ATTRIBUTE: $table.$attribute"
        }
        $metadata[$table] = [ordered]@{
            set=$entity.EntitySetName; id=$entity.PrimaryIdAttribute
            lookups=@($entity.ManyToOneRelationships | Sort-Object ReferencingAttribute,ReferencedEntity)
        }
    }
    foreach ($binding in @(
        @('ev360_room', 'ev360_event', 'ev360_event'),
        @('ev360_session', 'ev360_event', 'ev360_event'),
        @('ev360_session', 'ev360_roomlookup', 'ev360_room')
    )) {
        $relation = @($metadata[$binding[0]].lookups | Where-Object ReferencingAttribute -CEQ $binding[1])
        Require ($relation.Count -eq 1 -and $relation[0].ReferencedEntity -ceq $binding[2]) 'LOOKUP_CONTRACT'
    }
    $utc = @(Collection "$api/timezonedefinitions?`$select=timezonecode&`$filter=standardname eq 'UTC'" $org.AbsoluteUri.TrimEnd('/'))
    Require ($utc.Count -eq 1) 'UTC_TIMEZONE_NOT_FOUND'
    foreach ($record in $records) {
        $entity = $metadata[$record.table]
        $collision = @(Collection "$api/$($entity.set)?`$select=$($entity.id)&`$filter=ev360_seedkey eq '$($record.seedkey)' or $($entity.id) eq $($record.id)" $org.AbsoluteUri.TrimEnd('/'))
        Require ($collision.Count -eq 0) "EXISTING_FIXTURE: $($record.seedkey). No overwrite or automatic resume."
    }
    $operations = @(Collection "$api/$($metadata.ev360_operation.set)?`$select=ev360_operationid&`$filter=startswith(ev360_operationkey,'$SeedKey-')" $org.AbsoluteUri.TrimEnd('/'))
    Require ($operations.Count -eq 0) 'EXISTING_OPERATION_KEYS'
    [ordered]@{
        caller=$who.UserId
        azureAccount=@{tenantId=$account.tenantId; userName=$account.user.name; userType=$account.user.type}
        environmentId=$detail.EnvironmentId; organizationId=$detail.OrganizationId; tenantId=$detail.TenantId
        cab=$cab[0]; customApi=$customApi[0]
        inputs=$inputs; outputs=@($outputs | Sort-Object uniquename)
        steps=@($steps | Sort-Object name,sdkmessageprocessingstepid)
        metadata=$metadata; utcCode=$utc[0].timezonecode
        ready=($blockers.Count -eq 0); blockers=$blockers.ToArray()
    }
}
function SaveReceipt {
    [IO.File]::WriteAllText($receiptFile, (ConvertTo-Json -InputObject $receipt -Depth 40), [Text.UTF8Encoding]::new($false))
}
function Pending([string]$Label, $Payload) {
    $receipt.pending = @{action=$Label; payloadSha256=(Hash $Payload)}
    SaveReceipt
}
function Completed([string]$Kind, [string]$Id, [string]$Label) {
    $receipt.created += [ordered]@{kind=$Kind; id=$Id; label=$Label}
    $receipt.pending = $null
    SaveReceipt
}
function Bind([System.Collections.IDictionary]$Payload, [string]$Table, [string]$Attribute, [string]$TargetTable, [string]$Id) {
    $relation = @($baseline.metadata[$Table].lookups | Where-Object ReferencingAttribute -CEQ $Attribute)
    Require ($relation.Count -eq 1 -and $relation[0].ReferencedEntity -ceq $TargetTable) 'LOOKUP_CONTRACT'
    $Payload["$($relation[0].ReferencingEntityNavigationPropertyName)@odata.bind"] = "/$($baseline.metadata[$TargetTable].set)($Id)"
}
function CheckFields($Actual, [System.Collections.IDictionary]$Expected) {
    foreach ($field in $Expected.Keys) {
        $actualValue = $Actual[$field]
        $expectedValue = $Expected[$field]
        if ($expectedValue -is [bool]) {
            Require ($actualValue -is [bool] -and $actualValue -eq $expectedValue) "READBACK_FIELD: $field"
        } elseif ($expectedValue -is [ValueType]) {
            Require ($null -ne $actualValue -and $actualValue -eq $expectedValue) "READBACK_FIELD: $field"
        } elseif ($expectedValue -match '^\d{4}-\d{2}-\d{2}T') {
            Require ($null -ne $actualValue -and [DateTimeOffset]$actualValue -eq [DateTimeOffset]$expectedValue) "READBACK_FIELD: $field"
        } else {
            Require ($null -ne $actualValue -and [string]$actualValue -ceq [string]$expectedValue) "READBACK_FIELD: $field"
        }
    }
}
function ReadRecord([string]$Table, [string]$Id, [string[]]$Fields) {
    DV "$($baseline.metadata[$Table].set)($Id)?`$select=$($Fields -join ',')"
}
function AddRecord($Record) {
    $payload = [ordered]@{}
    foreach ($key in $Record.fields.Keys) { $payload[$key] = $Record.fields[$key] }
    $payload[$baseline.metadata[$Record.table].id] = $Record.id
    $payload.ev360_seedkey = $Record.seedkey
    if ($Record.table -ceq 'ev360_event') { $payload.ev360_timezonecode = $baseline.utcCode }
    $expected = [ordered]@{}
    foreach ($key in $payload.Keys) { $expected[$key] = $payload[$key] }
    if ($Record.table -in @('ev360_room', 'ev360_session')) {
        Bind $payload $Record.table 'ev360_event' 'ev360_event' $ids.event
        $expected._ev360_event_value = $ids.event
    }
    if ($Record.table -ceq 'ev360_session') {
        Bind $payload 'ev360_session' 'ev360_roomlookup' 'ev360_room' $Record.room
        $expected._ev360_roomlookup_value = $Record.room
    }
    Pending $Record.seedkey $payload
    DV $baseline.metadata[$Record.table].set 'post' $payload -AllowEmpty | Out-Null
    CheckFields (ReadRecord $Record.table $Record.id @($expected.Keys)) $expected
    Completed $Record.table $Record.id $Record.seedkey
}
function Submit($Operation) {
    $request = [ordered]@{
        version=1; ev360_name=$Operation.key; ev360_operationkey=$Operation.key
        ev360_kind=$Operation.kind; ev360_event=$ids.event; ev360_session=$ids.session1
        ev360_occurredon=$start
    }
    if ($Operation.kind -eq 622430000) {
        $request.ev360_contact = $Operation.contact
        $request.ev360_consent = $true
        $request.ev360_expectedversion = -1
    } else {
        $request.ev360_description = 'Synthetic demo incident: the display in Demo Room One is unavailable. No real incident or decision approval.'
        $request.ev360_severity = 622430002
    }
    Pending $Operation.key $request
    $reply = DV 'ev360_SubmitOperation' 'post' @{RequestJson=(Json $request)}
    Require ($reply.Result -ceq $Operation.expected -and $reply.OperationId -and -not $reply.Replayed) "OPERATION_RESULT: $($Operation.key)"
    $operationId = ([Guid]$reply.OperationId).ToString('D')
    $fields = @('ev360_operationkey', 'ev360_result', '_ev360_event_value', '_ev360_requestedby_value')
    $fields += if ($Operation.kind -eq 622430000) { @('_ev360_registration_value', '_ev360_enrollment_value') } else { @('_ev360_issue_value') }
    $row = ReadRecord 'ev360_operation' $operationId $fields
    CheckFields $row @{
        ev360_operationkey=$Operation.key; ev360_result=$Operation.expected
        _ev360_event_value=$ids.event; _ev360_requestedby_value=$baseline.caller
    }
    if ($Operation.kind -eq 622430000) {
        Require ($row._ev360_registration_value -and $row._ev360_enrollment_value) 'REGISTRATION_RECEIPT_LINKS'
        $registration = ReadRecord 'ev360_registration' $row._ev360_registration_value @('_ev360_event_value', '_ev360_contact_value', 'ev360_status')
        CheckFields $registration @{_ev360_event_value=$ids.event; _ev360_contact_value=$Operation.contact; ev360_status=622430000}
        $enrollment = ReadRecord 'ev360_enrollment' $row._ev360_enrollment_value @('_ev360_registration_value', '_ev360_session_value', '_ev360_event_value', 'ev360_status')
        CheckFields $enrollment @{_ev360_registration_value=$row._ev360_registration_value; _ev360_session_value=$ids.session1; _ev360_event_value=$ids.event; ev360_status=622430000}
        $receipt.registrations += @{id=$row._ev360_registration_value; enrollmentId=$row._ev360_enrollment_value}
    } else {
        Require ([bool]$row._ev360_issue_value) 'ISSUE_RECEIPT_LINK'
        $issue = ReadRecord 'ev360_issue' $row._ev360_issue_value @('_ev360_event_value', '_ev360_session_value', '_ev360_reporter_value', '_ev360_operation_value', 'ev360_description')
        CheckFields $issue @{
            _ev360_event_value=$ids.event; _ev360_session_value=$ids.session1
            _ev360_reporter_value=$baseline.caller; _ev360_operation_value=$operationId; ev360_description=$request.ev360_description
        }
        $receipt.issueId = $row._ev360_issue_value
    }
    Completed 'ev360_operation' $operationId $Operation.key
}
$org = [Uri]$OrganizationUrl
Require ($EnvironmentId -ne [Guid]::Empty -and $OrganizationId -ne [Guid]::Empty -and $TenantId -ne [Guid]::Empty -and $TargetName.Trim()) 'TARGET_REQUIRED'
Require ($org.IsAbsoluteUri -and $org.Scheme -ceq 'https' -and $org.Host -match '\.crm\d*\.dynamics\.com$' -and
    $org.AbsolutePath -eq '/' -and -not $org.UserInfo -and -not $org.Query -and -not $org.Fragment -and $org.IsDefaultPort) 'ORGANIZATION_URL'
Require ($StartUtc.Offset -eq [TimeSpan]::Zero -and $EndUtc.Offset -eq [TimeSpan]::Zero -and
    $StartUtc.Year -ge 1753 -and $EndUtc -gt $StartUtc -and
    $EndUtc -gt [DateTimeOffset]::UtcNow.AddMinutes(30) -and ($EndUtc - $StartUtc).TotalDays -le 2) 'TIME_WINDOW'
$start = $StartUtc.ToString("yyyy-MM-ddTHH:mm:ssZ", [Globalization.CultureInfo]::InvariantCulture)
$end = $EndUtc.ToString("yyyy-MM-ddTHH:mm:ssZ", [Globalization.CultureInfo]::InvariantCulture)
$api = "$($org.AbsoluteUri.TrimEnd('/'))/api/data/v9.2"
$ids = [ordered]@{}
foreach ($label in @('event', 'contact1', 'contact2', 'room1', 'room2', 'session1', 'session2')) { $ids[$label] = FixtureId $label }
$records = @(
    @{table='ev360_event'; id=$ids.event; seedkey="$SeedKey-event"; fields=@{
        ev360_name="Synthetic Demo - $SeedKey"; ev360_capacity=20; ev360_allocated=0; ev360_revision=0
        ev360_lifecycle=622430001; ev360_start=$start; ev360_end=$end
    }},
    @{table='ev360_contact'; id=$ids.contact1; seedkey="$SeedKey-contact1"; fields=@{ev360_name='Demo Attendee One'}},
    @{table='ev360_contact'; id=$ids.contact2; seedkey="$SeedKey-contact2"; fields=@{ev360_name='Demo Attendee Two'}}
)
for ($i = 1; $i -le 2; $i++) {
    $records += @{table='ev360_room'; id=$ids["room$i"]; seedkey="$SeedKey-room$i"; fields=@{
        ev360_name="Demo Room $i"; ev360_capacity=12; ev360_revision=0; ev360_availability=315410000
        ev360_audioready=$true; ev360_displayready=($i -eq 2); ev360_seatingready=$true
        ev360_equipmentissue=$(if ($i -eq 1) {'Synthetic fixture: display unavailable'} else {'No equipment issue reported'})
        ev360_requirements='Display and seating'; ev360_distanceminutes=($i * 2)
    }}
}
for ($i = 1; $i -le 2; $i++) {
    $records += @{table='ev360_session'; id=$ids["session$i"]; seedkey="$SeedKey-session$i"; room=$ids["room$i"]; fields=@{
        ev360_name="Synthetic Demo Session $i"; ev360_capacity=10; ev360_allocated=0; ev360_revision=0; ev360_nextsequence=0
        ev360_format=622430001; ev360_sessionstart=$start; ev360_sessionend=$end
        ev360_abstract='Synthetic session for installation verification. No production content.'
        ev360_requirements='Display and seating'; ev360_roomname="Demo Room $i"
    }}
}
$required = [ordered]@{
    ev360_event='ev360_seedkey ev360_name ev360_capacity ev360_allocated ev360_revision ev360_lifecycle ev360_start ev360_end ev360_timezonecode'
    ev360_contact='ev360_seedkey ev360_name'
    ev360_room='ev360_seedkey ev360_name ev360_event ev360_capacity ev360_revision ev360_availability ev360_audioready ev360_displayready ev360_seatingready ev360_equipmentissue ev360_requirements ev360_distanceminutes'
    ev360_session='ev360_seedkey ev360_name ev360_event ev360_roomlookup ev360_capacity ev360_allocated ev360_revision ev360_nextsequence ev360_format ev360_sessionstart ev360_sessionend ev360_abstract ev360_requirements ev360_roomname'
    ev360_operation='ev360_operationkey ev360_result ev360_event ev360_requestedby ev360_registration ev360_enrollment ev360_issue'
    ev360_registration='ev360_event ev360_contact ev360_status'
    ev360_enrollment='ev360_event ev360_session ev360_registration ev360_status'
    ev360_issue='ev360_event ev360_session ev360_reporter ev360_operation ev360_description'
}
$operations = @(
    @{key="$SeedKey-register-1"; kind=622430000; contact=$ids.contact1; expected='Confirmed'},
    @{key="$SeedKey-register-2"; kind=622430000; contact=$ids.contact2; expected='Confirmed'},
    @{key="$SeedKey-incident"; kind=622430002; expected='IssueRecorded'}
)
$plan = [ordered]@{
    target=@{name=$TargetName; environmentId=$EnvironmentId.ToString('D'); organizationId=$OrganizationId.ToString('D')
        tenantId=$TenantId.ToString('D'); organizationUrl=$org.AbsoluteUri.TrimEnd('/')}
    seedKey=$SeedKey; startUtc=$start; endUtc=$end
    scriptSha256=(Get-FileHash -LiteralPath $PSCommandPath -Algorithm SHA256).Hash.ToLowerInvariant()
    scope='DataverseOnly'; records=$records; operations=$operations
    excluded=@('Portal contacts/logins', 'User/role assignments', 'Task/Decision creation', 'Pass/token export',
        'Plug-in activation', 'App publication', 'Website activation', 'Connections/environment-variable writes', 'Existing resource overwrite')
}
$planHash = Hash $plan
if ($Mode -ceq 'Plan') {
    [ordered]@{status='OFFLINE_PLAN'; cloudCalls=0; planSha256=$planHash; plan=$plan} | ConvertTo-Json -Depth 40
    return
}
Require ([bool]$ReceiptPath -and [IO.Path]::GetExtension($ReceiptPath) -ieq '.json') 'RECEIPT_PATH'
$receiptFile = [IO.Path]::GetFullPath($ReceiptPath)
Require ([IO.Directory]::Exists([IO.Path]::GetDirectoryName($receiptFile)) -and -not [IO.File]::Exists($receiptFile)) 'NEW_RECEIPT_REQUIRED'
if ($Mode -ceq 'Apply') { Require ($ApprovedBaselineSha256 -cmatch '^[0-9a-f]{64}$') 'BASELINE_APPROVAL_REQUIRED' }
if ($AzureCliPath) {
    $script:azExecutable = (Get-Command $AzureCliPath -ErrorAction Stop).Source
} else {
    $command = Get-Command az -ErrorAction SilentlyContinue
    if ($command) { $script:azExecutable = $command.Source }
    elseif (Test-Path -LiteralPath 'C:\Program Files\Microsoft SDKs\Azure\CLI2\wbin\az.cmd' -PathType Leaf) {
        $script:azExecutable = 'C:\Program Files\Microsoft SDKs\Azure\CLI2\wbin\az.cmd'
    } else { throw 'EVENT360_SEED_AZURE_CLI_NOT_FOUND: select -AzureCliPath for an existing installation.' }
}
$baseline = Preflight
$baselineHash = Hash @{planSha256=$planHash; observed=$baseline}
$receipt = [ordered]@{
    status='READ_ONLY_PREVIEW'; observedAtUtc=[DateTimeOffset]::UtcNow.ToString('o')
    baselineSha256=$baselineHash; planSha256=$planHash; plan=$plan; baseline=$baseline
    pending=$null; created=@(); registrations=@(); issueId=$null; error=$null
    verifiedIdentities=$null; completionSha256=$null
}
if ($Mode -ceq 'Apply') {
    Require $baseline.ready "PREREQUISITES: $($baseline.blockers -join ' ')"
    Require ($ApprovedBaselineSha256 -ceq $baselineHash) 'BASELINE_CHANGED_REVIEW_AND_RECONFIRM'
    $receipt.status = 'APPLY_IN_PROGRESS'
}
$stream = [IO.File]::Open($receiptFile, [IO.FileMode]::CreateNew, [IO.FileAccess]::Write, [IO.FileShare]::None)
$stream.Dispose()
SaveReceipt
if ($Mode -ceq 'Preview') {
    [ordered]@{status=$receipt.status; ready=$baseline.ready; blockers=$baseline.blockers; baselineSha256=$baselineHash; receiptPath=$receiptFile} | ConvertTo-Json -Depth 10
    return
}
try {
    foreach ($record in $records) { AddRecord $record }
    foreach ($operation in $operations) { Submit $operation }
    CheckFields (ReadRecord 'ev360_event' $ids.event @('ev360_allocated')) @{ev360_allocated=2}
    CheckFields (ReadRecord 'ev360_session' $ids.session1 @('ev360_allocated', 'ev360_nextsequence')) @{ev360_allocated=2; ev360_nextsequence=2}
    $receipt.verifiedIdentities = [ordered]@{eventId=$ids.event; session1Id=$ids.session1; session2Id=$ids.session2}
    $receipt.status = 'DATAVERSE_ONLY_CREATED_AND_READ_BACK_APP_RUNTIME_NOT_ACCEPTED'
    $receipt.completedAtUtc = [DateTimeOffset]::UtcNow.ToString('o')
    $receipt.completionSha256 = Hash $receipt
    SaveReceipt
    [ordered]@{status=$receipt.status; eventId=$ids.event; verifiedIdentities=$receipt.verifiedIdentities; receiptPath=$receiptFile
        bindingsApplied=$false; portalIdentitiesCreated=0; passesExported=0} | ConvertTo-Json
} catch {
    $failure = $_
    $receipt.status = 'FAILED_PARTIAL_POSSIBLE_NO_AUTOMATIC_RETRY'
    $receipt.error = $failure.Exception.Message
    try { SaveReceipt } catch { Write-Warning "Failure receipt could not be saved: $($_.Exception.Message)" }
    throw $failure
}
