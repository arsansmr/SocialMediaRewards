#!/usr/bin/env pwsh
Set-Location $PSScriptRoot

$taskName = 'SMR Backend'
$scriptPath = Join-Path $PSScriptRoot 'run_backend_forever.ps1'

if (-not (Test-Path $scriptPath)) {
    Write-Error "Required script not found: $scriptPath"
    exit 1
}

$action = 'powershell.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "' + $scriptPath + '"'

Write-Host "Registering scheduled task '$taskName' to run at system startup as SYSTEM..."
schtasks /Create /SC ONSTART /RL HIGHEST /TN "$taskName" /TR "$action" /RU "SYSTEM" /F | Out-Null
if ($LASTEXITCODE -eq 0) {
    Write-Host "Scheduled task '$taskName' created successfully."
    $startupFolder = Join-Path $env:APPDATA 'Microsoft\Windows\Start Menu\Programs\Startup'
    $batFile = Join-Path $startupFolder "run_backend_forever.bat"
    if (Test-Path $batFile) { Remove-Item -Path $batFile -Force -ErrorAction SilentlyContinue }
    return
}

Write-Warning "Failed to create system-level scheduled task. Exit code: $LASTEXITCODE. Falling back to user Startup folder."
$startupFolder = Join-Path $env:APPDATA 'Microsoft\Windows\Start Menu\Programs\Startup'
$batFile = Join-Path $startupFolder "run_backend_forever.bat"
$batBody = 'powershell.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "' + $scriptPath + '"'
Set-Content -Path $batFile -Value $batBody -Encoding ASCII
Write-Host "Created Startup shortcut: $batFile"
