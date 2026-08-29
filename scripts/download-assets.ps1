#Requires -Version 7
<#
.DESCRIPTION
Fetches and unpacks pinned GitHub release assets used to assemble the OptiPlex 3070 SFF
Tahoe 26.6 Hackintosh EFI. Safe to re-run; already-downloaded archives are skipped.
#>
[CmdletBinding()]
param(
    [switch]$Force
)

$ErrorActionPreference = 'Stop'
$Root   = Split-Path $PSScriptRoot -Parent
$Assets = Join-Path $PSScriptRoot 'assets'
$Headers = @{ 'User-Agent' = 'hackintosh-efi-builder' }
if ($env:GH_TOKEN) {
    $Headers['Authorization'] = "Bearer $env:GH_TOKEN"
    Write-Host "  (using authenticated GitHub API via GH_TOKEN)"
}

New-Item -ItemType Directory -Force -Path $Assets | Out-Null

function Get-LatestTag {
    param([string]$Repo)
    $r = Invoke-RestMethod -Uri "https://api.github.com/repos/$Repo/releases/latest" -Headers $Headers
    return $r.tag_name
}

function Get-ReleaseZip {
    param(
        [string]$Repo,
        [string]$AssetPattern,
        [string]$OutFile = $null,
        [string]$TagOverride = $null
    )
    if (-not $TagOverride) { $TagOverride = Get-LatestTag -Repo $Repo }
    $rel = Invoke-RestMethod -Uri "https://api.github.com/repos/$Repo/releases/tags/$TagOverride" -Headers $Headers
    $asset = $rel.assets | Where-Object { $_.name -like $AssetPattern } | Select-Object -First 1
    if (-not $asset) { throw "No asset matching '$AssetPattern' in $Repo $TagOverride" }
    if (-not $OutFile) { $OutFile = $asset.name }
    $dest = Join-Path $Assets $OutFile
    if ((Test-Path $dest) -and -not $Force) {
        Write-Verbose "  (cached) $OutFile"
        return $dest
    }
    Write-Host "  downloading $OutFile ..."
    Invoke-WebRequest -Uri $asset.browser_download_url -Headers $Headers -OutFile $dest
    return $dest
}

function Expand-ZipTo {
    param([string]$Zip, [string]$Dest)
    New-Item -ItemType Directory -Force -Path $Dest | Out-Null
    Expand-Archive -Path $Zip -DestinationPath $Dest -Force
}

Write-Host "== Fetching asset versions =="
$ocTag  = Get-LatestTag -Repo 'acidanthera/OpenCorePkg'

Write-Host "== Downloading ($ocTag / latest) =="

function Get-ReleaseAsset {
    param(
        [string]$Repo,
        [string]$AssetPattern,
        [string]$OutFile = $null,
        [string]$TagOverride = $null
    )
    if (-not $TagOverride) { $TagOverride = Get-LatestTag -Repo $Repo }
    $rel = Invoke-RestMethod -Uri "https://api.github.com/repos/$Repo/releases/tags/$TagOverride" -Headers $Headers
    $asset = $rel.assets | Where-Object { $_.name -like $AssetPattern } | Select-Object -First 1
    if (-not $asset) { throw "No asset matching '$AssetPattern' in $Repo $TagOverride" }
    if (-not $OutFile) { $OutFile = $asset.name }
    $dest = Join-Path $Assets $OutFile
    if ((Test-Path $dest) -and -not $Force) {
        Write-Verbose "  (cached) $OutFile"
        return $dest
    }
    Write-Host "  downloading $OutFile ..."
    Invoke-WebRequest -Uri $asset.browser_download_url -Headers $Headers -OutFile $dest
    return $dest
}

# --- OpenCore ---
Write-Host "[OpenCore]"
$ocZip = Get-ReleaseZip 'acidanthera/OpenCorePkg' 'OpenCore-*-RELEASE.zip'
$ocDest = Join-Path $Assets "opencore-$ocTag"
if (Test-Path $ocDest) { Remove-Item $ocDest -Recurse -Force }
Expand-ZipTo $ocZip $ocDest

# --- Acidanthera kexts (RELEASE) ---
$kextRepos = @(
    'acidanthera/Lilu',
    'acidanthera/VirtualSMC',
    'acidanthera/WhateverGreen',
    'acidanthera/AppleALC',
    'acidanthera/NVMeFix',
    'acidanthera/RestrictEvents'
)
foreach ($repo in $kextRepos) {
    $name = ($repo -split '/')[1]
    Write-Host "[$name]"
    $zip = Get-ReleaseZip $repo '*RELEASE.zip'
    $dest = Join-Path $Assets $name
    if (Test-Path $dest) { Remove-Item $dest -Recurse -Force }
    Expand-ZipTo $zip $dest
}

# --- Ethernet ---
Write-Host "[RealtekRTL8111]"
$rtl = Get-ReleaseZip 'Mieze/RTL8111_driver_for_OS_X' '*.zip'
$dest = Join-Path $Assets 'RealtekRTL8111'
if (Test-Path $dest) { Remove-Item $dest -Recurse -Force }
Expand-ZipTo $rtl $dest

# --- Intel Wi-Fi: itlwm.kext (Tahoe-compatible via HeliPort) ---
Write-Host "[itlwm]"
$itl = Get-ReleaseZip 'OpenIntelWireless/itlwm' 'itlwm_*.kext.zip'
$dest = Join-Path $Assets 'itlwm'
if (Test-Path $dest) { Remove-Item $dest -Recurse -Force }
Expand-ZipTo $itl $dest

# --- Intel Wi-Fi: HeliPort app (dmg, kept for extras/) ---
Write-Host "[HeliPort]"
$hlp = Get-ReleaseAsset 'OpenIntelWireless/HeliPort' 'HeliPort.dmg'
Write-Host "  -> $hlp"

# --- Intel Bluetooth ---
Write-Host "[IntelBluetoothFirmware]"
$ibt = Get-ReleaseZip 'OpenIntelWireless/IntelBluetoothFirmware' 'IntelBluetooth-*.zip'
$dest = Join-Path $Assets 'IntelBluetoothFirmware'
if (Test-Path $dest) { Remove-Item $dest -Recurse -Force }
Expand-ZipTo $ibt $dest

# --- BlueToolFixup (keeps Intel BT functional across sleep/OS updates) ---
Write-Host "[BrcmPatchRAM (BlueToolFixup)]"
$btfu = Get-ReleaseZip 'acidanthera/BrcmPatchRAM' 'BrcmPatchRAM-*-RELEASE.zip'
$dest = Join-Path $Assets 'BrcmPatchRAM'
if (Test-Path $dest) { Remove-Item $dest -Recurse -Force }
Expand-ZipTo $btfu $dest

# --- ACPI compiler (iasl.exe, best-effort / non-fatal) ---
Write-Host "[acpica iasl]"
try {
    $iasl = Get-ReleaseZip 'acpica/acpica' 'iasl-*.zip' -TagOverride (Get-LatestTag -Repo 'acpica/acpica')
    $winDir = Join-Path $Assets 'win'
    New-Item -ItemType Directory -Force -Path $winDir | Out-Null
    $iaslExe = Get-ChildItem -Path (Join-Path $winDir '*') -Filter 'iasl.exe' -Recurse -ErrorAction SilentlyContinue
    if (-not $iaslExe) {
        Expand-Archive -Path $iasl -DestinationPath $winDir -Force
        Write-Host "  iasl installed to $winDir"
    }
} catch {
    Write-Warning "acpica/iasl download failed (non-fatal): $($_.Exception.Message)"
}

# --- USB mapping (USBToolBox kext RELEASE + tool) ---
Write-Host "[USBToolBox]"
$utb = Get-ReleaseZip 'USBToolBox/kext' '*RELEASE.zip'
$dest = Join-Path $Assets 'USBToolBox'
if (Test-Path $dest) { Remove-Item $dest -Recurse -Force }
Expand-ZipTo $utb $dest
Write-Host "[USBToolBox tool (windows)]"
$toolZip = Get-ReleaseAsset 'USBToolBox/tool' 'Windows.zip'
$dest = Join-Path $Assets 'USBToolBoxTool'
if (Test-Path $dest) { Remove-Item $dest -Recurse -Force }
Expand-ZipTo $toolZip $dest

# --- Sync lightweight utility copies into extras/ (repo-friendly subset) ---
Write-Host "== Syncing extras/ =="
$Extras = Join-Path $Root 'extras'
New-Item -ItemType Directory -Force -Path $Extras | Out-Null
$ocTools = Join-Path $Assets ('opencore-' + $ocTag)
$macserialPath = Get-ChildItem -Path $ocTools -Filter 'macserial.exe' -Recurse | Select-Object -First 1
if ($macserialPath) { Copy-Item $macserialPath.FullName (Join-Path $Extras 'macserial.exe') -Force }
$iaslPath = Get-ChildItem -Path (Join-Path $Assets 'win') -Filter 'iasl.exe' -ErrorAction SilentlyContinue | Select-Object -First 1
if ($iaslPath) { Copy-Item $iaslPath.FullName (Join-Path $Extras 'iasl.exe') -Force }
if (Test-Path (Join-Path $Assets 'HeliPort.dmg')) { Copy-Item (Join-Path $Assets 'HeliPort.dmg') $Extras -Force }
$tbDist = Join-Path $Assets 'USBToolBoxTool\dist'
if (Test-Path $tbDist) {
    $tbExtras = Join-Path $Extras 'USBToolBoxTool'
    if (Test-Path $tbExtras) { Remove-Item $tbExtras -Recurse -Force }
    Copy-Item $tbDist $tbExtras -Recurse -Force
}
Write-Host "  extras/ synced."

Write-Host "`nAll assets ready in: $Assets"