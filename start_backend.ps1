#!/usr/bin/env pwsh
Set-Location $PSScriptRoot
if (-Not (Test-Path -Path '.\.venv\Scripts\python.exe')) {
    Write-Error 'Virtual environment Python executable not found. Run `python -m venv .venv` first.'
    exit 1
}
$port = $env:PORT
if (-not $port) { $port = 8000 }
Write-Host "Starting SocialMediaRewards backend on http://0.0.0.0:$port"
.\.venv\Scripts\python.exe -m uvicorn mobile_api:app --reload --host 0.0.0.0 --port $port
