#requires -Version 7.0
<#
.SYNOPSIS
    Merges a semantic model extracted from a .pbit template (pbi-tools, TMDL) into a PBIP
    semantic model's definition folder, without the serialization noise.

.DESCRIPTION
    pbi-tools output differs from Power BI Desktop's own TMDL: it adds a UTF-8 BOM, drops every
    lineageTag, writes a database GUID and nulls out parameter values. Copying it over a PBIP
    folder would rewrite almost every line. This script instead writes the template's content
    but keeps what Desktop owns:

      - lineageTag values, matched by object path (table/column/measure/...)
      - values of Power Query parameters that already exist in the target
      - the plain 'database' header
      - UTF-8 without BOM, CRLF line endings

    Objects that exist only in the template come through without a lineageTag; Power BI Desktop
    adds one the next time the project is saved. Files that exist only in the target are reported,
    and deleted only with -Prune.

.PARAMETER TemplateDefinition
    The 'Model' folder produced by:  pbi-tools extract -pbixPath X.pbit -extractFolder <dir>

.PARAMETER TargetDefinition
    The '<name>.SemanticModel/definition' folder in the repo.

.EXAMPLE
    .\Import-TemplateModel.ps1 -TemplateDefinition .\out\Model -TargetDefinition '.\Standard Reports\...\definition' -Prune
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [Parameter(Mandatory)][string]$TemplateDefinition,
    [Parameter(Mandatory)][string]$TargetDefinition,
    [switch]$Prune
)

$ErrorActionPreference = 'Stop'
$utf8 = [Text.UTF8Encoding]::new($false)
$types = 'table|column|measure|hierarchy|level|partition|calculationGroup|calculationItem|role|tablePermission|expression|culture|perspective|perspectiveTable|dataSource|function'
$headerRe = [regex]"^(?<tabs>\t*)(?<type>$types)\s+(?<name>'(?:[^']|'')*'|[^\s=]+)"
$tagRe = [regex]'^(?<tabs>\t*)lineageTag:\s*(?<g>[0-9a-fA-F-]{36})\s*$'

function Read-Lines([string]$Path) {
    ([IO.File]::ReadAllText($Path) -replace "`r`n", "`n" -replace "`r", "`n").Split("`n")
}

# Walks TMDL lines and yields one record per object: its key path, depth and header/block bounds.
function Get-Objects([string[]]$Lines) {
    $stack = @{}
    $objects = [System.Collections.Generic.List[object]]::new()
    $open = @{}
    $inFence = $false
    for ($i = 0; $i -lt $Lines.Count; $i++) {
        $line = $Lines[$i]
        $wasInFence = $inFence
        if (([regex]::Matches($line, '```')).Count % 2 -eq 1) { $inFence = -not $inFence }
        if ($wasInFence -or $line.Trim() -eq '') { continue }
        $depth = ($line.Length - $line.TrimStart("`t").Length)

        # A non-blank line at depth <= an open object's depth closes that object.
        foreach ($d in @($open.Keys | Where-Object { $_ -ge $depth })) {
            $open[$d].End = $i; $open.Remove($d)
        }
        $m = $headerRe.Match($line)
        if ($m.Success -and $m.Groups['tabs'].Length -eq $depth) {
            $stack[$depth] = "$($m.Groups['type'].Value) $($m.Groups['name'].Value)"
            foreach ($k in @($stack.Keys | Where-Object { $_ -gt $depth })) { $stack.Remove($k) }
            $key = (0..$depth | ForEach-Object { $stack[$_] }) -join '/'
            $obj = [pscustomobject]@{ Key = $key; Depth = $depth; Header = $i; End = $Lines.Count; Tag = $null; InsertAt = -1 }
            $objects.Add($obj); $open[$depth] = $obj
        }
    }
    $objects
}

function Get-FenceMap([string[]]$Lines) {
    $map = [bool[]]::new($Lines.Count)   # true when the line starts inside a ``` block
    $fence = $false
    for ($i = 0; $i -lt $Lines.Count; $i++) {
        $map[$i] = $fence
        if (([regex]::Matches($Lines[$i], '```')).Count % 2 -eq 1) { $fence = -not $fence }
    }
    , $map
}

function Get-Depth([string]$Line) { $Line.Length - $Line.TrimStart("`t").Length }

# Index just past line $From and everything that belongs to it (fenced / deeper-indented continuation).
function Skip-Continuation([string[]]$Lines, [bool[]]$Fence, [int]$From, [int]$ChildDepth, [int]$Limit) {
    $k = $From + 1
    while ($k -lt $Limit -and ($Fence[$k] -or ($Lines[$k].Trim() -ne '' -and (Get-Depth $Lines[$k]) -gt $ChildDepth))) { $k++ }
    $k
}

# object key -> @{ Guid; Prev } where Prev is the property that precedes lineageTag in the file (or $null).
function Get-TagMap([string[]]$Lines) {
    $map = @{}
    $fence = Get-FenceMap $Lines
    foreach ($o in (Get-Objects $Lines)) {
        $prev = $null
        for ($i = $o.Header + 1; $i -lt $o.End; $i++) {
            if ($fence[$i] -or $Lines[$i].Trim() -eq '' -or (Get-Depth $Lines[$i]) -ne $o.Depth + 1) { continue }
            $m = $tagRe.Match($Lines[$i])
            if ($m.Success) { $map[$o.Key] = @{ Guid = $m.Groups['g'].Value; Prev = $prev }; break }
            if ($Lines[$i].TrimStart("`t") -match '^(\w+)') { $prev = $Matches[1] }
        }
    }
    $map
}

function Add-Tags([string[]]$Lines, [hashtable]$Tags) {
    $insert = @{}   # line index -> lines to insert before it
    $fence = Get-FenceMap $Lines
    foreach ($o in (Get-Objects $Lines)) {
        if (-not $Tags.ContainsKey($o.Key)) { continue }
        $tag = $Tags[$o.Key]
        $hasTag = $false; $prevLine = -1; $firstOther = -1
        for ($i = $o.Header + 1; $i -lt $o.End; $i++) {
            if ($fence[$i] -or $Lines[$i].Trim() -eq '' -or (Get-Depth $Lines[$i]) -ne $o.Depth + 1) { continue }
            if ($tagRe.IsMatch($Lines[$i])) { $hasTag = $true; break }
            $name = if ($Lines[$i].TrimStart("`t") -match '^(\w+)') { $Matches[1] } else { '' }
            if ($tag.Prev -and $name -eq $tag.Prev -and $prevLine -lt 0) { $prevLine = $i }
            if ($firstOther -lt 0 -and ($name -match "^(annotation|changedProperty|$types)$")) { $firstOther = $i }
        }
        if ($hasTag) { continue }
        if (-not $tag.Prev) { $at = Skip-Continuation $Lines $fence $o.Header ($o.Depth + 1) $o.End }   # first property
        elseif ($prevLine -ge 0) { $at = Skip-Continuation $Lines $fence $prevLine ($o.Depth + 1) $o.End }
        elseif ($firstOther -ge 0) { $at = $firstOther }                                                 # before annotations / children
        else {
            $at = $o.End
            while ($at -gt $o.Header + 1 -and $Lines[$at - 1].Trim() -eq '') { $at-- }
        }
        $insert[$at] = @($insert[$at]) + (("`t" * ($o.Depth + 1)) + 'lineageTag: ' + $tag.Guid)
    }
    $out = [System.Collections.Generic.List[string]]::new()
    for ($i = 0; $i -le $Lines.Count; $i++) {
        if ($insert.ContainsKey($i)) { foreach ($l in $insert[$i]) { if ($l) { $out.Add($l) } } }
        if ($i -lt $Lines.Count) { $out.Add($Lines[$i]) }
    }
    , $out.ToArray()
}

$tplRoot = (Resolve-Path -LiteralPath $TemplateDefinition).Path
$tgtRoot = (Resolve-Path -LiteralPath $TargetDefinition).Path
$stats = @{ Merged = 0; Added = 0; Unchanged = 0 }

foreach ($f in Get-ChildItem -LiteralPath $tplRoot -Recurse -File) {
    $rel = [IO.Path]::GetRelativePath($tplRoot, $f.FullName)
    $dest = Join-Path $tgtRoot $rel
    $lines = Read-Lines $f.FullName

    if (Test-Path -LiteralPath $dest) {
        $old = Read-Lines $dest
        $lines = Add-Tags $lines (Get-TagMap $old)
        $text = $lines -join "`n"
        if ($rel -eq 'database.tmdl') { $text = [regex]::Replace($text, '(?m)^database .*$', 'database') }
        if ($rel -eq 'model.tmdl') {
            # Authoring-tool metadata, not model content: templates drop the DevMode marker.
            $oldTool = $old | Where-Object { $_ -match '^annotation PBI_ProTooling\b' } | Select-Object -First 1
            if ($oldTool) { $text = [regex]::Replace($text, '(?m)^annotation PBI_ProTooling\b.*$', { param($m) $oldTool }) }
        }
        if ($rel -eq 'expressions.tmdl') {
            $paramRe = [regex]'(?m)^(?<h>expression\s+(?<n>\w+)\s*=\s*)(?<v>"[^"]*"|null)(?<t>\s+meta\s*\[[^\]]*IsParameterQuery\s*=\s*true)'
            $oldParams = @{}
            foreach ($m in $paramRe.Matches(($old -join "`n"))) { $oldParams[$m.Groups['n'].Value] = $m.Groups['v'].Value }
            $text = $paramRe.Replace($text, { param($m) $n = $m.Groups['n'].Value
                    $m.Groups['h'].Value + $(if ($oldParams.ContainsKey($n)) { $oldParams[$n] } else { $m.Groups['v'].Value }) + $m.Groups['t'].Value })
        }
        $kind = 'Merged'
    }
    else { $text = $lines -join "`n"; $kind = 'Added' }

    $bytes = $utf8.GetBytes(($text -replace "`n", "`r`n"))
    if ($kind -eq 'Merged' -and [IO.File]::ReadAllBytes($dest).Length -eq $bytes.Length -and
        [Linq.Enumerable]::SequenceEqual([IO.File]::ReadAllBytes($dest), $bytes)) { $stats.Unchanged++; continue }
    if ($PSCmdlet.ShouldProcess($rel, $kind)) {
        New-Item -ItemType Directory -Force (Split-Path $dest) | Out-Null
        [IO.File]::WriteAllBytes($dest, $bytes)
        $stats[$kind]++
    }
}

$extra = Get-ChildItem -LiteralPath $tgtRoot -Recurse -File | Where-Object {
    -not (Test-Path -LiteralPath (Join-Path $tplRoot ([IO.Path]::GetRelativePath($tgtRoot, $_.FullName)))) }
foreach ($e in $extra) {
    $rel = [IO.Path]::GetRelativePath($tgtRoot, $e.FullName)
    if ($Prune -and $PSCmdlet.ShouldProcess($rel, 'Delete')) { Remove-Item -LiteralPath $e.FullName; Write-Host "[deleted] $rel" }
    else { Write-Warning "Only in target (not in template): $rel" }
}
Write-Host ("Merged {0}, added {1}, unchanged {2}" -f $stats.Merged, $stats.Added, $stats.Unchanged)
