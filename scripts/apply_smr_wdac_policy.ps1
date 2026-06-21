#!/usr/bin/env pwsh
# apply_smr_wdac_policy.ps1
# Requires Administrator privileges.

function Ensure-Administrator {
    if (-not ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
        Write-Host 'Elevating to administrator privileges...'
        $psi = New-Object System.Diagnostics.ProcessStartInfo
        $psi.FileName = 'powershell.exe'
        $psi.Arguments = "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`""
        $psi.Verb = 'runas'
        try {
            [System.Diagnostics.Process]::Start($psi) | Out-Null
            exit 0
        } catch {
            Write-Error 'Failed to elevate. Please run this script as administrator.'
            exit 1
        }
    }
}

Ensure-Administrator

$exeFolder = 'C:\Temp\smr_install'
$policyFolder = 'C:\Temp\SMR_Policy'
$exePath = Join-Path $exeFolder 'social_media_rewards.exe'
$xmlPath = Join-Path $policyFolder 'smr_policy.xml'
$binPath = Join-Path $policyFolder 'smr_policy.bin'
$codeIntegrityFolder = 'C:\Windows\System32\CodeIntegrity'

if (-not (Test-Path $exePath)) {
    Write-Error "Executable not found: $exePath"
    Write-Host "Please copy the installed release to $exeFolder and run this script again."
    exit 1
}

if (-not (Get-Command New-CIPolicy -ErrorAction SilentlyContinue)) {
    Write-Error 'The required WDAC/CIPolicy cmdlets are not available on this system.'
    Write-Error 'Install the Windows Defender Application Control tools or run this on a machine with the Windows ADK/WDAC tools installed.'
    exit 1
}

if (-not (Test-Path $policyFolder)) {
    New-Item -ItemType Directory -Path $policyFolder | Out-Null
}

Write-Host "Creating supplemental WDAC policy for $exePath"
Write-Host "Policy folder: $policyFolder"

try {
    New-CIPolicy -FilePath $xmlPath -Level FileHash -FallbackHashAlgorithms SHA256 -UserPEs -ScanPath $exeFolder -ErrorAction Stop
    Write-Host "Policy XML created: $xmlPath"
    ConvertFrom-CIPolicy -XmlFilePath $xmlPath -BinaryFilePath $binPath -ErrorAction Stop
    Write-Host "Policy binary created: $binPath"
    Write-Host "Backing up existing supplemental policies in $codeIntegrityFolder"
    $backupFolder = Join-Path $policyFolder 'backup'
    if (-not (Test-Path $backupFolder)) {
        New-Item -ItemType Directory -Path $backupFolder | Out-Null
    }
    Get-ChildItem -Path $codeIntegrityFolder -Filter '*.bin' -File -ErrorAction SilentlyContinue | ForEach-Object {
        Copy-Item -Path $_.FullName -Destination $backupFolder -Force
    }
    Copy-Item -Path $binPath -Destination $codeIntegrityFolder -Force
    Write-Host "Policy deployed to $codeIntegrityFolder"
    Write-Host 'A reboot is required to apply the new WDAC policy.'
    Write-Host 'After reboot, run the executable again.'
    exit 0
} catch {
    Write-Error "Failed to create or deploy WDAC policy: $_"
    exit 1
}
