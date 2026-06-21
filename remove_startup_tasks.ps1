#!/usr/bin/env pwsh
Set-Location $PSScriptRoot

$tasks = @('SMR Backend', 'SMR Bot')
foreach ($taskName in $tasks) {
    Write-Host "Removing scheduled task: $taskName"
    schtasks /Delete /TN "$taskName" /F | Out-Null
    if ($LASTEXITCODE -eq 0) {
        Write-Host "Removed $taskName"
    } else {
        Write-Warning "Could not remove $taskName (it may not exist or require admin rights)."
    }
}

$startupFolder = Join-Path $env:APPDATA 'Microsoft\Windows\Start Menu\Programs\Startup'
$batFiles = @('run_backend_forever.bat', 'run_bot_forever.bat')
foreach ($batFile in $batFiles) {
    $path = Join-Path $startupFolder $batFile
    if (Test-Path $path) {
        Remove-Item $path -Force
        Write-Host "Removed startup shortcut: $path"
    }
}
