# Package the Flutter Windows release output into a zip archive.
Set-Location -Path (Split-Path -Parent $MyInvocation.MyCommand.Path)
Set-Location -Path ..
$buildDir = Join-Path -Path $PWD -ChildPath 'build\windows\x64\runner\Release'
$releaseDir = Join-Path -Path $PWD -ChildPath 'release'
if (-Not (Test-Path $releaseDir)) {
    New-Item -ItemType Directory -Path $releaseDir | Out-Null
}
$zipPath = Join-Path -Path $releaseDir -ChildPath 'social_media_rewards_windows_release.zip'
if (Test-Path $zipPath) { Remove-Item $zipPath }
Add-Type -AssemblyName System.IO.Compression.FileSystem
[IO.Compression.ZipFile]::CreateFromDirectory($buildDir, $zipPath)
Write-Host "Packaged release to $zipPath"
