<#
.SYNOPSIS
    Installs the tools needed to work with the Reporting solution starters.

.DESCRIPTION
    Installs (idempotently) via winget:
      - PowerShell 7
      - Power BI Report Builder      (edit the .rdl paginated reports)
      - Tabular Editor 2             (edit semantic models / TMDL / model.bim)
      - SSMS 22                      (optional, -IncludeSsms; run the .sql view scripts)
    and installs pbi-tools from its latest GitHub release into -PbiToolsPath
    and adds that folder to the user PATH.

    Power BI Desktop is NOT installed here. pbi-tools cannot use the Microsoft
    Store build, so install the standalone (MSI/exe) build from the Microsoft
    Download Center.

.PARAMETER PbiToolsPath
    Where pbi-tools is unzipped. Default C:\pbi-tools.

.PARAMETER IncludeSsms
    Also install SQL Server Management Studio 22.

.EXAMPLE
    .\Setup-DevTools.ps1
    .\Setup-DevTools.ps1 -IncludeSsms
#>
[CmdletBinding()]
param(
    [string]$PbiToolsPath = 'C:\pbi-tools',
    [switch]$IncludeSsms
)

$ErrorActionPreference = 'Stop'

if (-not $IsWindows -and $PSVersionTable.PSEdition -eq 'Core') {
    throw 'These tools are Windows-only.'
}
if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
    throw 'winget not found. Install "App Installer" from the Microsoft Store and re-run.'
}

function Install-WingetPackage {
    param([Parameter(Mandatory)][string]$Id, [Parameter(Mandatory)][string]$Name)

    winget list --id $Id --exact --source winget --accept-source-agreements | Out-Null
    if ($LASTEXITCODE -eq 0) {
        Write-Host "[skip] $Name already installed"
        return
    }
    Write-Host "[install] $Name ($Id)"
    winget install --id $Id --exact --source winget `
        --accept-package-agreements --accept-source-agreements --disable-interactivity
    # 0 = ok, -1978335189 = no applicable upgrade / already installed
    if ($LASTEXITCODE -notin 0, -1978335189) {
        Write-Warning "$Name install exited with code $LASTEXITCODE"
    }
}

function Install-PbiTools {
    param([string]$Path)

    $release = Invoke-RestMethod 'https://api.github.com/repos/pbi-tools/pbi-tools/releases/latest' `
        -Headers @{ 'User-Agent' = 'Setup-DevTools' }
    # Desktop (.NET Framework) build: pbi-tools.<version>.zip. Not the .core / .net9 builds.
    $asset = $release.assets | Where-Object { $_.name -match '^pbi-tools\.\d+(\.\d+)*\.zip$' } | Select-Object -First 1
    if (-not $asset) { throw 'Could not find the pbi-tools Desktop zip in the latest release.' }

    $exe = Join-Path $Path 'pbi-tools.exe'
    if (Test-Path $exe) {
        $installed = (Get-Item $exe).VersionInfo.ProductVersion
        Write-Host "[info] pbi-tools present (file version $installed); latest release is $($release.tag_name)"
    }

    $tmp = Join-Path ([IO.Path]::GetTempPath()) ("pbi-tools-" + [guid]::NewGuid())
    New-Item -ItemType Directory -Path $tmp | Out-Null
    try {
        $zip = Join-Path $tmp $asset.name
        Write-Host "[install] pbi-tools $($release.tag_name) -> $Path"
        Invoke-WebRequest $asset.browser_download_url -OutFile $zip -UseBasicParsing
        Unblock-File $zip
        Expand-Archive $zip -DestinationPath $Path -Force
    }
    finally {
        Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue
    }

    $userPath = [Environment]::GetEnvironmentVariable('Path', 'User')
    if (($userPath -split ';') -notcontains $Path) {
        [Environment]::SetEnvironmentVariable('Path', "$userPath;$Path", 'User')
        Write-Host "[path] added $Path to user PATH (open a new terminal to pick it up)"
    }
    $env:Path += ";$Path"
}

Install-WingetPackage -Id 'Microsoft.PowerShell'              -Name 'PowerShell 7'
Install-WingetPackage -Id 'Microsoft.PowerBIReportBuilder'    -Name 'Power BI Report Builder'
Install-WingetPackage -Id 'TabularEditor.TabularEditor.2'     -Name 'Tabular Editor 2'
if ($IncludeSsms) {
    Install-WingetPackage -Id 'Microsoft.SQLServerManagementStudio.22' -Name 'SSMS 22'
}
Install-PbiTools -Path $PbiToolsPath

$desktop = 'C:\Program Files\Microsoft Power BI Desktop\bin\PBIDesktop.exe'
if (-not (Test-Path $desktop)) {
    Write-Warning 'Power BI Desktop (standalone MSI/exe build) not found. Install it from the Microsoft Download Center; the Microsoft Store version does not work with pbi-tools.'
}

Write-Host "`nDone. Verify with: pbi-tools info"
