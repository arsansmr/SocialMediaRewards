# Run from flutter_app root
# Installs FlutterFire CLI (if missing) and runs interactive configure

$env:Path += ";$env:USERPROFILE\.pub-cache\bin"

Write-Host "Activating flutterfire_cli (may prompt for network access)..."
dart pub global activate flutterfire_cli

Write-Host "Running flutterfire configure..."
flutterfire configure

Write-Host "Done. If flutterfire wrote lib/firebase_options.dart, verify values and add platform files (google-services.json / GoogleService-Info.plist)."
