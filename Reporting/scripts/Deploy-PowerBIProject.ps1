#requires -Version 7.0
<#
.SYNOPSIS
    Deploys the PBIP semantic models and reports under Standard Reports to a
    Power BI / Fabric workspace using the Fabric REST item-definition APIs.

.DESCRIPTION
    Non-interactive and idempotent, so humans, AI agents and pipelines can all run it.
    Authentication uses the Azure CLI session ('az login', or
    'az login --service-principal' in a pipeline); no passwords are handled here.

    For each *.SemanticModel folder:  create-or-update the semantic model.
    For each *.Report folder:         create-or-update the report (except the empty shell report
                                      that sits beside each model), rebinding it
                                      (by name) to the semantic model deployed in
                                      the target workspace.

    The repo is never modified: parameter overrides and report rebinding are applied
    to the in-memory copy that is uploaded.

    Item display names come from the .SemanticModel / .Report folder names ("Altus Portfolio Model"), which is
    also what the thin reports reference as their Initial Catalog.

.PARAMETER WorkspaceId
    Target workspace GUID (use the Fabric workspace id; for "My workspace" see 'az' probe in docs).

.PARAMETER Parameters
    Power Query parameter overrides applied to every semantic model that declares them,
    e.g. @{ Environment = 'contoso.crm6.dynamics.com'; Server = 'contoso.crm6.dynamics.com' }.

.PARAMETER Item
    Only deploy items whose name matches one of these wildcards (e.g. 'Altus Resource*').
    A report is deployed together with any model it needs only if that model is also selected
    or already exists in the workspace.

.PARAMETER SourceRoot
    Folder searched for *.SemanticModel / *.Report. Default: ..\Standard Reports.

.PARAMETER FabricApiBase
    Fabric REST API base URL. Default is the commercial cloud. Microsoft Learn lists
    https://highapi.fabric.microsoft.us for GCC High. The Fabric REST API is not available in GCC
    or (as far as Learn documents) DoD, so this script cannot deploy there.

.PARAMETER TokenResource
    Audience of the Azure CLI access token. Default is the commercial Fabric audience. Not verified
    for any government cloud: check with 'az cloud show' and the Fabric documentation for yours.

.PARAMETER PowerBIHost
    Host used in the workspace connection written into each report's binding
    (powerbi://<host>/v1.0/myorg/<workspace>). Default api.powerbi.com. Government clouds use
    api.powerbigov.us (GCC), api.high.powerbigov.us (GCC High) and api.mil.powerbigov.us (DoD)
    for the Power BI REST API; whether the XMLA connection uses the same host is not verified.

    Government clouds also need the Azure CLI pointed at that cloud first, for example
    'az cloud set --name AzureUSGovernment' then 'az login'.

.EXAMPLE
    .\Deploy-PowerBIProject.ps1 -WorkspaceId <guid> -Parameters @{ Environment='contoso.crm6.dynamics.com' } -WhatIf
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [Parameter(Mandatory)][guid]$WorkspaceId,
    [hashtable]$Parameters = @{},
    [string[]]$Item,
    [string]$SourceRoot = (Join-Path $PSScriptRoot '..\Standard Reports'),
    [string]$FabricApiBase = 'https://api.fabric.microsoft.com/v1',
    [string]$TokenResource = 'https://api.fabric.microsoft.com',
    [string]$PowerBIHost = 'api.powerbi.com'
)

$ErrorActionPreference = 'Stop'
$script:FabricBase = $FabricApiBase.TrimEnd('/')
$utf8 = [Text.UTF8Encoding]::new($false)

function Get-FabricToken {
    $t = az account get-access-token --resource $TokenResource --query accessToken -o tsv
    if ($LASTEXITCODE -ne 0 -or -not $t) { throw "No Azure CLI session. Run 'az login' first." }
    $t
}

function Invoke-Fabric {
    param([string]$Method = 'GET', [Parameter(Mandatory)][string]$Path, $Body)

    $uri = if ($Path -like 'http*') { $Path } else { "$script:FabricBase$Path" }
    for ($attempt = 1; $attempt -le 6; $attempt++) {
        $req = @{
            Method = $Method; Uri = $uri; SkipHttpErrorCheck = $true
            Headers = @{ Authorization = "Bearer $(Get-FabricToken)" }
        }
        if ($Body) {
            $req.Body = $Body | ConvertTo-Json -Depth 20 -Compress
            $req.ContentType = 'application/json'
        }
        $r = Invoke-WebRequest @req
        $code = [int]$r.StatusCode
        if ($code -eq 429) {
            $wait = [int](($r.Headers['Retry-After'] | Select-Object -First 1) ?? 10)
            Write-Verbose "Throttled; waiting ${wait}s"
            Start-Sleep -Seconds ($wait + 1)
        }
        elseif ($code -eq 202) {
            return Wait-FabricOperation $r
        }
        elseif ($code -ge 400) {
            throw "Fabric API $Method $Path failed ($code): $($r.Content)"
        }
        else {
            if ($r.Content) { return $r.Content | ConvertFrom-Json }
            return
        }
    }
    throw "Fabric API $Method $Path kept being throttled."
}

function Wait-FabricOperation($Response) {
    $loc = $Response.Headers['Location'] | Select-Object -First 1
    $wait = [int](($Response.Headers['Retry-After'] | Select-Object -First 1) ?? 5)
    do {
        Start-Sleep -Seconds $wait
        $s = Invoke-RestMethod $loc -Headers @{ Authorization = "Bearer $(Get-FabricToken)" }
    } while ($s.status -in 'NotStarted', 'Running')
    if ($s.status -ne 'Succeeded') { throw "Fabric operation failed: $($s | ConvertTo-Json -Depth 10 -Compress)" }
}

function Get-WorkspaceItems([string]$Collection) {
    $r = Invoke-Fabric -Path "/workspaces/$WorkspaceId/$Collection"
    @($r.value)
}

function Get-ItemName([IO.DirectoryInfo]$Dir) { [IO.Path]::GetFileNameWithoutExtension($Dir.Name) }

function Test-Selected([string]$Name) {
    if (-not $Item) { return $true }
    foreach ($w in $Item) { if ($Name -like $w) { return $true } }
    $false
}

function Set-ModelParameters([string]$Text) {
    foreach ($name in $Parameters.Keys) {
        $value = [string]$Parameters[$name]
        $pattern = '(?m)^(expression\s+' + [regex]::Escape($name) + '\s*=\s*)(?:"[^"]*"|null)(\s+meta\s*\[[^\]]*IsParameterQuery\s*=\s*true)'
        $Text = [regex]::Replace($Text, $pattern, { param($m) $m.Groups[1].Value + '"' + $value + '"' + $m.Groups[2].Value })
    }
    $Text
}

function New-DefinitionParts([string]$Dir, [scriptblock]$Transform) {
    $root = (Resolve-Path -LiteralPath $Dir).Path
    Get-ChildItem -LiteralPath $root -Recurse -File -Force | ForEach-Object {
        $rel = [IO.Path]::GetRelativePath($root, $_.FullName) -replace '\\', '/'
        # .platform: identity comes from the display name. .pbi: local-only cache/settings.
        if ($rel -eq '.platform' -or $rel -eq '.gitignore' -or $rel -like '.pbi/*') { return }
        $bytes = [IO.File]::ReadAllBytes($_.FullName)
        if ($Transform) { $bytes = & $Transform $rel $bytes }
        [pscustomobject]@{ path = $rel; payload = [Convert]::ToBase64String($bytes); payloadType = 'InlineBase64' }
    }
}

function Publish-Item {
    param([string]$Collection, [string]$Name, $Parts, $Existing)

    $match = $Existing | Where-Object displayName -EQ $Name | Select-Object -First 1
    $definition = @{ parts = @($Parts) }
    if ($match) {
        if ($PSCmdlet.ShouldProcess("$Collection/$Name", 'Update definition')) {
            Write-Host "[update] $Name ($($definition.parts.Count) files)"
            Invoke-Fabric -Method POST -Path "/workspaces/$WorkspaceId/$Collection/$($match.id)/updateDefinition" -Body @{ definition = $definition } | Out-Null
        }
        return $match.id
    }
    if ($PSCmdlet.ShouldProcess("$Collection/$Name", 'Create')) {
        Write-Host "[create] $Name ($($definition.parts.Count) files)"
        $created = Invoke-Fabric -Method POST -Path "/workspaces/$WorkspaceId/$Collection" -Body @{ displayName = $Name; definition = $definition }
        if ($created.id) { return $created.id }
        # Long-running create returns no body: look the item up.
        return (Get-WorkspaceItems $Collection | Where-Object displayName -EQ $Name | Select-Object -First 1).id
    }
}

# ---------------------------------------------------------------- semantic models
$root = (Resolve-Path -LiteralPath $SourceRoot).Path
$existingModels = Get-WorkspaceItems 'semanticModels'
$modelIds = @{}
foreach ($m in $existingModels) { $modelIds[$m.displayName] = $m.id }

$modelTransform = {
    param($rel, $bytes)
    if ($rel -eq 'definition/expressions.tmdl' -and $Parameters.Count) {
        return $utf8.GetBytes((Set-ModelParameters $utf8.GetString($bytes)))
    }
    , $bytes
}

Get-ChildItem -LiteralPath $root -Recurse -Directory -Filter '*.SemanticModel' | ForEach-Object {
    $name = Get-ItemName $_
    if (-not (Test-Selected $name)) { return }
    $parts = New-DefinitionParts $_.FullName $modelTransform
    $id = Publish-Item 'semanticModels' $name $parts $existingModels
    if ($id) { $modelIds[$name] = $id }
}

# ---------------------------------------------------------------- reports
$existingReports = Get-WorkspaceItems 'reports'
$workspaceName = (Invoke-Fabric -Path "/workspaces/$WorkspaceId").displayName

# Each model folder also holds an empty '<Model>.Report' shell that only exists so its .pbip opens in Desktop.
# It is not a real report, so it is not deployed.
$modelNames = Get-ChildItem -LiteralPath $root -Recurse -Directory -Filter '*.SemanticModel' | ForEach-Object { Get-ItemName $_ }

Get-ChildItem -LiteralPath $root -Recurse -Directory -Filter '*.Report' | ForEach-Object {
    $name = Get-ItemName $_
    if ($modelNames -contains $name) { return }
    if (-not (Test-Selected $name)) { return }

    $pbir = Get-Content -LiteralPath (Join-Path $_.FullName 'definition.pbir') -Raw | ConvertFrom-Json
    $ref = $pbir.datasetReference
    $modelName = if ($ref.byPath) { [IO.Path]::GetFileNameWithoutExtension((Split-Path $ref.byPath.path -Leaf)) }
    elseif ($ref.byConnection.connectionString -match '(?i)initial catalog=\\?"?([^";\\]+)') { $Matches[1].Trim() }
    else { throw "Cannot work out which semantic model '$name' uses." }

    if (-not $modelIds.ContainsKey($modelName)) {
        Write-Warning "Skipping report '$name': semantic model '$modelName' is not in the workspace (deploy it first)."
        return
    }

    # definition.pbir schema 2.0.0: one connection string; the semanticmodelid pins the model.
    $connection = 'Data Source="powerbi://{0}/v1.0/myorg/{1}";initial catalog="{2}";access mode=readonly;integrated security=ClaimsToken;semanticmodelid={3}' -f $PowerBIHost, $workspaceName, $modelName, $modelIds[$modelName]
    $rebound = [ordered]@{
        '$schema'        = 'https://developer.microsoft.com/json-schemas/fabric/item/report/definitionProperties/2.0.0/schema.json'
        version          = '4.0'
        datasetReference = [ordered]@{ byConnection = [ordered]@{ connectionString = $connection } }
    }
    $pbirBytes = $utf8.GetBytes(($rebound | ConvertTo-Json -Depth 10))

    $reportTransform = {
        param($rel, $bytes)
        if ($rel -eq 'definition.pbir') { return , $pbirBytes }
        , $bytes
    }
    $parts = New-DefinitionParts $_.FullName $reportTransform
    Write-Host "         binding '$name' -> model '$modelName' ($($modelIds[$modelName]))"
    Publish-Item 'reports' $name $parts $existingReports | Out-Null
}

Write-Host 'Done.'
