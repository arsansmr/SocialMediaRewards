#!/usr/bin/env pwsh
Set-Location $PSScriptRoot
$adbPath = "C:\Users\fsuhb\AppData\Local\Android\sdk\platform-tools\adb.exe"
if (-Not (Test-Path $adbPath)) {
    Write-Error "adb not found at $adbPath. Please install Android platform-tools or set ANDROID_SDK_ROOT."
    exit 1
}

Write-Host "Setting up adb reverse tcp:8000 -> tcp:8000"
& $adbPath reverse tcp:8000 tcp:8000
& $adbPath reverse --list

Write-Host "Starting Flutter on the connected Android device using localhost backend."
Set-Location "$PSScriptRoot\flutter_app"
& "C:\flutter\bin\flutter.bat" run --dart-define=API_BASE_URL=http://127.0.0.1:8000/api/v1
