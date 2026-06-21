# Build the Flutter Windows release binary.
Set-Location -Path (Split-Path -Parent $MyInvocation.MyCommand.Path)
Set-Location -Path ..
flutter build windows --release
