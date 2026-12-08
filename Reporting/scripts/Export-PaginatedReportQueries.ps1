#requires -Version 7.0
<#
.SYNOPSIS
    Extracts the dataset queries embedded in the paginated report (.rdl) files into readable .sql files.

.DESCRIPTION
    The .rdl file is the only source of truth for a paginated report. Each report folder also carries one
    <DatasetName>.sql file per dataset so queries can be read, reviewed and diffed without opening a
    1 MB XML file. Those .sql files are generated output: never edit them by hand, edit the RDL (in Power BI
    Report Builder) and re-run this script.

    For every .rdl under -Path the script writes <DatasetName>.sql next to it (UTF-8 without BOM, CRLF line
    endings, the query text exactly as stored in the RDL) and removes any other .sql file in that folder.

    With -Check nothing is written. The script lists missing, out-of-date and orphaned .sql files and exits
    with code 1 if there are any, so it can run as a pipeline gate.

.PARAMETER Path
    Folder to search for .rdl files. Defaults to the repo's "Paginated Reports" folder.

.PARAMETER Check
    Report drift only; do not modify files.
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [string]$Path = (Join-Path $PSScriptRoot '..\Paginated Reports'),
    [switch]$Check
)

$ErrorActionPreference = 'Stop'
$utf8 = [System.Text.UTF8Encoding]::new($false)
$drift = 0

foreach ($rdl in Get-ChildItem -LiteralPath $Path -Filter *.rdl -Recurse -File) {
    [xml]$xml = Get-Content -LiteralPath $rdl.FullName -Raw -Encoding utf8
    $ns = [System.Xml.XmlNamespaceManager]::new($xml.NameTable)
    $ns.AddNamespace('r', $xml.DocumentElement.NamespaceURI)

    $expected = @{}
    foreach ($ds in $xml.SelectNodes('//r:DataSet', $ns)) {
        $cmd = $ds.SelectSingleNode('r:Query/r:CommandText', $ns)
        if (-not $cmd) { continue }
        # The XML parser normalises line endings to LF; write CRLF to match the rest of the repo.
        $expected["$($ds.GetAttribute('Name')).sql"] = ($cmd.InnerText.Trim() -replace "`r?`n", "`r`n") + "`r`n"
    }

    $dir = $rdl.DirectoryName
    $existing = Get-ChildItem -LiteralPath $dir -Filter *.sql -File

    foreach ($name in $expected.Keys | Sort-Object) {
        $file = Join-Path $dir $name
        $current = if (Test-Path -LiteralPath $file) { [System.IO.File]::ReadAllText($file, $utf8) } else { $null }
        if ($current -ceq $expected[$name]) { continue }
        $drift++
        if ($Check) { Write-Host "DRIFT   $($rdl.Directory.Name)/$name ($(if ($null -eq $current) { 'missing' } else { 'out of date' }))"; continue }
        if ($PSCmdlet.ShouldProcess($file, 'Write query')) { [System.IO.File]::WriteAllText($file, $expected[$name], $utf8) }
    }

    foreach ($orphan in $existing | Where-Object { -not $expected.ContainsKey($_.Name) }) {
        $drift++
        if ($Check) { Write-Host "ORPHAN  $($rdl.Directory.Name)/$($orphan.Name)"; continue }
        if ($PSCmdlet.ShouldProcess($orphan.FullName, 'Remove orphan .sql')) { Remove-Item -LiteralPath $orphan.FullName }
    }

    Write-Host "$($rdl.Directory.Name): $($expected.Count) dataset quer$(if ($expected.Count -eq 1) {'y'} else {'ies'})"
}

if ($Check -and $drift) { Write-Error "$drift .sql file(s) differ from the RDL. Run this script without -Check to regenerate." -ErrorAction Continue; exit 1 }
