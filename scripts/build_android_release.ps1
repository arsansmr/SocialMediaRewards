#!/usr/bin/env pwsh
Set-StrictMode -Version Latest

Push-Location "$PSScriptRoot/..\flutter_app"
try {
    flutter pub get
    flutter build apk --release
    Write-Host "Release APK built successfully."
    Write-Host "Output: build/app/outputs/flutter-apk/app-release.apk"
} finally {
    Pop-Location
}
