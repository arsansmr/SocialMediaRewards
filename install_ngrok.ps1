#!/usr/bin/env pwsh
Set-Location $PSScriptRoot

$ngrokExe = Join-Path $PSScriptRoot 'ngrok.exe'
if (Test-Path $ngrokExe) {
    Write-Host "ngrok is already installed at: $ngrokExe"
    exit 0
}

$downloadUrl = 'https://bin.equinox.io/c/4VmDzA7iaHb/ngrok-stable-windows-amd64.zip'
$zipPath = Join-Path $PSScriptRoot 'ngrok.zip'

Write-Host "Downloading ngrok from $downloadUrl..."
try {
    Invoke-WebRequest -Uri $downloadUrl -OutFile $zipPath -UseBasicParsing -ErrorAction Stop
} catch {
    Write-Error "Failed to download ngrok: $_"
    exit 1
}

Write-Host 'Extracting ngrok...'
try {
    Expand-Archive -Path $zipPath -DestinationPath $PSScriptRoot -Force
    Remove-Item $zipPath -Force
} catch {
    Write-Error "Failed to extract ngrok: $_"
    exit 1
}

if (Test-Path $ngrokExe) {
    Write-Host "ngrok installed successfully at $ngrokExe"
} else {
    Write-Error 'ngrok installation did not complete successfully.'
    exit 1
}
