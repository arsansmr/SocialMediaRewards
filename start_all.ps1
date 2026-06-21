#!/usr/bin/env pwsh
Set-Location $PSScriptRoot

if (-Not (Test-Path -Path '.\.venv\Scripts\python.exe')) {
    Write-Error 'Virtual environment Python executable not found. Run `python -m venv .venv` first.'
    exit 1
}

Write-Host 'Starting both backend and Telegram bot in separate windows...'

Start-Process powershell -ArgumentList '-NoProfile', '-ExecutionPolicy', 'Bypass', '-NoExit', '-Command', '.\run_backend_forever.ps1'
Start-Process powershell -ArgumentList '-NoProfile', '-ExecutionPolicy', 'Bypass', '-NoExit', '-Command', '.\run_bot_forever.ps1'

Write-Host 'Backend and bot launched.'
Write-Host 'Close these windows to stop each service.'
