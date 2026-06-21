#!/usr/bin/env pwsh
if (-not ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Write-Host 'Restarting installer with administrator privileges...'
    $arguments = "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`""
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = 'powershell.exe'
    $psi.Arguments = $arguments
    $psi.Verb = 'runas'
    try {
        [System.Diagnostics.Process]::Start($psi) | Out-Null
        exit 0
    } catch {
        Write-Error 'Failed to elevate. Please run this script as administrator.'
        exit 1
    }
}

Set-Location $PSScriptRoot

$backendInstaller = Join-Path $PSScriptRoot 'install_startup_task.ps1'
$botInstaller = Join-Path $PSScriptRoot 'install_bot_startup_task.ps1'

if (-not (Test-Path $backendInstaller)) {
    Write-Error "Backend installer script not found: $backendInstaller"
    exit 1
}

if (-not (Test-Path $botInstaller)) {
    Write-Error "Bot installer script not found: $botInstaller"
    exit 1
}

Write-Host 'Installing both SMR startup tasks...'

powershell.exe -NoProfile -ExecutionPolicy Bypass -File $backendInstaller
powershell.exe -NoProfile -ExecutionPolicy Bypass -File $botInstaller

Write-Host 'Both startup tasks have been installed.'
