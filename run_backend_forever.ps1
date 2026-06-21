#!/usr/bin/env pwsh
Set-Location $PSScriptRoot

# Paths
$python = Join-Path $PSScriptRoot '.venv\Scripts\python.exe'
$logFile = Join-Path $PSScriptRoot 'backend_forever.log'

if (-not (Test-Path $python)) {
    Write-Error "Python executable not found at $python. Ensure virtualenv is created (.venv)."
    exit 1
}

function Write-Log($text) {
    $line = "$(Get-Date -Format o) - $text"
    $line | Out-File -FilePath $logFile -Append -Encoding utf8
}

Write-Log "Backend persistent runner starting"
# Single-instance guard: exit if another runner process is already active
$thisCmd = Get-CimInstance Win32_Process | Where-Object { $_.CommandLine -and ($_.CommandLine -match 'run_backend_forever.ps1') }
if ($thisCmd.Count -gt 1) {
    Write-Log "Another run_backend_forever.ps1 instance detected; exiting to avoid duplicate runners."
    exit 0
}
while ($true) {
    try {
        Write-Log "Launching uvicorn mobile_api:app on 0.0.0.0:8000"
        & $python -m uvicorn mobile_api:app --host 0.0.0.0 --port 8000 2>&1 | ForEach-Object { Write-Log $_ }
    } catch {
        Write-Log "Exception while running backend: $_"
    }
    Write-Log "Backend process exited — restarting in 5 seconds"
    Start-Sleep -Seconds 5
}
