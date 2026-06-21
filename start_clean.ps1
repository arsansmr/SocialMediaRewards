#!/usr/bin/env pwsh
Set-Location $PSScriptRoot

function Stop-MatchingProcess {
    param(
        [string]$MatchText
    )
    $procs = Get-CimInstance Win32_Process | Where-Object {
        $_.CommandLine -and $_.CommandLine -match $MatchText
    }
    foreach ($proc in $procs) {
        Write-Host "Stopping process $($proc.ProcessId): $($proc.CommandLine)"
        Stop-Process -Id $proc.ProcessId -Force -ErrorAction SilentlyContinue
    }
}

Write-Host 'Cleaning old SMR backend and bot processes...'

Stop-MatchingProcess -MatchText 'main.py'
Stop-MatchingProcess -MatchText '-m uvicorn mobile_api:app'
Stop-MatchingProcess -MatchText 'run_backend_forever.ps1'
Stop-MatchingProcess -MatchText 'run_bot_forever.ps1'

Start-Sleep -Seconds 1

Write-Host 'Starting backend and bot runners...'
Start-Process powershell -ArgumentList '-NoProfile', '-ExecutionPolicy', 'Bypass', '-WindowStyle', 'Hidden', '-File', '.\run_backend_forever.ps1'
Start-Sleep -Seconds 1
Start-Process powershell -ArgumentList '-NoProfile', '-ExecutionPolicy', 'Bypass', '-WindowStyle', 'Hidden', '-File', '.\run_bot_forever.ps1'

Start-Sleep -Seconds 3

Write-Host 'Current SMR processes:'
Get-CimInstance Win32_Process | Where-Object { $_.CommandLine -and ($_.CommandLine -match 'run_backend_forever.ps1' -or $_.CommandLine -match 'run_bot_forever.ps1' -or $_.CommandLine -match 'main.py' -or $_.CommandLine -match '-m uvicorn mobile_api:app') } | Select-Object ProcessId,CommandLine | Format-Table -AutoSize
