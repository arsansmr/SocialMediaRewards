#!/usr/bin/env pwsh
Set-Location $PSScriptRoot

# Paths
$python = Join-Path $PSScriptRoot '.venv\Scripts\python.exe'
$script = Join-Path $PSScriptRoot 'main.py'
$logFile = Join-Path $PSScriptRoot 'bot_forever.log'

if (-not (Test-Path $python)) {
    Write-Error "Python executable not found at $python. Ensure virtualenv is created (.venv)."
    exit 1
}

if (-not (Test-Path $script)) {
    Write-Error "Bot entrypoint not found at $script."
    exit 1
}

function Write-Log($text) {
    $line = "$(Get-Date -Format o) - $text"
    $line | Out-File -FilePath $logFile -Append -Encoding utf8
}

Write-Log "Bot persistent runner starting"
# Single-instance guard: exit if another runner process is already active
$thisCmd = Get-CimInstance Win32_Process | Where-Object { $_.CommandLine -and ($_.CommandLine -match 'run_bot_forever.ps1') }
if ($thisCmd.Count -gt 1) {
    Write-Log "Another run_bot_forever.ps1 instance detected; exiting to avoid duplicate runners."
    exit 0
}
while ($true) {
    try {
        Write-Log "Launching bot: $python $script"
        & $python $script 2>&1 | ForEach-Object { Write-Log $_ }
    } catch {
        Write-Log "Exception while running bot: $_"
    }
    Write-Log "Bot process exited — restarting in 5 seconds"
    Start-Sleep -Seconds 5
}
