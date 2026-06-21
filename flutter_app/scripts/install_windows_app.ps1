# Install the packaged Flutter Windows release locally and create a desktop shortcut.
Set-Location -Path (Split-Path -Parent $MyInvocation.MyCommand.Path)
Set-Location -Path ..
$zipPath = Join-Path -Path $PWD -ChildPath 'release\social_media_rewards_windows_release.zip'
$installDir = Join-Path -Path $PWD -ChildPath 'release\installed'
if (Test-Path $installDir) {
    Remove-Item -Path $installDir -Recurse -Force
}
Expand-Archive -Path $zipPath -DestinationPath $installDir -Force
$desktop = [Environment]::GetFolderPath('Desktop')
$ws = New-Object -ComObject WScript.Shell
$shortcutPath = Join-Path -Path $desktop -ChildPath 'Social Media Rewards.lnk'
$shortcut = $ws.CreateShortcut($shortcutPath)
$shortcut.TargetPath = Join-Path -Path $installDir -ChildPath 'social_media_rewards.exe'
$shortcut.WorkingDirectory = $installDir
$shortcut.Save()
Write-Host "Installed to $installDir"
Write-Host "Shortcut created at $shortcutPath"
