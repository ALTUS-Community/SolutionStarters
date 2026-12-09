#requires -Version 7.0
<#
.SYNOPSIS
    Imports a published thin report (.pbix) into a PBIP report folder, so the repo mirrors the release.

.DESCRIPTION
    New-format .pbix files contain the report as PBIR (Report/definition/...) with minified JSON.
    This copies that into '<name>.Report' as pretty-printed JSON (UTF-8 without BOM, CRLF), which is
    how Power BI Desktop writes it, so git diffs show real changes only.

    It replaces:   definition/, StaticResources/, CustomVisuals/
    It removes:    legacy report.json and semanticModelDiagramLayout.json (superseded by definition/)
    It keeps:      .platform (item identity), definition.pbir (semantic model binding), .pbi/

    The folder then mirrors the release exactly; pages or visuals dropped from the release are
    dropped here too (git history keeps them).

.PARAMETER Pbix
    The downloaded .pbix.

.PARAMETER TargetReportFolder
    The '<name>.Report' folder in the repo.
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [Parameter(Mandatory)][string]$Pbix,
    [Parameter(Mandatory)][string]$TargetReportFolder
)

$ErrorActionPreference = 'Stop'
$utf8 = [Text.UTF8Encoding]::new($false)
$target = (Resolve-Path -LiteralPath $TargetReportFolder).Path
$tmp = Join-Path ([IO.Path]::GetTempPath()) ("pbix-" + [guid]::NewGuid())
New-Item -ItemType Directory $tmp | Out-Null

function Format-Json([string]$Text) {
    $doc = [System.Text.Json.JsonDocument]::Parse($Text)
    $opts = [System.Text.Json.JsonWriterOptions]::new()
    $opts.Indented = $true
    $opts.Encoder = [System.Text.Encodings.Web.JavaScriptEncoder]::UnsafeRelaxedJsonEscaping
    $ms = [IO.MemoryStream]::new()
    $w = [System.Text.Json.Utf8JsonWriter]::new($ms, $opts)
    $doc.WriteTo($w); $w.Flush(); $doc.Dispose()
    ([Text.Encoding]::UTF8.GetString($ms.ToArray()) -replace "`r?`n", "`r`n")
}

function Copy-Folder([string]$From, [string]$To, [switch]$PrettyJson) {
    if (Test-Path -LiteralPath $To) { Remove-Item -LiteralPath $To -Recurse -Force }
    foreach ($f in Get-ChildItem -LiteralPath $From -Recurse -File) {
        $dest = Join-Path $To ([IO.Path]::GetRelativePath($From, $f.FullName))
        New-Item -ItemType Directory -Force (Split-Path $dest) | Out-Null
        if ($PrettyJson -and $f.Extension -eq '.json') {
            [IO.File]::WriteAllText($dest, (Format-Json ([IO.File]::ReadAllText($f.FullName))), $utf8)
        }
        else { Copy-Item -LiteralPath $f.FullName -Destination $dest }
    }
}

try {
    [IO.Compression.ZipFile]::ExtractToDirectory((Resolve-Path -LiteralPath $Pbix).Path, $tmp)
    $report = Join-Path $tmp 'Report'
    if (-not (Test-Path (Join-Path $report 'definition'))) { throw "$Pbix has no Report/definition (not a PBIR-format report)." }

    if ($PSCmdlet.ShouldProcess($target, "Replace report content from $(Split-Path $Pbix -Leaf)")) {
        Copy-Folder (Join-Path $report 'definition') (Join-Path $target 'definition') -PrettyJson
        if (Test-Path (Join-Path $report 'StaticResources')) { Copy-Folder (Join-Path $report 'StaticResources') (Join-Path $target 'StaticResources') -PrettyJson }
        if (Test-Path (Join-Path $report 'CustomVisuals')) { Copy-Folder (Join-Path $report 'CustomVisuals') (Join-Path $target 'CustomVisuals') }
        elseif (Test-Path (Join-Path $target 'CustomVisuals')) { Remove-Item (Join-Path $target 'CustomVisuals') -Recurse -Force }
        foreach ($legacy in 'report.json', 'semanticModelDiagramLayout.json') {
            $p = Join-Path $target $legacy
            if (Test-Path $p) { Remove-Item $p; Write-Host "[removed legacy] $legacy" }
        }
        Write-Host ("Imported {0} pages into {1}" -f (Get-ChildItem (Join-Path $target 'definition\pages') -Directory).Count, (Split-Path $target -Leaf))
    }
}
finally { Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue }
