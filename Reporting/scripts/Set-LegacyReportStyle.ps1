#requires -Version 7.0
<#
.SYNOPSIS
    Applies the Altus 4.0 report look to a legacy-format (report.json) Power BI report.

.DESCRIPTION
    The 4.0 reports share one look: a light-grey page, white rounded "card" visuals with no visual
    header, compact dropdown slicers, 20pt bold KPI values, styled table headers and 8-10pt chart text.
    Most of that comes from the Altus theme, but older visuals carry explicit formatting that overrides it.

    This script rewrites report.json in place so every visual follows the same conventions. It only changes
    formatting. It never changes field bindings, filters, conditional formatting rules, data-point colours
    that are tied to a value, positions or sizes.

    Page:     background #F9F9F9
    Visuals:  white background, 10px rounded white border, visual header hidden, title in Segoe UI Semibold 10
    Card:     value 20pt bold, category label hidden and shown as the visual title instead
    Slicer:   compact (height <= 80) list slicers become dropdowns; text 10pt
    Table / matrix: horizontal gridlines only, 10pt semibold grey headers on white, 9pt values
    Charts:   legend 9pt, data labels 8pt, axis text 9pt (only where those groups already exist)

    Run Desktop > File > Save afterwards to convert the report to PBIR if you want the enhanced format.

.PARAMETER ReportJson
    Path to the report.json to restyle (modified in place).
#>
[CmdletBinding(SupportsShouldProcess)]
param([Parameter(Mandatory)][string]$ReportJson)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Text.Json
$J = [System.Text.Json.Nodes.JsonNode]
$opts = [System.Text.Json.JsonSerializerOptions]::new()
$opts.Encoder = [System.Text.Encodings.Web.JavaScriptEncoder]::UnsafeRelaxedJsonEscaping

function New-Node([string]$json) { ,$J::Parse($json) }
function Lit([string]$v) { New-Node ('{"expr":{"Literal":{"Value":"' + ($v -replace '"', '\"') + '"}}}') }
function ThemeColor([int]$id, [double]$pct = 0) { New-Node ('{"solid":{"color":{"expr":{"ThemeDataColor":{"ColorId":' + $id + ',"Percent":' + $pct.ToString([cultureinfo]::InvariantCulture) + '}}}}}') }
function HexColor([string]$hex) { $q = [char]39; New-Node ('{"solid":{"color":{"expr":{"Literal":{"Value":"' + $q + $hex + $q + '"}}}}}') }

# Returns the 'properties' object of the first selector-less entry in $obj[$group], creating group/entry as needed.
function Get-Props($obj, [string]$group, [switch]$NoCreate) {
    if (-not $obj.ContainsKey($group)) { if ($NoCreate) { return $null }; $obj[$group] = [System.Text.Json.Nodes.JsonArray]::new() }
    $arr = $obj[$group]
    foreach ($e in $arr) { if ($e -is [System.Text.Json.Nodes.JsonObject] -and -not $e.ContainsKey('selector')) {
            if (-not $e.ContainsKey('properties')) { $e['properties'] = [System.Text.Json.Nodes.JsonObject]::new() }
            return ,$e['properties'] } }
    if ($NoCreate) { return $null }
    $e = [System.Text.Json.Nodes.JsonObject]::new(); $e['properties'] = [System.Text.Json.Nodes.JsonObject]::new(); $arr.Add($e)
    ,$e['properties']
}
function Set-P($props, [string]$name, $node) { $props[$name] = $node }

$FONT = 'Segoe UI'
$FONT_SEMI = 'Segoe UI Semibold'
$skipContainer = 'textbox', 'image', 'shape', 'basicShape', 'actionButton'
$chartTypes = 'barChart', 'clusteredBarChart', 'columnChart', 'clusteredColumnChart', 'hundredPercentStackedBarChart', 'hundredPercentStackedColumnChart',
'lineChart', 'areaChart', 'stackedAreaChart', 'lineStackedColumnComboChart', 'lineClusteredColumnComboChart', 'donutChart', 'pieChart',
'scatterChart', 'funnel', 'waterfallChart', 'ribbonChart', 'treemap', 'gauge', 'map', 'filledMap'
$stats = [ordered]@{ pages = 0; visuals = 0; cards = 0; slicers = 0; tables = 0; charts = 0; custom = 0 }

function Convert-Visual($vis) {
    $type = [string]$vis['visualType']
    $stats.visuals++
    if (-not $vis.ContainsKey('vcObjects')) { $vis['vcObjects'] = [System.Text.Json.Nodes.JsonObject]::new() }
    if (-not $vis.ContainsKey('objects')) { $vis['objects'] = [System.Text.Json.Nodes.JsonObject]::new() }
    $vc = $vis['vcObjects']; $ob = $vis['objects']
    $isCustom = $type -match '^[A-Za-z]+[0-9A-F]{16,}$|^PBI_CV_|1448688115699|funnelwithsource|htmlContent'
    if ($isCustom) { $stats.custom++ }

    if ($type -notin $skipContainer) {
        $radius = if ($type -eq 'slicer') { 7 } else { 10 }
        $p = Get-Props $vc 'border'; Set-P $p show (Lit 'true'); Set-P $p color (ThemeColor 0); Set-P $p radius (Lit "${radius}D"); Set-P $p width (Lit '1D')
        $p = Get-Props $vc 'background'; Set-P $p show (Lit 'true'); Set-P $p color (ThemeColor 0); Set-P $p transparency (Lit '0D')
        $p = Get-Props $vc 'visualHeader'; Set-P $p show (Lit 'false')
        $tp = Get-Props $vc 'title' -NoCreate
        $hasTitle = $tp -and $tp.ContainsKey('text') -and -not ($tp.ContainsKey('show') -and (([string]$tp['show']['expr']['Literal']['Value']) -eq 'false'))
        if ($type -eq 'card') {
            $stats.cards++
            # category label moves to the title
            $text = $null
            $q = $vis['prototypeQuery']
            if ($q -and $q['Select'] -and $q['Select'].Count -gt 0) {
                $s0 = $q['Select'][0]
                $text = if ($s0.ContainsKey('NativeReferenceName')) { [string]$s0['NativeReferenceName'] } else { ([string]$s0['Name']) -replace '^.*?\.', '' }
            }
            if ($text -and -not $hasTitle) {
                $tp = Get-Props $vc 'title'
                Set-P $tp text (Lit ("'" + ($text -replace "'", "''") + "'")); $hasTitle = $true
            }
            $l = Get-Props $ob 'labels'; Set-P $l fontSize (Lit '20D'); Set-P $l bold (Lit 'true'); Set-P $l fontFamily (Lit "'$FONT'")
            $c = Get-Props $ob 'categoryLabels'; Set-P $c show (Lit 'false')
        }
        if ($hasTitle -or ($type -eq 'card')) {
            $tp = Get-Props $vc 'title'
            Set-P $tp show (Lit 'true'); Set-P $tp fontSize (Lit '10D'); Set-P $tp fontFamily (Lit "'$FONT_SEMI'")
            Set-P $tp alignment (Lit $(if ($type -eq 'card') { "'center'" } else { "'left'" }))
        }
    }

    switch -Regex ($type) {
        '^slicer$' {
            $stats.slicers++
            $d = Get-Props $ob 'data' -NoCreate
            $mode = if ($d -and $d.ContainsKey('mode')) { [string]$d['mode']['expr']['Literal']['Value'] } else { $null }
            $h = [double]$script:currentHeight
            if (($null -eq $mode -or $mode -eq "'Basic'") -and $h -gt 0 -and $h -le 80) { $d = Get-Props $ob 'data'; Set-P $d mode (Lit "'Dropdown'") }
            $hd = Get-Props $ob 'header'; Set-P $hd textSize (Lit '10D'); Set-P $hd fontFamily (Lit "'$FONT'")
            $it = Get-Props $ob 'items'; Set-P $it textSize (Lit '10D')
            $pd = Get-Props $vc 'padding'; Set-P $pd bottom (Lit '8D')
        }
        '^(tableEx|pivotTable)$' {
            $stats.tables++
            $g = Get-Props $ob 'grid'
            Set-P $g gridHorizontal (Lit 'true'); Set-P $g gridHorizontalColor (ThemeColor 0 -0.1); Set-P $g gridVertical (Lit 'false')
            Set-P $g outlineColor (ThemeColor 0); Set-P $g rowPadding (Lit '5D'); Set-P $g textSize (Lit '8D')
            foreach ($grp in 'columnHeaders', 'rowHeaders') {
                if ($grp -eq 'rowHeaders' -and $type -ne 'pivotTable') { continue }
                $ch = Get-Props $ob $grp
                Set-P $ch fontSize (Lit '10D'); Set-P $ch fontColor (HexColor '#666666'); Set-P $ch backColor (ThemeColor 0); Set-P $ch fontFamily (Lit "'$FONT_SEMI'")
            }
            $v = Get-Props $ob 'values'
            Set-P $v fontSize (Lit '9D'); Set-P $v backColorPrimary (ThemeColor 0); Set-P $v backColorSecondary (HexColor '#FFFFFF')
        }
        default {
            if ($type -in $chartTypes) {
                $stats.charts++
                $lg = Get-Props $ob 'legend' -NoCreate; if ($lg) { Set-P $lg fontSize (Lit '9D') }
                $lb = Get-Props $ob 'labels' -NoCreate; if ($lb) { Set-P $lb fontSize (Lit '8D') }
                foreach ($ax in 'categoryAxis', 'valueAxis', 'y1AxisReferenceLine') { $a = Get-Props $ob $ax -NoCreate; if ($a -and $ax -ne 'y1AxisReferenceLine') { Set-P $a fontSize (Lit '9D'); Set-P $a fontFamily (Lit "'$FONT'") } }
            }
        }
    }
}

$text = [IO.File]::ReadAllText($ReportJson)
$root = $J::Parse($text)
foreach ($sec in $root['sections']) {
    $stats.pages++
    $width = [double]$sec['width']
    $cfg = $J::Parse([string]$sec['config'])
    if ($width -ge 600) {
        if (-not $cfg.AsObject().ContainsKey('objects')) { $cfg['objects'] = [System.Text.Json.Nodes.JsonObject]::new() }
        $bg = Get-Props $cfg['objects'] 'background'
        Set-P $bg color (HexColor '#F9F9F9'); Set-P $bg transparency (Lit '0D')
        $sec['config'] = $cfg.ToJsonString($opts)
    }
    foreach ($vcn in $sec['visualContainers']) {
        $vcfg = $J::Parse([string]$vcn['config'])
        $sv = $vcfg['singleVisual']
        if ($null -eq $sv) { continue }
        $script:currentHeight = [double]$vcn['height']
        Convert-Visual $sv
        $vcn['config'] = $vcfg.ToJsonString($opts)
    }
}
if ($PSCmdlet.ShouldProcess($ReportJson, 'Restyle')) {
    [IO.File]::WriteAllText($ReportJson, $root.ToJsonString($opts), [Text.UTF8Encoding]::new($false))
}
$stats.GetEnumerator() | ForEach-Object { '{0,-8} {1}' -f $_.Key, $_.Value }
